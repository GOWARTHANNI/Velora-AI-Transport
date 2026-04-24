# connect.py
# Connects:
#   app/routes/auth.py         → /api/auth/*
#   speech_to_text/main.py     → /api/stt/*
#   voice_search/main.py       → /api/voice-search/*   ← NEW

import os
import sys
from flask import Flask, jsonify          # ← add jsonify here
from flask import Flask
from flask_cors import CORS
from dotenv import load_dotenv

load_dotenv()

app = Flask(__name__)

CORS(app, resources={
    r"/api/*": {
        "origins": "*",
        "methods": ["GET", "POST", "PUT", "DELETE", "OPTIONS"],
        "allow_headers": ["Content-Type", "Authorization"]
    }
})

app.config['SECRET_KEY'] = os.getenv('SECRET_KEY', 'dev-secret-key')
app.config['MAX_CONTENT_LENGTH'] = 25 * 1024 * 1024  # 25 MB

# ── ADD THESE TWO ROUTES RIGHT HERE ───────────────────────────────────────────
@app.route('/')
def index():
    return jsonify({
        'status': 'success',
        'message': 'Welcome to VELORA API'
    }), 200

@app.errorhandler(404)
def not_found(e):
    return jsonify({
        'status': 'error',
        'message': 'Resource not found'
    }), 404
#

# ── Connect app/routes/auth.py (Auth) ─────────────────────────────────────────
from app.api.auth import auth_bp
from app.api.stt import stt_bp
from app.api.voice import voice_search_bp
from app.api.health import health_bp
app.register_blueprint(auth_bp, url_prefix='/api/auth')

# ── Connect speech_to_text/main.py (Sarvam STT) ───────────────────────────────
app.register_blueprint(stt_bp, url_prefix='/api/stt')

# ── Connect voice_search/main1.py (Voice → DB → TTS) ──────────────────────────
app.register_blueprint(voice_search_bp, url_prefix='/api/voice-search')
app.register_blueprint(health_bp, url_prefix='/api')

# ── Run ───────────────────────────────────────────────────────────────────────
if __name__ == '__main__':
    host    = os.getenv('HOST', '0.0.0.0')
    port    = int(os.getenv('PORT', 5000))
    api_key = os.getenv('SARVAM_API_KEY', '')
    key_str = f'Set (···{api_key[-4:]})' if api_key else 'Not Set ❌'

    # Check DB
    try:
        from app.services.mongodb import DatabaseConfig
        db      = DatabaseConfig().get_database()
        db_icon = '✅'
        db_str  = 'Connected   '
    except Exception:
        db_icon = '⚠️ '
        db_str  = 'Not Connected'

    print()
    print('════════════════════════════════════════════════════')
    print('              VELORA  —  Backend Server             ')
    print('════════════════════════════════════════════════════')
    print(f'  {db_icon}  Database      {db_str}                     ')
    print(f'  ✅  Auth API      Loaded → /api/auth/*             ')
    print(f'  ✅  STT  API      Loaded → /api/stt/*              ')
    print(f'  ✅  Voice Search  Loaded → /api/voice-search/*     ')
    print(f'  ✅  API Key       {key_str:<32}     ')
    print('────────────────────────────────────────────────────')
    print(f'  POST  http://localhost:{port}/api/auth/login            ')
    print(f'  POST  http://localhost:{port}/api/auth/register         ')
    print(f'  POST  http://localhost:{port}/api/stt/transcribe        ')
    print(f'  GET   http://localhost:{port}/api/stt/languages         ')
    print(f'  GET   http://localhost:{port}/api/stt/health            ')
    print(f'  POST  http://localhost:{port}/api/voice-search/find-user')
    print(f'  GET   http://localhost:{port}/api/voice-search/health   ')
    print('────────────────────────────────────────────────────')
    print(f'  Android Emu  → http://10.0.2.2:{port}                  ')
    print('════════════════════════════════════════════════════')
    print()

    app.run(host=host, port=port, debug=True, use_reloader=False)