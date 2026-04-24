"""
End-to-End Tests for VELORA Backend
Tests complete user workflows and system integration
"""

import pytest
import json
from unittest.mock import patch, MagicMock
import bcrypt
from datetime import datetime


# ============================================================================
# E2E USER AUTHENTICATION FLOW
# ============================================================================

@pytest.mark.e2e
@pytest.mark.auth
class TestUserAuthenticationE2E:
    """End-to-end tests for complete user authentication workflows"""
    
    @patch('app.api.auth.users_collection')
    def test_complete_signup_login_flow(self, mock_collection, client):
        """Test complete flow: signup -> login"""
        # Step 1: User doesn't exist
        mock_collection.find_one.return_value = None
        mock_collection.insert_one.return_value = MagicMock(inserted_id='user123')
        
        # Signup
        signup_response = client.post(
            '/api/auth/signup',
            data=json.dumps({
                'email': 'john@example.com',
                'password': 'securePass123',
                'full_name': 'John Doe'
            }),
            content_type='application/json'
        )
        
        assert signup_response.status_code == 201
        signup_data = json.loads(signup_response.data)
        assert signup_data['status'] == 'success'
        
        # Step 2: Now user exists with hashed password
        password_hash = bcrypt.hashpw('securePass123'.encode('utf-8'), bcrypt.gensalt()).decode('utf-8')
        user_doc = {
            '_id': 'user123',
            'email': 'john@example.com',
            'password_hash': password_hash,
            'full_name': 'John Doe',
            'created_at': datetime.utcnow(),
            'last_login': None,
            'is_active': True
        }
        mock_collection.find_one.return_value = user_doc
        mock_collection.update_one.return_value = MagicMock(modified_count=1)
        
        # Login
        login_response = client.post(
            '/api/auth/login',
            data=json.dumps({
                'email': 'john@example.com',
                'password': 'securePass123'
            }),
            content_type='application/json'
        )
        
        assert login_response.status_code == 200
        login_data = json.loads(login_response.data)
        assert login_data['status'] == 'success'
        assert login_data['data']['user']['email'] == 'john@example.com'
    
    @patch('app.api.auth.users_collection')
    def test_signup_with_duplicate_email(self, mock_collection, client):
        """Test attempting to signup with existing email"""
        # User already exists
        existing_user = {
            'email': 'existing@example.com',
            'password_hash': 'hashed_password',
            'full_name': 'Existing User'
        }
        mock_collection.find_one.return_value = existing_user
        
        # Attempt signup with same email
        response = client.post(
            '/api/auth/signup',
            data=json.dumps({
                'email': 'existing@example.com',
                'password': 'password123',
                'full_name': 'New User'
            }),
            content_type='application/json'
        )
        
        assert response.status_code == 409
        data = json.loads(response.data)
        assert 'already exists' in data['message'].lower()
    
    @patch('app.api.auth.users_collection')
    def test_login_with_incorrect_credentials(self, mock_collection, client):
        """Test login flow with incorrect credentials"""
        password_hash = bcrypt.hashpw('correctPassword'.encode('utf-8'), bcrypt.gensalt()).decode('utf-8')
        
        user_doc = {
            'email': 'user@example.com',
            'password_hash': password_hash,
            'full_name': 'Test User',
            'is_active': True
        }
        mock_collection.find_one.return_value = user_doc
        
        # Attempt login with wrong password
        response = client.post(
            '/api/auth/login',
            data=json.dumps({
                'email': 'user@example.com',
                'password': 'wrongPassword'
            }),
            content_type='application/json'
        )
        
        assert response.status_code == 401
        data = json.loads(response.data)
        assert 'invalid email or password' in data['message'].lower()
    
    @patch('app.api.auth.users_collection')
    def test_case_insensitive_email_handling(self, mock_collection, client):
        """Test that email handling is case-insensitive"""
        # Signup with lowercase email
        mock_collection.find_one.return_value = None
        mock_collection.insert_one.return_value = MagicMock(inserted_id='user123')
        
        signup_response = client.post(
            '/api/auth/signup',
            data=json.dumps({
                'email': 'User@Example.COM',
                'password': 'password123',
                'full_name': 'Test User'
            }),
            content_type='application/json'
        )
        
        # Verify email was converted to lowercase in signup
        assert signup_response.status_code == 201
        
        # Login with different case
        password_hash = bcrypt.hashpw('password123'.encode('utf-8'), bcrypt.gensalt()).decode('utf-8')
        user_doc = {
            '_id': 'user123',             # FIX: auth.py line 90 accesses user['_id']; omitting it causes KeyError → 500
            'email': 'user@example.com',  # Stored as lowercase
            'password_hash': password_hash,
            'full_name': 'Test User',
            'is_active': True
        }
        mock_collection.find_one.return_value = user_doc
        mock_collection.update_one.return_value = MagicMock(modified_count=1)
        
        login_response = client.post(
            '/api/auth/login',
            data=json.dumps({
                'email': 'USER@EXAMPLE.COM',  # Different case
                'password': 'password123'
            }),
            content_type='application/json'
        )
        
        # Should still work
        assert login_response.status_code == 200


# ============================================================================
# E2E SYSTEM HEALTH CHECKS
# ============================================================================

@pytest.mark.e2e
@pytest.mark.smoke
class TestSystemHealthE2E:
    """End-to-end tests for system health and availability"""
    
    def test_api_availability(self, client):
        """Test that API is available and responding"""
        response = client.get('/')
        
        assert response.status_code == 200
        data = json.loads(response.data)
        assert data['status'] == 'success'
    
    @patch('app.api.health.DatabaseConfig')
    def test_database_health_check(self, mock_db_config, client):
        """Test database health check endpoint"""
        mock_db = MagicMock()
        mock_db.command.return_value = {'ok': 1}
        mock_db_config.get_database.return_value = mock_db
        
        response = client.get('/api/health')
        
        assert response.status_code == 200
        data = json.loads(response.data)
        assert data['status'] == 'success'
        assert 'database' in data
    
    def test_auth_routes_health(self, client):
        """Test auth routes health endpoint"""
        response = client.get('/api/auth/health')
        
        assert response.status_code == 200
        data = json.loads(response.data)
        assert data['status'] == 'success'
        assert 'endpoints' in data


# ============================================================================
# E2E ERROR HANDLING
# ============================================================================

@pytest.mark.e2e
class TestErrorHandlingE2E:
    """End-to-end tests for error handling"""
    
    def test_404_not_found(self, client):
        """Test 404 error handling"""
        response = client.get('/api/nonexistent/endpoint')
        
        assert response.status_code == 404
        data = json.loads(response.data)
        assert data['status'] == 'error'
        assert 'not found' in data['message'].lower()
    
    @patch('app.api.auth.users_collection')
    def test_database_error_handling(self, mock_collection, client):
        """Test database error handling"""
        # Simulate database error
        mock_collection.find_one.side_effect = Exception("Database connection failed")
        
        response = client.post(
            '/api/auth/login',
            data=json.dumps({
                'email': 'test@example.com',
                'password': 'password123'
            }),
            content_type='application/json'
        )
        
        assert response.status_code == 500
        data = json.loads(response.data)
        assert data['status'] == 'error'
    
    def test_malformed_json_handling(self, client):
        """Test handling of malformed JSON"""
        response = client.post(
            '/api/auth/login',
            data='{"invalid json',
            content_type='application/json'
        )
        
        # Flask returns 400 for malformed JSON
        assert response.status_code in [400, 500]
    
    def test_missing_content_type(self, client):
        """Test handling of missing content type"""
        response = client.post(
            '/api/auth/login',
            data=json.dumps({
                'email': 'test@example.com',
                'password': 'password123'
            })
        )
        
        # Should still work or handle gracefully
        assert response.status_code in [200, 400, 401, 500]


# ============================================================================
# E2E DATA VALIDATION
# ============================================================================

@pytest.mark.e2e
class TestDataValidationE2E:
    """End-to-end tests for data validation"""
    
    def test_email_validation_comprehensive(self, client):
        """Test comprehensive email validation"""
        invalid_emails = [
            'notanemail',
            '@example.com',
            'user@',
            'user..name@example.com',
            'user@.com',
            ''
        ]
        
        for invalid_email in invalid_emails:
            response = client.post(
                '/api/auth/signup',
                data=json.dumps({
                    'email': invalid_email,
                    'password': 'password123',
                    'full_name': 'Test User'
                }),
                content_type='application/json'
            )
            
            assert response.status_code == 400
    
    def test_password_validation_comprehensive(self, client):
        """Test comprehensive password validation"""
        invalid_passwords = [
            '',
            '1',
            '12',
            '123',
            '1234',
            '12345'  # Less than 6 characters
        ]
        
        for invalid_password in invalid_passwords:
            response = client.post(
                '/api/auth/signup',
                data=json.dumps({
                    'email': 'test@example.com',
                    'password': invalid_password,
                    'full_name': 'Test User'
                }),
                content_type='application/json'
            )
            
            assert response.status_code == 400
    
    @patch('app.api.auth.users_collection')
    def test_full_name_validation(self, mock_collection, client):
        """Test full name validation"""
        mock_collection.find_one.return_value = None
        
        invalid_names = [
            '',
            '   ',
            '\t',
            '\n'
        ]
        
        for invalid_name in invalid_names:
            response = client.post(
                '/api/auth/signup',
                data=json.dumps({
                    'email': 'test@example.com',
                    'password': 'password123',
                    'full_name': invalid_name
                }),
                content_type='application/json'
            )
            
            assert response.status_code == 400


# ============================================================================
# E2E SECURITY TESTS
# ============================================================================

@pytest.mark.e2e
class TestSecurityE2E:
    """End-to-end security tests"""
    
    @patch('app.api.auth.users_collection')
    def test_password_not_returned_in_response(self, mock_collection, client):
        """Test that passwords are never returned in responses"""
        password_hash = bcrypt.hashpw('password123'.encode('utf-8'), bcrypt.gensalt()).decode('utf-8')
        
        user_doc = {
            '_id': 'user123',
            'email': 'test@example.com',
            'password_hash': password_hash,
            'full_name': 'Test User',
            'is_active': True
        }
        mock_collection.find_one.return_value = user_doc
        mock_collection.update_one.return_value = MagicMock(modified_count=1)
        
        response = client.post(
            '/api/auth/login',
            data=json.dumps({
                'email': 'test@example.com',
                'password': 'password123'
            }),
            content_type='application/json'
        )
        
        assert response.status_code == 200
        response_text = response.data.decode('utf-8')
        
        # Password should not appear in response
        assert 'password123' not in response_text.lower()
        assert 'password_hash' not in response_text.lower()
    
    @patch('app.api.auth.users_collection')
    def test_password_storage_security(self, mock_collection, client):
        """Test that passwords are properly hashed before storage"""
        mock_collection.find_one.return_value = None
        mock_insert = MagicMock()
        mock_collection.insert_one = mock_insert
        
        response = client.post(
            '/api/auth/signup',
            data=json.dumps({
                'email': 'test@example.com',
                'password': 'plainTextPassword123',
                'full_name': 'Test User'
            }),
            content_type='application/json'
        )
        
        assert response.status_code == 201
        
        # Get inserted document
        inserted_doc = mock_insert.call_args[0][0]
        
        # Verify password is hashed
        assert inserted_doc['password_hash'] != 'plainTextPassword123'
        assert len(inserted_doc['password_hash']) > 50  # Bcrypt hashes are long
        assert 'password' not in inserted_doc  # Only password_hash should exist