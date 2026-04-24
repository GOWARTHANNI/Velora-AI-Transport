"""
Unit Tests for Database Configuration
Tests DatabaseConfig class and MongoDB connection handling
"""

import pytest
from unittest.mock import Mock, patch, MagicMock
from pymongo.errors import ConnectionFailure


# ============================================================================
# IMPORT DATABASE CONFIG
# ============================================================================

from app.services.mongodb import DatabaseConfig


# ============================================================================
# TEST DATABASE CONFIG
# ============================================================================

@pytest.mark.unit
@pytest.mark.database
class TestDatabaseConfig:
    """Test cases for DatabaseConfig class"""
    
    def test_singleton_pattern(self):
        """Test that DatabaseConfig follows singleton pattern"""
        db1 = DatabaseConfig()
        db2 = DatabaseConfig()
        
        assert db1 is db2
    
    @patch('app.services.mongodb.MongoClient')
    def test_successful_connection(self, mock_mongo_client, monkeypatch):
        """Test successful MongoDB connection"""
        # Setup mock
        mock_client_instance = MagicMock()
        mock_mongo_client.return_value = mock_client_instance
        mock_client_instance.admin.command.return_value = {'ok': 1}
        
        # Set environment variables
        monkeypatch.setenv('MONGODB_URI', 'mongodb://localhost:27017/')
        monkeypatch.setenv('DATABASE_NAME', 'test_db')
        
        # Create new instance
        DatabaseConfig._instance = None
        DatabaseConfig._client = None
        DatabaseConfig._db = None
        
        db_config = DatabaseConfig()
        
        # Verify connection was attempted
        assert mock_mongo_client.called
    
    @patch('app.services.mongodb.MongoClient')
    def test_connection_failure(self, mock_mongo_client, monkeypatch, capsys):
        """Test MongoDB connection failure"""
        # Setup mock to raise ConnectionFailure
        mock_mongo_client.side_effect = ConnectionFailure("Connection failed")
        
        # Set environment variables
        monkeypatch.setenv('MONGODB_URI', 'mongodb://localhost:27017/')
        monkeypatch.setenv('DATABASE_NAME', 'test_db')
        
        # Reset singleton
        DatabaseConfig._instance = None
        DatabaseConfig._client = None
        DatabaseConfig._db = None
        
        db_config = DatabaseConfig()
        
        # Verify error was caught
        captured = capsys.readouterr()
        assert 'Failed to connect to MongoDB' in captured.out
    
    def test_get_database_returns_database(self, mock_db):
        """Test get_database returns database instance"""
        db_config = DatabaseConfig()
        db_config._db = mock_db
        
        result = db_config.get_database()
        
        assert result is not None
        assert result == mock_db
    
    def test_get_collection(self, mock_db):
        """Test get_collection returns collection"""
        db_config = DatabaseConfig()
        db_config._db = mock_db
        
        collection = db_config.get_collection('users')
        
        assert collection is not None
    
    @patch('app.services.mongodb.MongoClient')
    def test_close_connection(self, mock_mongo_client):
        """Test closing database connection"""
        mock_client = MagicMock()
        mock_mongo_client.return_value = mock_client
        
        DatabaseConfig._instance = None
        DatabaseConfig._client = None
        DatabaseConfig._db = None
        
        db_config = DatabaseConfig()
        db_config._client = mock_client
        db_config.close()
        
        mock_client.close.assert_called_once()
    
    def test_default_mongodb_uri(self, monkeypatch):
        """Test default MongoDB URI when not set in environment"""
        monkeypatch.delenv('MONGODB_URI', raising=False)
        monkeypatch.delenv('DATABASE_NAME', raising=False)
        
        DatabaseConfig._instance = None
        DatabaseConfig._client = None
        DatabaseConfig._db = None
        
        # This would use default values
        # We're just testing it doesn't crash
        db_config = DatabaseConfig()
        assert db_config is not None
