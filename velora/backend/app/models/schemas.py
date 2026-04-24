from pydantic import BaseModel, EmailStr, Field, field_validator
from typing import Optional
from datetime import datetime
import bcrypt
from app.services.mongodb import DatabaseConfig

# Pydantic Models for Validation

class UserLogin(BaseModel):
    """Model for user login validation"""
    email: EmailStr
    password: str = Field(min_length=6)

class UserSignup(BaseModel):
    """Model for user signup validation"""
    email: EmailStr
    password: str = Field(min_length=6)
    full_name: str = Field(min_length=1)
    
    @field_validator('email')
    @classmethod
    def email_lowercase(cls, v):
        """Convert email to lowercase"""
        return v.lower().strip()
    
    @field_validator('full_name')
    @classmethod
    def name_not_empty(cls, v):
        """Validate name is not empty"""
        if not v.strip():
            raise ValueError('Full name cannot be empty')
        return v.strip()

class UserResponse(BaseModel):
    """Model for user response"""
    email: EmailStr
    full_name: str
    is_active: bool = True
    created_at: Optional[datetime] = None
    last_login: Optional[datetime] = None

# User Service Class

class UserService:
    """Service class for user operations"""
    
    def __init__(self):
        self.db_config = DatabaseConfig()
        self.db = self.db_config.get_database()
        self.users_collection = self.db['users']
    
    def create_user(self, email: str, password: str, full_name: str) -> dict:
        """
        Create a new user in the database
        
        Args:
            email: User's email address
            password: Plain text password (will be hashed)
            full_name: User's full name
            
        Returns:
            dict: Created user document
        """
        # Hash password
        password_hash = bcrypt.hashpw(
            password.encode('utf-8'),
            bcrypt.gensalt()
        ).decode('utf-8')
        
        # Create user document
        user_doc = {
            'email': email.lower().strip(),
            'password_hash': password_hash,
            'full_name': full_name.strip(),
            'created_at': datetime.utcnow(),
            'last_login': None,
            'is_active': True
        }
        
        # Insert into database
        result = self.users_collection.insert_one(user_doc)
        user_doc['_id'] = result.inserted_id
        
        return user_doc
    
    def get_user_by_email(self, email: str) -> Optional[dict]:
        """
        Get user by email address
        
        Args:
            email: User's email address
            
        Returns:
            dict or None: User document if found
        """
        return self.users_collection.find_one({'email': email.lower().strip()})
    
    def verify_password(self, plain_password: str, password_hash: str) -> bool:
        """
        Verify password against hash
        
        Args:
            plain_password: Plain text password
            password_hash: Hashed password from database
            
        Returns:
            bool: True if password matches
        """
        return bcrypt.checkpw(
            plain_password.encode('utf-8'),
            password_hash.encode('utf-8')
        )
    
    def update_last_login(self, user_id) -> bool:
        """
        Update user's last login time
        
        Args:
            user_id: User's MongoDB ObjectId
            
        Returns:
            bool: True if update successful
        """
        result = self.users_collection.update_one(
            {'_id': user_id},
            {'$set': {'last_login': datetime.utcnow()}}
        )
        return result.modified_count > 0
    
    def user_exists(self, email: str) -> bool:
        """
        Check if user exists by email
        
        Args:
            email: User's email address
            
        Returns:
            bool: True if user exists
        """
        return self.users_collection.find_one({'email': email.lower().strip()}) is not None
    
    def get_all_users(self) -> list:
        """
        Get all users from database
        
        Returns:
            list: List of user documents
        """
        return list(self.users_collection.find())
    
    def delete_user(self, email: str) -> bool:
        """
        Delete user by email
        
        Args:
            email: User's email address
            
        Returns:
            bool: True if user was deleted
        """
        result = self.users_collection.delete_one({'email': email.lower().strip()})
        return result.deleted_count > 0
    
    def activate_user(self, email: str) -> bool:
        """
        Activate user account
        
        Args:
            email: User's email address
            
        Returns:
            bool: True if update successful
        """
        result = self.users_collection.update_one(
            {'email': email.lower().strip()},
            {'$set': {'is_active': True}}
        )
        return result.modified_count > 0
    
    def deactivate_user(self, email: str) -> bool:
        """
        Deactivate user account
        
        Args:
            email: User's email address
            
        Returns:
            bool: True if update successful
        """
        result = self.users_collection.update_one(
            {'email': email.lower().strip()},
            {'$set': {'is_active': False}}
        )
        return result.modified_count > 0