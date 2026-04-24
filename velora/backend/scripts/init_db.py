"""
Initialize VELORA Database with Test Users
"""

import sys
import os
from datetime import datetime
import bcrypt

# Add parent directory to path
sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))

from app.services.mongodb import DatabaseConfig

def create_test_users():
    """Create test users in the database"""
    
    # Initialize database
    db_config = DatabaseConfig()
    db = db_config.get_database()
    users_collection = db['users']
    
    # Test users data
    test_users = [
        {
            'email': 'admin@velora.com',
            'password': 'admin123',
            'full_name': 'Admin User'
        },
        {
            'email': 'user@example.com',
            'password': 'password123',
            'full_name': 'Test User'
        },
        {
            'email': 'demo@velora.com',
            'password': 'demo123',
            'full_name': 'Demo User'
        }
    ]
    
    print("\n🔧 Initializing VELORA Database...")
    print("=" * 50)
    
    created_count = 0
    skipped_count = 0
    
    for user_data in test_users:
        email = user_data['email']
        
        # Check if user already exists
        existing_user = users_collection.find_one({'email': email})
        
        if existing_user:
            print(f"⏭️  Skipped: {email} (already exists)")
            skipped_count += 1
            continue
        
        # Hash password with bcrypt
        password_hash = bcrypt.hashpw(
            user_data['password'].encode('utf-8'),
            bcrypt.gensalt()
        ).decode('utf-8')
        
        # Create user document
        user_doc = {
            'email': email,
            'password_hash': password_hash,
            'full_name': user_data['full_name'],
            'created_at': datetime.utcnow(),
            'last_login': None,
            'is_active': True
        }
        
        # Insert into database
        users_collection.insert_one(user_doc)
        print(f"✅ Created user: {email} | Password: {user_data['password']}")
        created_count += 1
    
    print("=" * 50)
    print(f"\n📊 Summary:")
    print(f"   ✅ Created: {created_count} users")
    print(f"   ⏭️  Skipped: {skipped_count} users")
    print(f"   📦 Total: {users_collection.count_documents({})} users in database")
    
    if created_count > 0:
        print("\n🔐 Test Credentials:")
        print("=" * 50)
        for user_data in test_users:
            print(f"   Email: {user_data['email']}")
            print(f"   Password: {user_data['password']}")
            print("-" * 50)


def list_users():
    """List all users in the database"""
    
    db_config = DatabaseConfig()
    db = db_config.get_database()
    users_collection = db['users']
    
    users = list(users_collection.find())
    
    print("\n📋 Users in Database:")
    print("=" * 50)
    
    if not users:
        print("❌ No users found")
    else:
        for user in users:
            print(f"📧 {user['email']}")
            print(f"   Name: {user.get('full_name', 'N/A')}")
            print(f"   Created: {user.get('created_at', 'N/A')}")
            print(f"   Last Login: {user.get('last_login', 'Never')}")
            print(f"   Active: {user.get('is_active', True)}")
            print("-" * 50)
    
    print(f"\n📊 Total Users: {len(users)}")


def delete_all_users():
    """Delete all users from the database"""
    
    db_config = DatabaseConfig()
    db = db_config.get_database()
    users_collection = db['users']
    
    count = users_collection.count_documents({})
    
    if count == 0:
        print("\n❌ No users to delete")
        return
    
    print(f"\n⚠️  WARNING: About to delete {count} users!")
    response = input("Are you sure? (yes/no): ")
    
    if response.lower() == 'yes':
        result = users_collection.delete_many({})
        print(f"\n✅ Deleted {result.deleted_count} users")
    else:
        print("\n❌ Cancelled")


if __name__ == "__main__":
    import argparse
    
    parser = argparse.ArgumentParser(description='Manage VELORA Database Users')
    parser.add_argument('--list', action='store_true', help='List all users')
    parser.add_argument('--delete', action='store_true', help='Delete all users')
    parser.add_argument('--create', action='store_true', help='Create test users')
    
    args = parser.parse_args()
    
    if args.list:
        list_users()
    elif args.delete:
        delete_all_users()
    elif args.create:
        create_test_users()
    else:
        # Default action: create test users
        create_test_users()