"""
Pytest Configuration and Shared Fixtures
This file contains all common fixtures used across test modules
"""

import pytest
import sys
import os
from datetime import datetime
from unittest.mock import Mock, MagicMock
import mongomock
import bcrypt

# Add parent directory to path
sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))

from main import app as flask_app
from app.services.mongodb import DatabaseConfig
from app.models.schemas import UserService


# ============================================================================
# APPLICATION FIXTURES
# ============================================================================

@pytest.fixture(scope='session')
def app():
    """Create and configure a Flask application instance for testing"""
    flask_app.config.update({
        'TESTING': True,
        'SECRET_KEY': 'test-secret-key',
        'DEBUG': False,
        'WTF_CSRF_ENABLED': False
    })
    
    yield flask_app


@pytest.fixture(scope='function')
def client(app):
    """Create a test client for the Flask application"""
    with app.test_client() as client:
        yield client


@pytest.fixture(scope='function')
def app_context(app):
    """Create an application context"""
    with app.app_context():
        yield


# ============================================================================
# DATABASE FIXTURES
# ============================================================================

@pytest.fixture(scope='function')
def mock_db():
    """Create a mock MongoDB database using mongomock"""
    mock_client = mongomock.MongoClient()
    mock_database = mock_client['velora_test_db']
    return mock_database


@pytest.fixture(scope='function')
def mock_users_collection(mock_db):
    """Create a mock users collection"""
    return mock_db['users']


@pytest.fixture(scope='function')
def db_config_mock(monkeypatch, mock_db):
    """Mock DatabaseConfig to use mongomock instead of real MongoDB"""
    def mock_get_database():
        return mock_db
    
    monkeypatch.setattr(DatabaseConfig, 'get_database', lambda self: mock_db)
    return DatabaseConfig()


# ============================================================================
# USER FIXTURES
# ============================================================================

@pytest.fixture
def sample_user_data():
    """Sample user data for testing"""
    return {
        'email': 'test@example.com',
        'password': 'password123',
        'full_name': 'Test User'
    }


@pytest.fixture
def sample_user_hashed(sample_user_data):
    """Sample user with hashed password"""
    password_hash = bcrypt.hashpw(
        sample_user_data['password'].encode('utf-8'),
        bcrypt.gensalt()
    ).decode('utf-8')
    
    return {
        'email': sample_user_data['email'],
        'password_hash': password_hash,
        'full_name': sample_user_data['full_name'],
        'created_at': datetime.utcnow(),
        'last_login': None,
        'is_active': True
    }


@pytest.fixture
def create_test_user(mock_users_collection, sample_user_hashed):
    """Create a test user in the mock database"""
    result = mock_users_collection.insert_one(sample_user_hashed)
    sample_user_hashed['_id'] = result.inserted_id
    return sample_user_hashed


@pytest.fixture
def multiple_test_users(mock_users_collection):
    """Create multiple test users"""
    users = []
    for i in range(3):
        password_hash = bcrypt.hashpw(
            f'password{i}'.encode('utf-8'),
            bcrypt.gensalt()
        ).decode('utf-8')
        
        user = {
            'email': f'user{i}@example.com',
            'password_hash': password_hash,
            'full_name': f'User {i}',
            'created_at': datetime.utcnow(),
            'last_login': None,
            'is_active': True
        }
        result = mock_users_collection.insert_one(user)
        user['_id'] = result.inserted_id
        users.append(user)
    
    return users


# ============================================================================
# USER SERVICE FIXTURES
# ============================================================================

@pytest.fixture
def user_service(monkeypatch, mock_db):
    """Create UserService with mocked database"""
    service = UserService()
    monkeypatch.setattr(service, 'db', mock_db)
    monkeypatch.setattr(service, 'users_collection', mock_db['users'])
    return service


# ============================================================================
# AUTHENTICATION FIXTURES
# ============================================================================

@pytest.fixture
def valid_login_data():
    """Valid login credentials"""
    return {
        'email': 'test@example.com',
        'password': 'password123'
    }


@pytest.fixture
def valid_signup_data():
    """Valid signup data"""
    return {
        'email': 'newuser@example.com',
        'password': 'securePass123',
        'full_name': 'New User'
    }


@pytest.fixture
def invalid_email_data():
    """Invalid email data"""
    return {
        'email': 'not-an-email',
        'password': 'password123',
        'full_name': 'Test User'
    }


@pytest.fixture
def short_password_data():
    """Data with password too short"""
    return {
        'email': 'test@example.com',
        'password': '12345',
        'full_name': 'Test User'
    }


# ============================================================================
# SPEECH-TO-TEXT FIXTURES
# ============================================================================

@pytest.fixture
def mock_audio_file():
    """Create a mock audio file"""
    from io import BytesIO
    audio_data = b'fake audio data'
    return BytesIO(audio_data)


@pytest.fixture
def audio_file_with_filename(mock_audio_file):
    """Mock audio file with filename attribute"""
    mock_audio_file.filename = 'test_audio.wav'
    return mock_audio_file


@pytest.fixture
def sarvam_api_success_response():
    """Mock successful Sarvam API response"""
    return {
        'transcript': 'This is a test transcript',
        'language_code': 'hi-IN'
    }


@pytest.fixture
def sarvam_api_error_response():
    """Mock error Sarvam API response"""
    return {
        'error': 'Invalid API key'
    }


# ============================================================================
# ENVIRONMENT FIXTURES
# ============================================================================

@pytest.fixture
def mock_env_vars(monkeypatch):
    """Mock environment variables"""
    monkeypatch.setenv('MONGODB_URI', 'mongodb://localhost:27017/')
    monkeypatch.setenv('DATABASE_NAME', 'velora_test_db')
    monkeypatch.setenv('SECRET_KEY', 'test-secret-key')
    monkeypatch.setenv('SARVAM_API_KEY', 'test-api-key-12345')


@pytest.fixture
def clear_env_vars(monkeypatch):
    """Clear environment variables"""
    monkeypatch.delenv('MONGODB_URI', raising=False)
    monkeypatch.delenv('DATABASE_NAME', raising=False)
    monkeypatch.delenv('SECRET_KEY', raising=False)
    monkeypatch.delenv('SARVAM_API_KEY', raising=False)


# ============================================================================
# MOCK EXTERNAL SERVICES
# ============================================================================

@pytest.fixture
def mock_sarvam_api(requests_mock):
    """Mock Sarvam AI API"""
    requests_mock.post(
        'https://api.sarvam.ai/speech-to-text',
        json={'transcript': 'Test transcript', 'language_code': 'hi-IN'},
        status_code=200
    )
    return requests_mock


# ============================================================================
# CLEANUP FIXTURES
# ============================================================================

@pytest.fixture(autouse=True)
def reset_database(mock_users_collection):
    """Automatically reset database before each test"""
    yield
    # Cleanup after test
    mock_users_collection.delete_many({})


# ============================================================================
# UTILITIES
# ============================================================================

@pytest.fixture
def capture_logs(caplog):
    """Capture log output"""
    import logging
    caplog.set_level(logging.INFO)
    return caplog
