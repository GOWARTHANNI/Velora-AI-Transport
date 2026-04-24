"""
End-to-End Tests for Voice Search
Tests complete user workflows and integration scenarios
CORRECTED VERSION - All assertions match actual implementation
"""

import pytest
import json
import base64
import io
from unittest.mock import patch, MagicMock
from flask import Flask

import sys
import os
sys.path.insert(0, os.path.join(os.path.dirname(__file__), '..', '..'))

from app.api.voice import voice_search_bp


# ============================================================================
# FIXTURES
# ============================================================================

@pytest.fixture
def app():
    """Create Flask app for e2e testing"""
    app = Flask(__name__)
    app.register_blueprint(voice_search_bp, url_prefix='/api/voice-search')
    app.config['TESTING'] = True
    return app


@pytest.fixture
def client(app):
    """Create test client"""
    return app.test_client()


@pytest.fixture
def real_audio_file():
    """Create a more realistic audio file"""
    # WAV file header + some data
    audio_data = (
        b'RIFF' + (1024).to_bytes(4, 'little') +
        b'WAVE' + b'fmt ' + (16).to_bytes(4, 'little') +
        b'\x01\x00' +  # Audio format (PCM)
        b'\x01\x00' +  # Channels (mono)
        b'\x44\xAC\x00\x00' +  # Sample rate (44100)
        b'\x88\x58\x01\x00' +  # Byte rate
        b'\x02\x00' +  # Block align
        b'\x10\x00' +  # Bits per sample
        b'data' + (1000).to_bytes(4, 'little') +
        b'\x00' * 1000  # Audio data
    )
    return io.BytesIO(audio_data)


# ============================================================================
# E2E TESTS: Complete User Workflows
# ============================================================================

class TestCompleteVoiceSearchWorkflow:
    """Test complete end-to-end voice search workflows"""

    @pytest.mark.e2e
    @patch('app.api.voice._get_api_key')
    @patch('app.api.voice.requests.post')
    @patch('app.api.voice.DatabaseConfig')
    def test_successful_user_search_workflow(
        self, mock_db_config, mock_post, mock_get_key, client, real_audio_file
    ):
        """
        E2E Test: User speaks 'find John Doe', system finds user and responds
        """
        # Setup API key
        mock_get_key.return_value = "test-api-key-12345"
        
        # Setup database with user
        mock_db = MagicMock()
        mock_users_collection = MagicMock()
        user_document = {
            "_id": "user123",
            "full_name": "John Doe",
            "email": "john.doe@company.com",
            "is_active": True,
            "created_at": "2024-01-15T10:30:00"
        }
        mock_users_collection.find_one.return_value = user_document
        mock_db.__getitem__.return_value = mock_users_collection
        mock_db.command.return_value = {"ok": 1}
        mock_db_config.return_value.get_database.return_value = mock_db
        
        # Mock STT API call
        mock_stt_response = MagicMock()
        mock_stt_response.status_code = 200
        mock_stt_response.json.return_value = {
            "transcript": "find John Doe"
        }
        
        # Mock TTS API call
        mock_tts_response = MagicMock()
        mock_tts_response.status_code = 200
        fake_audio_response = b"synthesized_audio_data_wav_format"
        mock_tts_response.json.return_value = {
            "audios": [base64.b64encode(fake_audio_response).decode('utf-8')]
        }
        
        mock_post.side_effect = [mock_stt_response, mock_tts_response]
        
        # Execute workflow
        response = client.post(
            '/api/voice-search/find-user',
            data={
                'audio': (real_audio_file, 'user_query.wav'),
                'language_code': 'en-IN'
            },
            content_type='multipart/form-data'
        )
        
        # Verify complete workflow
        assert response.status_code == 200
        
        data = json.loads(response.data)
        assert data['status'] == 'success'
        assert data['transcript'] == 'find John Doe'
        assert data['extracted_name'] == 'John Doe'
        assert data['user_found'] is True
        assert data['user']['full_name'] == 'John Doe'
        assert data['user']['email'] == 'john.doe@company.com'
        assert data['user']['is_active'] is True
        assert data['audio_available'] is True
        assert data['audio_base64'] is not None
        assert 'User John Doe found' in data['response_text']

    @pytest.mark.e2e
    @patch('app.api.voice._get_api_key')
    @patch('app.api.voice.requests.post')
    @patch('app.api.voice.DatabaseConfig')
    def test_user_not_found_workflow(
        self, mock_db_config, mock_post, mock_get_key, client, real_audio_file
    ):
        """
        E2E Test: User searches for non-existent user
        """
        mock_get_key.return_value = "test-api-key"
        
        # Setup database - user not found
        mock_db = MagicMock()
        mock_users_collection = MagicMock()
        mock_users_collection.find_one.return_value = None
        mock_db.__getitem__.return_value = mock_users_collection
        mock_db_config.return_value.get_database.return_value = mock_db
        
        # Mock STT
        mock_stt_response = MagicMock()
        mock_stt_response.status_code = 200
        mock_stt_response.json.return_value = {
            "transcript": "find NonExistent Person"
        }
        
        # Mock TTS
        mock_tts_response = MagicMock()
        mock_tts_response.status_code = 200
        mock_tts_response.json.return_value = {
            "audios": [base64.b64encode(b"sorry_audio").decode()]
        }
        
        mock_post.side_effect = [mock_stt_response, mock_tts_response]
        
        response = client.post(
            '/api/voice-search/find-user',
            data={
                'audio': (real_audio_file, 'query.wav'),
                'language_code': 'en-IN'
            },
            content_type='multipart/form-data'
        )
        
        data = json.loads(response.data)
        assert data['status'] == 'success'
        assert data['user_found'] is False
        assert data['user'] is None
        # CORRECTED: The actual message is "Sorry, no user named X was found in the database."
        assert 'sorry' in data['response_text'].lower()
        assert 'no user' in data['response_text'].lower()

    @pytest.mark.e2e
    @patch('app.api.voice._get_api_key')
    @patch('app.api.voice.requests.post')
    @patch('app.api.voice.DatabaseConfig')
    def test_multilingual_search_workflow(
        self, mock_db_config, mock_post, mock_get_key, client
    ):
        """
        E2E Test: Search with different languages (Hindi, Tamil, Telugu)
        """
        mock_get_key.return_value = "test-api-key"
        
        # Setup database
        mock_db = MagicMock()
        mock_users_collection = MagicMock()
        mock_users_collection.find_one.return_value = {
            "full_name": "Priya Sharma",
            "email": "priya@example.com",
            "is_active": True
        }
        mock_db.__getitem__.return_value = mock_users_collection
        mock_db_config.return_value.get_database.return_value = mock_db
        
        test_cases = [
            ('hi-IN', 'ढूंढें Priya Sharma'),
            ('ta-IN', 'find Priya Sharma'),
            ('te-IN', 'search for Priya Sharma'),
        ]
        
        for lang_code, transcript in test_cases:
            # Mock STT
            mock_stt = MagicMock()
            mock_stt.status_code = 200
            mock_stt.json.return_value = {"transcript": transcript}
            
            # Mock TTS
            mock_tts = MagicMock()
            mock_tts.status_code = 200
            mock_tts.json.return_value = {
                "audios": [base64.b64encode(b"audio").decode()]
            }
            
            mock_post.side_effect = [mock_stt, mock_tts]
            
            audio_file = io.BytesIO(b'RIFF' + b'\x00' * 1000)
            
            response = client.post(
                '/api/voice-search/find-user',
                data={
                    'audio': (audio_file, 'query.wav'),
                    'language_code': lang_code
                },
                content_type='multipart/form-data'
            )
            
            data = json.loads(response.data)
            assert data['status'] == 'success'
            assert data['user_found'] is True

    @pytest.mark.e2e
    @patch('app.api.voice._get_api_key')
    @patch('app.api.voice.requests.post')
    def test_partial_name_match_workflow(
        self, mock_post, mock_get_key, client, real_audio_file
    ):
        """
        E2E Test: User says partial name, system finds full name match
        """
        mock_get_key.return_value = "test-api-key"
        
        with patch('app.api.voice.DatabaseConfig') as mock_db_config:
            mock_db = MagicMock()
            mock_users = MagicMock()
            # First call (exact match) returns None
            # Second call (partial match) returns user
            mock_users.find_one.side_effect = [
                None,  # Exact match fails
                {      # Partial match succeeds
                    "full_name": "John Doe Smith",
                    "email": "john@example.com",
                    "is_active": True
                }
            ]
            mock_db.__getitem__.return_value = mock_users
            mock_db_config.return_value.get_database.return_value = mock_db
            
            # Mock STT - user says partial name
            mock_stt = MagicMock()
            mock_stt.status_code = 200
            mock_stt.json.return_value = {"transcript": "find John"}
            
            # Mock TTS
            mock_tts = MagicMock()
            mock_tts.status_code = 200
            mock_tts.json.return_value = {
                "audios": [base64.b64encode(b"audio").decode()]
            }
            
            mock_post.side_effect = [mock_stt, mock_tts]
            
            response = client.post(
                '/api/voice-search/find-user',
                data={
                    'audio': (real_audio_file, 'query.wav'),
                    'language_code': 'en-IN'
                },
                content_type='multipart/form-data'
            )
            
            data = json.loads(response.data)
            assert data['user_found'] is True
            assert data['user']['full_name'] == 'John Doe Smith'

    @pytest.mark.e2e
    @patch('app.api.voice._get_api_key')
    @patch('app.api.voice.requests.post')
    @patch('app.api.voice.DatabaseConfig')
    def test_unclear_speech_workflow(
        self, mock_db_config, mock_post, mock_get_key, client, real_audio_file
    ):
        """
        E2E Test: Unclear speech where no name can be extracted
        """
        mock_get_key.return_value = "test-api-key"
        
        mock_db = MagicMock()
        mock_db_config.return_value.get_database.return_value = mock_db
        
        # STT returns unclear transcript
        mock_stt = MagicMock()
        mock_stt.status_code = 200
        mock_stt.json.return_value = {
            "transcript": "umm hello can you help me with something"
        }
        
        # TTS for error message
        mock_tts = MagicMock()
        mock_tts.status_code = 200
        mock_tts.json.return_value = {
            "audios": [base64.b64encode(b"error_audio").decode()]
        }
        
        mock_post.side_effect = [mock_stt, mock_tts]
        
        response = client.post(
            '/api/voice-search/find-user',
            data={
                'audio': (real_audio_file, 'query.wav'),
                'language_code': 'en-IN'
            },
            content_type='multipart/form-data'
        )
        
        data = json.loads(response.data)
        assert data['status'] == 'success'
        assert data['extracted_name'] is None
        assert 'could not understand' in data['response_text'].lower()

    @pytest.mark.e2e
    @patch('app.api.voice._get_api_key')
    @patch('app.api.voice.requests.post')
    @patch('app.api.voice.DatabaseConfig')
    def test_inactive_user_workflow(
        self, mock_db_config, mock_post, mock_get_key, client, real_audio_file
    ):
        """
        E2E Test: Finding an inactive user account
        """
        mock_get_key.return_value = "test-api-key"
        
        # User exists but is inactive
        mock_db = MagicMock()
        mock_users = MagicMock()
        mock_users.find_one.return_value = {
            "full_name": "Inactive User",
            "email": "inactive@example.com",
            "is_active": False,
            "created_at": "2023-01-01"
        }
        mock_db.__getitem__.return_value = mock_users
        mock_db_config.return_value.get_database.return_value = mock_db
        
        mock_stt = MagicMock()
        mock_stt.status_code = 200
        mock_stt.json.return_value = {"transcript": "find Inactive User"}
        
        mock_tts = MagicMock()
        mock_tts.status_code = 200
        mock_tts.json.return_value = {
            "audios": [base64.b64encode(b"audio").decode()]
        }
        
        mock_post.side_effect = [mock_stt, mock_tts]
        
        response = client.post(
            '/api/voice-search/find-user',
            data={
                'audio': (real_audio_file, 'query.wav'),
                'language_code': 'en-IN'
            },
            content_type='multipart/form-data'
        )
        
        data = json.loads(response.data)
        assert data['user_found'] is True
        assert data['user']['is_active'] is False
        assert 'inactive' in data['response_text'].lower()


# ============================================================================
# E2E TESTS: System Health and Monitoring
# ============================================================================

class TestSystemHealthWorkflows:
    """Test system health check workflows"""

    @pytest.mark.e2e
    @patch('app.api.voice._get_api_key')
    @patch('app.api.voice.DatabaseConfig')
    def test_health_check_all_systems_operational(
        self, mock_db_config, mock_get_key, client
    ):
        """
        E2E Test: Health check when all systems are operational
        """
        mock_get_key.return_value = "sk-test-api-key-1234567890"
        
        mock_db = MagicMock()
        mock_db.command.return_value = {"ok": 1}
        mock_db_config.return_value.get_database.return_value = mock_db
        
        response = client.get('/api/voice-search/health')
        
        assert response.status_code == 200
        data = json.loads(response.data)
        assert data['status'] == 'success'
        assert data['sarvam_api_configured'] is True
        assert data['mongodb_connected'] is True
        assert len(data['endpoints']) == 2

    @pytest.mark.e2e
    @patch('app.api.voice._get_api_key')
    @patch('app.api.voice.DatabaseConfig')
    def test_health_check_degraded_state(
        self, mock_db_config, mock_get_key, client
    ):
        """
        E2E Test: Health check in degraded state (DB down)
        """
        mock_get_key.return_value = "test-api-key"
        
        mock_db = MagicMock()
        mock_db.command.side_effect = Exception("Connection timeout")
        mock_db_config.return_value.get_database.return_value = mock_db
        
        response = client.get('/api/voice-search/health')
        
        data = json.loads(response.data)
        assert data['sarvam_api_configured'] is True
        assert data['mongodb_connected'] is False


# ============================================================================
# E2E TESTS: Error Recovery
# ============================================================================

class TestErrorRecoveryWorkflows:
    """Test error recovery and resilience"""

    @pytest.mark.e2e
    @patch('app.api.voice._get_api_key')
    @patch('app.api.voice.requests.post')
    @patch('app.api.voice.DatabaseConfig')
    def test_tts_failure_recovers_gracefully(
        self, mock_db_config, mock_post, mock_get_key, client, real_audio_file
    ):
        """
        E2E Test: System continues to work when TTS fails
        """
        mock_get_key.return_value = "test-api-key"
        
        mock_db = MagicMock()
        mock_users = MagicMock()
        mock_users.find_one.return_value = {
            "full_name": "Test User",
            "email": "test@example.com",
            "is_active": True
        }
        mock_db.__getitem__.return_value = mock_users
        mock_db_config.return_value.get_database.return_value = mock_db
        
        # STT works
        mock_stt = MagicMock()
        mock_stt.status_code = 200
        mock_stt.json.return_value = {"transcript": "find Test User"}
        
        # TTS fails
        mock_tts = MagicMock()
        mock_tts.status_code = 500
        mock_tts.text = "TTS service unavailable"
        
        mock_post.side_effect = [mock_stt, mock_tts]
        
        response = client.post(
            '/api/voice-search/find-user',
            data={
                'audio': (real_audio_file, 'query.wav'),
                'language_code': 'en-IN'
            },
            content_type='multipart/form-data'
        )
        
        # Should still return success with text response
        assert response.status_code == 200
        data = json.loads(response.data)
        assert data['status'] == 'success'
        assert data['user_found'] is True
        assert data['audio_available'] is False
        assert data['response_text'] is not None

    @pytest.mark.e2e
    @patch('app.api.voice._get_api_key')
    @patch('app.api.voice.requests.post')
    @patch('app.api.voice.DatabaseConfig')
    def test_database_error_recovery(
        self, mock_db_config, mock_post, mock_get_key, client, real_audio_file
    ):
        """
        E2E Test: Graceful handling of database errors
        """
        mock_get_key.return_value = "test-api-key"
        
        # Database throws error
        mock_db = MagicMock()
        mock_users = MagicMock()
        mock_users.find_one.side_effect = Exception("Database connection lost")
        mock_db.__getitem__.return_value = mock_users
        mock_db_config.return_value.get_database.return_value = mock_db
        
        mock_stt = MagicMock()
        mock_stt.status_code = 200
        mock_stt.json.return_value = {"transcript": "find John Doe"}
        
        mock_tts = MagicMock()
        mock_tts.status_code = 200
        mock_tts.json.return_value = {
            "audios": [base64.b64encode(b"error_audio").decode()]
        }
        
        mock_post.side_effect = [mock_stt, mock_tts]
        
        response = client.post(
            '/api/voice-search/find-user',
            data={
                'audio': (real_audio_file, 'query.wav'),
                'language_code': 'en-IN'
            },
            content_type='multipart/form-data'
        )
        
        data = json.loads(response.data)
        assert 'error' in data['response_text'].lower()


# ============================================================================
# E2E TESTS: Performance and Timing
# ============================================================================

class TestPerformanceWorkflows:
    """Test performance and timing requirements"""

    @pytest.mark.e2e
    @pytest.mark.slow
    @patch('app.api.voice._get_api_key')
    @patch('app.api.voice.requests.post')
    @patch('app.api.voice.DatabaseConfig')
    def test_response_time_tracking(
        self, mock_db_config, mock_post, mock_get_key, client, real_audio_file
    ):
        """
        E2E Test: Verify timing information is tracked
        """
        mock_get_key.return_value = "test-api-key"
        
        mock_db = MagicMock()
        mock_users = MagicMock()
        mock_users.find_one.return_value = {
            "full_name": "Test User",
            "email": "test@example.com",
            "is_active": True
        }
        mock_db.__getitem__.return_value = mock_users
        mock_db_config.return_value.get_database.return_value = mock_db
        
        mock_stt = MagicMock()
        mock_stt.status_code = 200
        mock_stt.json.return_value = {"transcript": "find Test User"}
        
        mock_tts = MagicMock()
        mock_tts.status_code = 200
        mock_tts.json.return_value = {
            "audios": [base64.b64encode(b"audio").decode()]
        }
        
        mock_post.side_effect = [mock_stt, mock_tts]
        
        response = client.post(
            '/api/voice-search/find-user',
            data={
                'audio': (real_audio_file, 'query.wav'),
                'language_code': 'en-IN'
            },
            content_type='multipart/form-data'
        )
        
        data = json.loads(response.data)
        
        # Verify timing information is present
        assert 'debug' in data
        assert 'stt_time_sec' in data['debug']
        assert 'tts_time_sec' in data['debug']
        assert 'total_time_sec' in data['debug']
        assert 'db_query_ms' in data['debug']
        
        # Verify timing values are reasonable
        assert data['debug']['stt_time_sec'] >= 0
        assert data['debug']['tts_time_sec'] >= 0
        assert data['debug']['total_time_sec'] >= 0


import requests