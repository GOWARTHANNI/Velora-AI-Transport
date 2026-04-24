"""
Unit Tests for User Models and Validation
Tests Pydantic models and UserService class
"""

import pytest
from datetime import datetime
from pydantic import ValidationError
import bcrypt


# ============================================================================
# IMPORT MODELS
# ============================================================================

from app.models.schemas import UserLogin, UserSignup, UserResponse, UserService


# ============================================================================
# TEST USERLOGIN MODEL
# ============================================================================

@pytest.mark.unit
class TestUserLoginModel:
    """Test cases for UserLogin Pydantic model"""
    
    def test_valid_login_data(self):
        """Test UserLogin with valid data"""
        user = UserLogin(email='test@example.com', password='password123')
        assert user.email == 'test@example.com'
        assert user.password == 'password123'
    
    def test_invalid_email_format(self):
        """Test UserLogin with invalid email format"""
        with pytest.raises(ValidationError) as exc_info:
            UserLogin(email='not-an-email', password='password123')
        assert 'email' in str(exc_info.value).lower()
    
    def test_password_too_short(self):
        """Test UserLogin with password shorter than 6 characters"""
        with pytest.raises(ValidationError) as exc_info:
            UserLogin(email='test@example.com', password='12345')
        assert 'password' in str(exc_info.value).lower()
    
    def test_missing_email(self):
        """Test UserLogin with missing email"""
        with pytest.raises(ValidationError):
            UserLogin(password='password123')
    
    def test_missing_password(self):
        """Test UserLogin with missing password"""
        with pytest.raises(ValidationError):
            UserLogin(email='test@example.com')
    
    def test_empty_email(self):
        """Test UserLogin with empty email"""
        with pytest.raises(ValidationError):
            UserLogin(email='', password='password123')
    
    def test_empty_password(self):
        """Test UserLogin with empty password"""
        with pytest.raises(ValidationError):
            UserLogin(email='test@example.com', password='')


# ============================================================================
# TEST USERSIGNUP MODEL
# ============================================================================

@pytest.mark.unit
class TestUserSignupModel:
    """Test cases for UserSignup Pydantic model"""
    
    def test_valid_signup_data(self):
        """Test UserSignup with valid data"""
        user = UserSignup(
            email='test@example.com',
            password='password123',
            full_name='Test User'
        )
        assert user.email == 'test@example.com'
        assert user.password == 'password123'
        assert user.full_name == 'Test User'
    
    def test_email_lowercase_conversion(self):
        """Test that email is converted to lowercase"""
        user = UserSignup(
            email='Test@EXAMPLE.COM',
            password='password123',
            full_name='Test User'
        )
        assert user.email == 'test@example.com'
    
    def test_email_whitespace_trimmed(self):
        """Test that email whitespace is trimmed"""
        user = UserSignup(
            email='  test@example.com  ',
            password='password123',
            full_name='Test User'
        )
        assert user.email == 'test@example.com'
    
    def test_full_name_whitespace_trimmed(self):
        """Test that full name whitespace is trimmed"""
        user = UserSignup(
            email='test@example.com',
            password='password123',
            full_name='  Test User  '
        )
        assert user.full_name == 'Test User'
    
    def test_empty_full_name_raises_error(self):
        """Test that empty full name raises validation error"""
        with pytest.raises(ValidationError) as exc_info:
            UserSignup(
                email='test@example.com',
                password='password123',
                full_name='   '
            )
        assert 'full name cannot be empty' in str(exc_info.value).lower()
    
    def test_full_name_too_short(self):
        """Test UserSignup with full_name shorter than 1 character"""
        with pytest.raises(ValidationError):
            UserSignup(
                email='test@example.com',
                password='password123',
                full_name=''
            )
    
    def test_invalid_email_in_signup(self):
        """Test UserSignup with invalid email"""
        with pytest.raises(ValidationError):
            UserSignup(
                email='invalid-email',
                password='password123',
                full_name='Test User'
            )
    
    def test_password_too_short_in_signup(self):
        """Test UserSignup with short password"""
        with pytest.raises(ValidationError):
            UserSignup(
                email='test@example.com',
                password='123',
                full_name='Test User'
            )


# ============================================================================
# TEST USERRESPONSE MODEL
# ============================================================================

@pytest.mark.unit
class TestUserResponseModel:
    """Test cases for UserResponse Pydantic model"""
    
    def test_valid_user_response(self):
        """Test UserResponse with valid data"""
        user = UserResponse(
            email='test@example.com',
            full_name='Test User',
            is_active=True
        )
        assert user.email == 'test@example.com'
        assert user.full_name == 'Test User'
        assert user.is_active is True
    
    def test_user_response_with_dates(self):
        """Test UserResponse with datetime fields"""
        now = datetime.utcnow()
        user = UserResponse(
            email='test@example.com',
            full_name='Test User',
            is_active=True,
            created_at=now,
            last_login=now
        )
        assert user.created_at == now
        assert user.last_login == now
    
    def test_default_is_active_true(self):
        """Test that is_active defaults to True"""
        user = UserResponse(
            email='test@example.com',
            full_name='Test User'
        )
        assert user.is_active is True


# ============================================================================
# TEST USERSERVICE CLASS
# ============================================================================

@pytest.mark.unit
class TestUserService:
    """Test cases for UserService class"""
    
    def test_create_user_success(self, user_service, mock_users_collection):
        """Test successful user creation"""
        user = user_service.create_user(
            email='test@example.com',
            password='password123',
            full_name='Test User'
        )
        
        assert user['email'] == 'test@example.com'
        assert user['full_name'] == 'Test User'
        assert 'password_hash' in user
        assert user['password_hash'] != 'password123'  # Password should be hashed
        assert user['is_active'] is True
        assert '_id' in user
    
    def test_create_user_password_hashed(self, user_service):
        """Test that password is properly hashed"""
        user = user_service.create_user(
            email='test@example.com',
            password='password123',
            full_name='Test User'
        )
        
        # Verify password hash
        assert bcrypt.checkpw(
            'password123'.encode('utf-8'),
            user['password_hash'].encode('utf-8')
        )
    
    def test_create_user_email_lowercase(self, user_service):
        """Test that email is converted to lowercase"""
        user = user_service.create_user(
            email='Test@EXAMPLE.COM',
            password='password123',
            full_name='Test User'
        )
        
        assert user['email'] == 'test@example.com'
    
    def test_get_user_by_email_found(self, user_service, create_test_user):
        """Test getting user by email when user exists"""
        user = user_service.get_user_by_email('test@example.com')
        
        assert user is not None
        assert user['email'] == 'test@example.com'
    
    def test_get_user_by_email_not_found(self, user_service):
        """Test getting user by email when user doesn't exist"""
        user = user_service.get_user_by_email('nonexistent@example.com')
        
        assert user is None
    
    def test_get_user_by_email_case_insensitive(self, user_service, create_test_user):
        """Test that email lookup is case insensitive"""
        user = user_service.get_user_by_email('TEST@EXAMPLE.COM')
        
        assert user is not None
        assert user['email'] == 'test@example.com'
    
    def test_verify_password_correct(self, user_service):
        """Test password verification with correct password"""
        password = 'password123'
        password_hash = bcrypt.hashpw(password.encode('utf-8'), bcrypt.gensalt()).decode('utf-8')
        
        result = user_service.verify_password(password, password_hash)
        
        assert result is True
    
    def test_verify_password_incorrect(self, user_service):
        """Test password verification with incorrect password"""
        password_hash = bcrypt.hashpw('password123'.encode('utf-8'), bcrypt.gensalt()).decode('utf-8')
        
        result = user_service.verify_password('wrongpassword', password_hash)
        
        assert result is False
    
    def test_user_exists_true(self, user_service, create_test_user):
        """Test user_exists when user exists"""
        result = user_service.user_exists('test@example.com')
        
        assert result is True
    
    def test_user_exists_false(self, user_service):
        """Test user_exists when user doesn't exist"""
        result = user_service.user_exists('nonexistent@example.com')
        
        assert result is False
    
    def test_get_all_users(self, user_service, multiple_test_users):
        """Test getting all users"""
        users = user_service.get_all_users()
        
        assert len(users) == 3
        assert all('email' in user for user in users)
    
    def test_delete_user_success(self, user_service, create_test_user):
        """Test successful user deletion"""
        result = user_service.delete_user('test@example.com')
        
        assert result is True
        assert user_service.get_user_by_email('test@example.com') is None
    
    def test_delete_user_not_found(self, user_service):
        """Test deleting non-existent user"""
        result = user_service.delete_user('nonexistent@example.com')
        
        assert result is False
    
    def test_activate_user(self, user_service, mock_users_collection):
        """Test activating a user"""
        # Create inactive user
        user_service.create_user('test@example.com', 'password123', 'Test User')
        user_service.deactivate_user('test@example.com')
        
        result = user_service.activate_user('test@example.com')
        
        assert result is True
        user = user_service.get_user_by_email('test@example.com')
        assert user['is_active'] is True
    
    def test_deactivate_user(self, user_service, create_test_user):
        """Test deactivating a user"""
        result = user_service.deactivate_user('test@example.com')
        
        assert result is True
        user = user_service.get_user_by_email('test@example.com')
        assert user['is_active'] is False
    
    def test_update_last_login(self, user_service, create_test_user):
        """Test updating last login time"""
        user = user_service.get_user_by_email('test@example.com')
        result = user_service.update_last_login(user['_id'])
        
        assert result is True
        updated_user = user_service.get_user_by_email('test@example.com')
        assert updated_user['last_login'] is not None
