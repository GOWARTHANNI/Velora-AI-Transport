from flask import Blueprint, jsonify
from app.services.mongodb import DatabaseConfig

health_bp = Blueprint('health', __name__)

@health_bp.route('/health')
def health():
    try:
        db = DatabaseConfig().get_database()
        db_status = 'connected' if db is not None and db.command('ping') else 'disconnected'
    except Exception as e:
        db_status = f'error: {str(e)}'
    return jsonify({'status': 'success', 'database': db_status, 'version': '1.0.0'})
