# voice_search/main1.py
# Velora — Voice Search + Sarvam AI TTS Response  (FIXED)
#
# Bugs fixed:
#   1. SARVAM_API_KEY loaded at import time (before dotenv) → now read lazily
#      inside each function so it always picks up the value from .env
#   2. synthesize_speech() silently swallowed TTS errors → now logs full body
#   3. stt_resp.json() could crash on non-JSON Sarvam error → wrapped safely
#   4. Added _get_api_key() helper so both STT and TTS always get live value
#
# Full Workflow (every step printed to terminal):
#   Flutter sends WAV audio
#   → Sarvam STT transcribes speech          (Step 3)
#   → NLP extracts name from transcript      (Step 4)
#   → MongoDB searches velora_db.users       (Step 5)
#   → Builds text response                   (Step 5)
#   → Sarvam TTS converts response to speech (Step 6)
#   → Returns JSON + base64 WAV to Flutter   (Step 8)

import base64
import os
import re
import time
import tempfile
import traceback

import requests
from flask import Blueprint, request, jsonify
from werkzeug.utils import secure_filename
from dotenv import load_dotenv

from app.services.mongodb import DatabaseConfig

# ── Load .env immediately when this module is imported ────────────────────────
# This fixes the "API key empty" bug: connect.py calls load_dotenv() AFTER
# this module is imported, so os.getenv() at module level always returned "".
# Calling load_dotenv() here guarantees the key is available regardless of
# import order.
load_dotenv()

# ── Blueprint ──────────────────────────────────────────────────────────────────
voice_search_bp = Blueprint("voice_search", __name__)

# ── Sarvam AI Endpoints ────────────────────────────────────────────────────────
SARVAM_STT_URL = "https://api.sarvam.ai/speech-to-text"
SARVAM_TTS_URL = "https://api.sarvam.ai/text-to-speech"

ALLOWED_EXTENSIONS = {"wav", "mp3", "flac", "ogg", "webm", "m4a"}

# ── TTS speaker map ────────────────────────────────────────────────────────────
TTS_SPEAKERS = {
    "hi-IN": "priya",
    "en-IN": "priya",
    "ta-IN": "priya",
    "te-IN": "priya",
    "bn-IN": "priya",
    "mr-IN": "priya",
    "gu-IN": "priya",
    "kn-IN": "priya",
    "ml-IN": "priya",
    "pa-IN": "priya",
    "or-IN": "priya",
}


# ── Helper: always read the live API key (never stale module-level value) ──────
def _get_api_key() -> str:
    """Read SARVAM_API_KEY fresh from environment every call."""
    return os.environ.get("SARVAM_API_KEY", "").strip()


# ── Terminal logger ────────────────────────────────────────────────────────────

def _log(step, msg, indent=0):
    ts  = time.strftime("%H:%M:%S")
    pad = "   " * indent
    print(f"[{ts}] 🗣️  [VOICE-SEARCH] Step {step}: {pad}{msg}", flush=True)


def _log_section(title):
    ts     = time.strftime("%H:%M:%S")
    border = "─" * 52
    print(f"\n[{ts}] {border}", flush=True)
    print(f"[{ts}]  🗣️  [VOICE-SEARCH]  {title}", flush=True)
    print(f"[{ts}] {border}\n", flush=True)


# ── Name extraction ────────────────────────────────────────────────────────────

_NAME_PATTERNS = [
    # "find John Doe", "search for Priya", "look up Rahul", "locate Sara"
    r"(?:find|search\s+for|look\s+up|lookup|search|locate|check|show)\s+"
    r"([A-Za-z\u0900-\u097F][A-Za-z\u0900-\u097F\s]{1,40}?)"
    r"(?:\s+in\b|\s+user\b|\s*$|\s*[,.])",

    # "user named John", "person named Priya", "name is Sara"
    r"(?:user\s+named?|person\s+named?|name(?:d)?\s+is)\s+"
    r"([A-Za-z\u0900-\u097F][A-Za-z\u0900-\u097F\s]{1,40}?)"
    r"(?:\s*$|\s*[,.])",

    # "is there a user named John", "is Rahul present"
    r"(?:is\s+there\s+(?:a\s+)?(?:user\s+)?(?:named?\s+)?)"
    r"([A-Za-z\u0900-\u097F][A-Za-z\u0900-\u097F\s]{1,40}?)"
    r"(?:\s+(?:in|present|registered|available)\b|\s*$|\s*[,.])",

    # Hindi: "ढूंढें Amit", "क्या Sara है"
    r"(?:क्या|खोजें|ढूंढें)\s+"
    r"([A-Za-z\u0900-\u097F][A-Za-z\u0900-\u097F\s]{1,40}?)"
    r"(?:\s+(?:है|हैं|मौजूद)\b|\s*$|\s*[,.])",
]


def extract_name(transcript: str):
    """
    Extract a person's name from a spoken transcript.
    Returns cleaned name string or None.
    """
    text = transcript.strip()

    for pattern in _NAME_PATTERNS:
        match = re.search(pattern, text, re.IGNORECASE)
        if match:
            candidate = match.group(1).strip()
            candidate = re.sub(
                r"\b(please|कृपया)\b", "", candidate, flags=re.IGNORECASE
            ).strip()
            if len(candidate) >= 2:
                return candidate

    # Fallback: short transcript (1–5 words) → treat entire thing as name
    words = text.split()
    if 1 <= len(words) <= 5:
        return text

    return None


# ── MongoDB user lookup ────────────────────────────────────────────────────────

def search_user_by_name(name: str):
    """
    Case-insensitive search in velora_db.users by full_name.
    Tries exact match first, then starts-with partial match.
    Returns user document dict or None.
    """
    db    = DatabaseConfig().get_database()
    users = db["users"]

    # 1. Exact match (case-insensitive)
    user = users.find_one(
        {"full_name": {"$regex": f"^{re.escape(name)}$", "$options": "i"}}
    )
    if user:
        return user

    # 2. Starts-with partial match
    user = users.find_one(
        {"full_name": {"$regex": f"^{re.escape(name)}", "$options": "i"}}
    )
    return user


# ── Sarvam TTS ─────────────────────────────────────────────────────────────────

def synthesize_speech(text: str, language_code: str = "en-IN"):
    """
    Call Sarvam AI TTS API.
    Returns raw WAV bytes on success, None on failure.
    All errors are printed to terminal.
    """
    api_key = _get_api_key()    # ← FIX: read live value, not stale module var
    if not api_key:
        print("[TTS] ❌ SARVAM_API_KEY is empty — cannot call TTS", flush=True)
        return None

    speaker = TTS_SPEAKERS.get(language_code, "priya")

    payload = {
        "inputs"              : [text],
        "target_language_code": language_code,
        "speaker"             : speaker,
       # "pitch"               : 0,
        "pace"                : 1.0,
      #S  "loudness"            : 1.5,
        "speech_sample_rate"  : 22050,
        "enable_preprocessing": True,
        "model"               : "bulbul:v3",
    }

    headers = {
        "api-subscription-key": api_key,
        "Content-Type"        : "application/json",
    }

    print(f"[TTS] → POST {SARVAM_TTS_URL}", flush=True)
    print(f"[TTS]   text     : \"{text[:80]}{'...' if len(text)>80 else ''}\"", flush=True)
    print(f"[TTS]   language : {language_code} | speaker: {speaker}", flush=True)

    try:
        resp = requests.post(SARVAM_TTS_URL, json=payload, headers=headers, timeout=30)
    except requests.exceptions.Timeout:
        print("[TTS] ❌ Request timed out after 30s", flush=True)
        return None
    except requests.exceptions.ConnectionError as e:
        print(f"[TTS] ❌ Connection error: {e}", flush=True)
        return None

    print(f"[TTS] ← HTTP {resp.status_code}", flush=True)

    if resp.status_code == 200:
        try:
            data   = resp.json()
            audios = data.get("audios", [])
            if audios:
                wav_bytes = base64.b64decode(audios[0])
                print(f"[TTS] ✅ Audio decoded: {len(wav_bytes)/1024:.1f} KB", flush=True)
                return wav_bytes
            else:
                print(f"[TTS] ⚠️  Response 200 but 'audios' list is empty: {data}", flush=True)
                return None
        except Exception as e:
            print(f"[TTS] ❌ Failed to parse TTS response: {e}", flush=True)
            print(f"[TTS]    Raw body: {resp.text[:300]}", flush=True)
            return None
    else:
        # ← FIX: was silently returning None; now logs the full error body
        print(f"[TTS] ❌ Sarvam TTS error {resp.status_code}", flush=True)
        print(f"[TTS]    Body: {resp.text[:400]}", flush=True)
        return None


# ── Route: POST /api/voice-search/find-user ───────────────────────────────────

@voice_search_bp.route("/find-user", methods=["POST"])
def find_user_by_voice():
    """
    Full pipeline: audio → STT → name extract → MongoDB → TTS → JSON response.

    Multipart form fields:
        audio         : WAV/MP3/FLAC file  (required)
        language_code : e.g. "en-IN"       (optional, default "en-IN")
    """
    workflow_start = time.time()
    debug          = {}

    _log_section("NEW VOICE-SEARCH REQUEST")

    # ── STEP 1 : Validate request ──────────────────────────────────────────────
    _log(1, "Validating incoming request")

    if "audio" not in request.files:
        _log(1, "❌ No 'audio' field in multipart form", 1)
        return jsonify({"status": "error", "message": "No audio file provided"}), 400

    audio_file    = request.files["audio"]
    language_code = request.form.get("language_code", "en-IN")

    _log(1, f"✅ File     : '{audio_file.filename}'", 1)
    _log(1, f"✅ Language : {language_code}", 1)

    if audio_file.filename == "":
        return jsonify({"status": "error", "message": "Empty filename"}), 400

    ext = audio_file.filename.rsplit(".", 1)[-1].lower() if "." in audio_file.filename else ""
    if ext not in ALLOWED_EXTENSIONS:
        return jsonify({"status": "error",
                        "message": f"Invalid file type '{ext}'. Allowed: {', '.join(ALLOWED_EXTENSIONS)}"}), 400

    # ── STEP 2 : Save audio to temp file ──────────────────────────────────────
    _log(2, "Saving audio to temp file")

    temp_dir  = tempfile.mkdtemp(prefix="velora_vs_")
    safe_name = secure_filename(audio_file.filename)
    temp_path = os.path.join(temp_dir, safe_name)
    audio_file.save(temp_path)

    file_size_kb = os.path.getsize(temp_path) / 1024
    _log(2, f"✅ Path : {temp_path}", 1)
    _log(2, f"✅ Size : {file_size_kb:.1f} KB", 1)
    debug["file_size_kb"] = round(file_size_kb, 1)

    # ── STEP 3 : Sarvam STT — auto-transcribe audio ───────────────────────────
    _log(3, "Auto-transcribing audio via Sarvam AI STT")
    _log(3, f"URL      → {SARVAM_STT_URL}", 1)
    _log(3, f"Language → {language_code}", 1)

    # ← FIX: read key fresh here, not from stale module-level variable
    api_key = _get_api_key()
    if not api_key:
        _log(3, "❌ SARVAM_API_KEY is not set in .env !", 1)
        _log(3, "   Add  SARVAM_API_KEY=your_key  to your .env file", 1)
        _cleanup(temp_path, temp_dir)
        return jsonify({
            "status" : "error",
            "message": "SARVAM_API_KEY is not configured. Add it to your .env file."
        }), 500

    _log(3, f"✅ API key found (ends ···{api_key[-4:]})", 1)

    transcript   = ""
    stt_start    = time.time()

    try:
        with open(temp_path, "rb") as f:
            stt_resp = requests.post(
                SARVAM_STT_URL,
                files  = {"file": (safe_name, f, "audio/wav")},
                data   = {
                    "language_code"  : language_code,
                    "model"          : "saarika:v2.5",
                    "with_timestamps": "false",
                },
                headers= {"api-subscription-key": api_key},
                timeout= 60,
            )

        stt_duration = time.time() - stt_start
        debug["stt_time_sec"] = round(stt_duration, 2)
        _log(3, f"Sarvam STT responded in {stt_duration:.2f}s | HTTP {stt_resp.status_code}", 1)

        if stt_resp.status_code == 200:
            # ← FIX: safely parse JSON, log raw body on failure
            try:
                stt_data   = stt_resp.json()
                transcript = stt_data.get("transcript", "").strip()
            except Exception:
                _log(3, f"❌ STT returned non-JSON: {stt_resp.text[:300]}", 1)
                _cleanup(temp_path, temp_dir)
                return jsonify({"status": "error",
                                "message": "Sarvam STT returned invalid JSON"}), 502

            if transcript:
                _log(3, f"✅ Transcript → \"{transcript}\"", 1)
            else:
                _log(3, "⚠️  STT returned empty transcript (silence or unclear audio)", 1)
                _log(3, f"   Full STT response: {stt_data}", 1)
        else:
            _log(3, f"❌ STT error {stt_resp.status_code}", 1)
            _log(3, f"   Body: {stt_resp.text[:400]}", 1)
            _cleanup(temp_path, temp_dir)
            return jsonify({
                "status" : "error",
                "message": f"Sarvam STT API error (HTTP {stt_resp.status_code})",
                "details": stt_resp.text[:400],
            }), 502

    except requests.exceptions.Timeout:
        _log(3, "❌ STT request timed out (60s)", 1)
        _cleanup(temp_path, temp_dir)
        return jsonify({"status": "error", "message": "Sarvam STT timed out"}), 504
    except requests.exceptions.ConnectionError as e:
        _log(3, f"❌ Cannot connect to Sarvam AI: {e}", 1)
        _cleanup(temp_path, temp_dir)
        return jsonify({"status": "error", "message": "Cannot connect to Sarvam AI API"}), 502
    except Exception as e:
        _log(3, f"❌ Unexpected STT error: {e}", 1)
        traceback.print_exc()
        _cleanup(temp_path, temp_dir)
        return jsonify({"status": "error", "message": f"STT error: {e}"}), 500

    debug["transcript"] = transcript

    # ── STEP 4 : Extract name from transcript ──────────────────────────────────
    _log(4, f"Extracting name from: \"{transcript}\"")

    extracted_name = extract_name(transcript) if transcript else None

    if extracted_name:
        _log(4, f"✅ Extracted name → \"{extracted_name}\"", 1)
    else:
        _log(4, "⚠️  No name could be extracted from transcript", 1)
        _log(4, "   Try saying: 'find John Doe' or 'search for Priya Sharma'", 1)

    debug["extracted_name"] = extracted_name

    # ── STEP 5 : MongoDB search ────────────────────────────────────────────────
    user_found    = False
    user_data     = None
    response_text = ""

    if extracted_name:
        _log(5, f"Searching MongoDB: velora_db.users for \"{extracted_name}\"")
        _log(5, "Collection → users | Match → full_name (case-insensitive)", 1)

        try:
            db_start = time.time()
            user_doc = search_user_by_name(extracted_name)
            db_ms    = (time.time() - db_start) * 1000
            debug["db_query_ms"] = round(db_ms, 1)

            if user_doc:
                user_found  = True
                status_word = "active" if user_doc.get("is_active", True) else "inactive"
                user_data   = {
                    "full_name" : user_doc.get("full_name", ""),
                    "email"     : user_doc.get("email", ""),
                    "is_active" : user_doc.get("is_active", True),
                    "created_at": str(user_doc.get("created_at", "")),
                }
                _log(5, "✅ USER FOUND", 1)
                _log(5, f"   Name      → {user_data['full_name']}", 1)
                _log(5, f"   Email     → {user_data['email']}", 1)
                _log(5, f"   Status    → {status_word}", 1)
                _log(5, f"   Query     → {db_ms:.1f} ms", 1)

                response_text = (
                    f"User {user_data['full_name']} found. "
                    f"Email is {user_data['email']}. "
                    f"Account is {status_word}."
                )
            else:
                _log(5, f"❌ No user found with name \"{extracted_name}\"", 1)
                response_text = (
                    f"Sorry, no user named {extracted_name} was found in the database."
                )

        except Exception as e:
            _log(5, f"❌ MongoDB error: {e}", 1)
            traceback.print_exc()
            response_text = "Database search encountered an error. Please try again."
    else:
        _log(5, "⏭️  Skipping DB search — no name extracted", 1)
        response_text = (
            "I could not understand the name you said. "
            "Please say something like: find John Doe, or search for Priya."
        )

    _log(5, f"Response text → \"{response_text}\"", 1)
    debug["response_text"] = response_text

    # ── STEP 6 : Sarvam TTS — synthesize response ─────────────────────────────
    _log(6, "Synthesizing response via Sarvam AI TTS")
    _log(6, f"Text     → \"{response_text}\"", 1)
    _log(6, f"Language → {language_code}", 1)

    audio_base64    = None
    audio_available = False

    try:
        tts_start   = time.time()
        audio_bytes = synthesize_speech(response_text, language_code)
        tts_time    = time.time() - tts_start
        debug["tts_time_sec"] = round(tts_time, 2)

        if audio_bytes:
            audio_base64    = base64.b64encode(audio_bytes).decode("utf-8")
            audio_available = True
            _log(6, f"✅ TTS complete in {tts_time:.2f}s | {len(audio_bytes)/1024:.1f} KB", 1)
        else:
            _log(6, "⚠️  TTS returned no audio — response will be text-only", 1)
            _log(6, "   Check terminal above for [TTS] error lines", 1)

    except Exception as e:
        _log(6, f"⚠️  TTS exception (non-fatal): {e}", 1)
        traceback.print_exc()

    # ── STEP 7 : Cleanup ──────────────────────────────────────────────────────
    _cleanup(temp_path, temp_dir)
    _log(7, "✅ Temp files cleaned up", 1)

    # ── STEP 8 : Return response ───────────────────────────────────────────────
    total_time = time.time() - workflow_start
    debug["total_time_sec"] = round(total_time, 2)

    _log(8, "Sending JSON response to Flutter")
    _log(8, f"   user_found      : {user_found}", 1)
    _log(8, f"   audio_available : {audio_available}", 1)
    _log(8, f"   total_time      : {total_time:.2f}s", 1)
    _log_section(f"VOICE-SEARCH COMPLETE  ({total_time:.2f}s)")

    return jsonify({
        "status"         : "success",
        "transcript"     : transcript,
        "extracted_name" : extracted_name,
        "user_found"     : user_found,
        "user"           : user_data,
        "response_text"  : response_text,
        "audio_available": audio_available,
        "audio_base64"   : audio_base64,
        "debug"          : debug,
    }), 200


# ── Route: GET /api/voice-search/health ───────────────────────────────────────

@voice_search_bp.route("/health", methods=["GET"])
def voice_search_health():
    _log("H", "Health check")

    api_key    = _get_api_key()    # ← FIX: live read
    api_key_ok = bool(api_key)
    key_hint   = f"ends ···{api_key[-4:]}" if api_key_ok else "NOT SET"

    try:
        db    = DatabaseConfig().get_database()
        db.command("ping")
        db_ok = True
    except Exception as e:
        db_ok = False
        _log("H", f"⚠️  MongoDB ping failed: {e}", 1)

    _log("H", f"API key: {key_hint} | MongoDB: {'✅' if db_ok else '❌'}", 1)

    return jsonify({
        "status"               : "success",
        "module"               : "voice_search",
        "sarvam_api_configured": api_key_ok,
        "sarvam_api_key_hint"  : key_hint,
        "mongodb_connected"    : db_ok,
        "endpoints"            : [
            "POST /api/voice-search/find-user",
            "GET  /api/voice-search/health",
        ],
    }), 200


# ── Internal: cleanup temp files ──────────────────────────────────────────────

def _cleanup(path, directory):
    try:
        if os.path.exists(path):
            os.remove(path)
        if os.path.exists(directory):
            os.rmdir(directory)
    except Exception:
        pass