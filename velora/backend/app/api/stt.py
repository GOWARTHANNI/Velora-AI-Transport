# speech_to_text/main.py
# Sarvam AI Speech-to-Text - Entry file
# Receives audio from Flutter → sends to Sarvam AI API → returns transcript

import os
import time
import tempfile
from flask import Blueprint, Flask, request, jsonify
from werkzeug.utils import secure_filename
import requests

# ── Blueprint for STT routes ──
stt_bp = Blueprint('stt', __name__)

# ── Config ──
SARVAM_API_URL     = "https://api.sarvam.ai/speech-to-text"
SARVAM_API_KEY     = os.getenv("SARVAM_API_KEY", "")
ALLOWED_EXTENSIONS = {'wav', 'mp3', 'flac', 'ogg', 'webm', 'm4a'}
MAX_FILE_SIZE_MB   = 25

# ── Supported Languages ──
SUPPORTED_LANGUAGES = {
    "hi-IN": "Hindi",
    "en-IN": "English (India)",
    "ta-IN": "Tamil",
    "te-IN": "Telugu",
    "bn-IN": "Bengali",
    "mr-IN": "Marathi",
    "gu-IN": "Gujarati",
    "kn-IN": "Kannada",
    "ml-IN": "Malayalam",
    "pa-IN": "Punjabi",
    "or-IN": "Odia",
}


def _log(step_num, message):
    timestamp = time.strftime("%H:%M:%S")
    print(f"[{timestamp}] 🐍 [PYTHON-STT] Step {step_num}: {message}", flush=True)


def _allowed_file(filename):
    return '.' in filename and filename.rsplit('.', 1)[1].lower() in ALLOWED_EXTENSIONS


# ── Route: POST /api/stt/transcribe ──
@stt_bp.route('/transcribe', methods=['POST'])
def transcribe_audio():
    workflow_start = time.time()
    debug_info     = {}

    try:
        _log(1, "Received transcription request from Flutter")

        if 'audio' not in request.files:
            _log(1, "❌ No 'audio' file in request")
            return jsonify({'status': 'error', 'message': 'No audio file provided'}), 400

        audio_file    = request.files['audio']
        language_code = request.form.get('language_code', 'hi-IN')

        _log(1, f"File: {audio_file.filename} | Language: {language_code}")

        if audio_file.filename == '':
            return jsonify({'status': 'error', 'message': 'Empty filename'}), 400

        if not _allowed_file(audio_file.filename):
            return jsonify({'status': 'error', 'message': f'Invalid file type. Allowed: {", ".join(ALLOWED_EXTENSIONS)}'}), 400

        if language_code not in SUPPORTED_LANGUAGES:
            _log(2, f"⚠️  Unknown language: {language_code}, defaulting to hi-IN")
            language_code = 'hi-IN'

        _log(2, f"✅ Validation passed | Language: {SUPPORTED_LANGUAGES[language_code]}")

        temp_dir  = tempfile.mkdtemp(prefix="velora_stt_")
        safe_name = secure_filename(audio_file.filename)
        temp_path = os.path.join(temp_dir, safe_name)
        audio_file.save(temp_path)

        file_size    = os.path.getsize(temp_path)
        file_size_kb = file_size / 1024
        file_size_mb = file_size_kb / 1024

        _log(3, f"✅ Saved | Size: {file_size_kb:.1f} KB")
        debug_info['file_size_kb'] = round(file_size_kb, 1)

        if file_size_mb > MAX_FILE_SIZE_MB:
            return jsonify({'status': 'error', 'message': f'File too large ({file_size_mb:.1f} MB). Max: {MAX_FILE_SIZE_MB} MB'}), 400

        if not SARVAM_API_KEY:
            return jsonify({'status': 'error', 'message': 'SARVAM_API_KEY not configured'}), 500

        _log(4, f"✅ API key found (ends with ···{SARVAM_API_KEY[-4:]})")
        _log(5, f"Sending to Sarvam AI | Language: {language_code}")

        api_start = time.time()

        with open(temp_path, 'rb') as f:
            response = requests.post(
                SARVAM_API_URL,
                files={'file': (safe_name, f, 'audio/wav')},
                data={
                    'language_code': language_code,
                    'model': 'saarika:v2.5',
                    'with_timestamps': 'false',
                },
                headers={'api-subscription-key': SARVAM_API_KEY},
                timeout=60,
            )

        api_duration = time.time() - api_start
        debug_info['sarvam_api_time_sec'] = round(api_duration, 2)
        _log(6, f"Sarvam AI responded in {api_duration:.2f}s | HTTP {response.status_code}")

        if response.status_code == 200:
            result     = response.json()
            transcript = result.get('transcript', '')
            _log(7, f"✅ Transcript: \"{transcript}\"")

            try:
                os.remove(temp_path)
                os.rmdir(temp_dir)
            except Exception:
                pass

            debug_info['total_time_sec'] = round(time.time() - workflow_start, 2)
            return jsonify({
                'status': 'success',
                'transcript': transcript,
                'language_code': language_code,
                'debug': debug_info,
            }), 200
        else:
            error_body = response.text
            _log(6, f"❌ Sarvam AI error: {response.status_code} | {error_body[:200]}")
            return jsonify({'status': 'error', 'message': f'Sarvam AI error ({response.status_code})', 'details': error_body[:500]}), response.status_code

    except requests.exceptions.Timeout:
        return jsonify({'status': 'error', 'message': 'Sarvam AI request timed out after 60 seconds'}), 504
    except requests.exceptions.ConnectionError:
        return jsonify({'status': 'error', 'message': 'Cannot connect to Sarvam AI API'}), 502
    except Exception as e:
        _log("ERR", f"❌ Unexpected error: {e}")
        import traceback
        traceback.print_exc()
        return jsonify({'status': 'error', 'message': f'Server error: {str(e)}'}), 500


# ── Route: GET /api/stt/languages ──
@stt_bp.route('/languages', methods=['GET'])
def get_supported_languages():
    return jsonify({'status': 'success', 'languages': SUPPORTED_LANGUAGES})


# ── Route: GET /api/stt/health ──
@stt_bp.route('/health', methods=['GET'])
def stt_health():
    return jsonify({
        'status': 'success',
        'module': 'speech_to_text',
        'sarvam_api_key_configured': bool(SARVAM_API_KEY),
        'supported_languages': len(SUPPORTED_LANGUAGES),
    })


# ── Run independently ──
if __name__ == '__main__':
    from dotenv import load_dotenv
    load_dotenv()

    # Re-read key after loading .env
    SARVAM_API_KEY = os.getenv("SARVAM_API_KEY", "")

    port     = int(os.getenv('PORT', 5001))
    key_icon = '✅' if SARVAM_API_KEY else '❌'
    key_str  = f'Set (···{SARVAM_API_KEY[-4:]})' if SARVAM_API_KEY else 'Not Set ❌'

    print()
    print('════════════════════════════════════════════')
    print('       VELORA  —  Sarvam STT Server        ')
    print('════════════════════════════════════════════')
    print(f'  {key_icon}  API Key   {key_str:<32} ')
    print(f'  ✅  STT API   Loaded → /api/stt/*         ')
    print('────────────────────────────────────────────')
    print(f'  POST http://localhost:{port}/api/stt/transcribe ')
    print(f'  GET  http://localhost:{port}/api/stt/languages  ')
    print(f'  GET  http://localhost:{port}/api/stt/health     ')
    print('════════════════════════════════════════════')
    print()

    standalone_app = Flask(__name__)
    standalone_app.config['MAX_CONTENT_LENGTH'] = 25 * 1024 * 1024
    standalone_app.register_blueprint(stt_bp, url_prefix='/api/stt')

    # use_reloader=False — banner prints exactly once, no duplication
    standalone_app.run(host='0.0.0.0', port=port, debug=True, use_reloader=False)