from flask import Blueprint, request, jsonify
from datetime import datetime
import bcrypt
from app.services.mongodb import DatabaseConfig
from app.models.schemas import UserLogin, UserSignup, UserService

# Create blueprint
auth_bp = Blueprint('auth', __name__)

# Get database
db_config = DatabaseConfig()
db = db_config.get_database()
users_collection = db['users']

@auth_bp.route('/login', methods=['POST'])
def login():
    """
    Login endpoint - validates email/password from MongoDB
    """
    import traceback
    try:

        print("=" * 50)
        print("🔍 LOGIN ENDPOINT CALLED")
        print("=" * 50)
        
        # Get request data
        data = request.get_json()
        print(f"📥 Received data: {data}")
        
        if not data:
            return jsonify({
                'status': 'error',
                'message': 'No data provided'
            }), 400
        
        email = data.get('email')
        password = data.get('password')
        
        print(f"📧 Email: {email}")
        print(f"🔑 Password: {'*' * len(password) if password else 'None'}")
        
        # Validate input
        if not email or not password:
            print("❌ Missing email or password")
            return jsonify({
                'status': 'error',
                'message': 'Email and password are required'
            }), 400
        
        # Validate with Pydantic
        try:
            user_login = UserLogin(email=email, password=password)
        except Exception as e:
            print(f"❌ Validation error: {e}")
            return jsonify({
                'status': 'error',
                'message': 'Invalid email format'
            }), 400
        
        print("🔍 Searching for user in MongoDB...")
        
        # Find user in database
        user = users_collection.find_one({'email': email})
        
        if not user:
            print(f"❌ User not found: {email}")
            return jsonify({
                'status': 'error',
                'message': 'Invalid email or password'
            }), 401
        
        print(f"✅ User found: {user.get('full_name', 'Unknown')}")
        print(f"🔍 Verifying password...")
        
        # Verify password
        password_hash = user.get('password_hash', '')
        
        if not bcrypt.checkpw(password.encode('utf-8'), password_hash.encode('utf-8')):
            print("❌ Password incorrect")
            return jsonify({
                'status': 'error',
                'message': 'Invalid email or password'
            }), 401
        
        print("✅ Password verified!")
        
        # Update last login time
        users_collection.update_one(
            {'_id': user['_id']},
            {'$set': {'last_login': datetime.utcnow()}}
        )
        
        print("✅ Last login time updated")
        print("✅ LOGIN SUCCESSFUL!")
        print("=" * 50)
        
        # Return success response
        return jsonify({
            'status': 'success',
            'message': 'Login successful',
            'data': {
                'user': {
                    'email': user['email'],
                    'full_name': user.get('full_name', ''),
                    'is_active': user.get('is_active', True)
                }
            }
        }), 200
        
    except Exception as e:
        print("=" * 50)
        print("❌ ERROR IN LOGIN:")
        print(str(e))
        print("=" * 50)
        import traceback
        traceback.print_exc()
        print("=" * 50)
        
        return jsonify({
            'status': 'error',
            'message': 'Internal server error'
        }), 500


@auth_bp.route('/signup', methods=['POST'])
def signup():
    """
    Signup endpoint - creates new user in MongoDB
    """
    try:
        print("=" * 50)
        print("🔍 SIGNUP ENDPOINT CALLED")
        print("=" * 50)
        
        # Get request data
        data = request.get_json()
        print(f"📥 Received data: {data}")
        
        if not data:
            return jsonify({
                'status': 'error',
                'message': 'No data provided'
            }), 400
        
        email = data.get('email')
        password = data.get('password')
        full_name = data.get('full_name', '')
        
        print(f"📧 Email: {email}")
        print(f"👤 Full name: {full_name}")
        
        # Validate input
        if not email or not password:
            return jsonify({
                'status': 'error',
                'message': 'Email and password are required'
            }), 400
        
        # Validate with Pydantic
        try:
            user_signup = UserSignup(
                email=email,
                password=password,
                full_name=full_name
            )
        except Exception as e:
            print(f"❌ Validation error: {e}")
            return jsonify({
                'status': 'error',
                'message': str(e)
            }), 400
        
        print("🔍 Checking if user already exists...")
        
        # Check if user already exists
        existing_user = users_collection.find_one({'email': email})
        
        if existing_user:
            print(f"❌ User already exists: {email}")
            return jsonify({
                'status': 'error',
                'message': 'User with this email already exists'
            }), 409
        
        print("✅ Email available")
        print("🔐 Hashing password...")
        
        # Hash password
        password_hash = bcrypt.hashpw(
            password.encode('utf-8'),
            bcrypt.gensalt()
        ).decode('utf-8')
        
        print("✅ Password hashed")
        print("💾 Creating user in MongoDB...")
        
        # Create user document
        user_doc = {
            'email': email,
            'password_hash': password_hash,
            'full_name': full_name,
            'created_at': datetime.utcnow(),
            'last_login': None,
            'is_active': True
        }
        
        # Insert into database
        result = users_collection.insert_one(user_doc)
        
        print(f"✅ User created with ID: {result.inserted_id}")
        print("✅ SIGNUP SUCCESSFUL!")
        print("=" * 50)
        
        # Return success response
        return jsonify({
            'status': 'success',
            'message': 'User created successfully',
            'data': {
                'user': {
                    'email': email,
                    'full_name': full_name
                }
            }
        }), 201
        
    except Exception as e:
        print("=" * 50)
        print("❌ ERROR IN SIGNUP:")
        print(str(e))
        print("=" * 50)
        import traceback
        traceback.print_exc()
        print("=" * 50)
        
        return jsonify({
            'status': 'error',
            'message': 'Internal server error'
        }), 500


@auth_bp.route('/verify-email', methods=['POST'])
def verify_email():
    """
    Email verification endpoint (placeholder for future implementation)
    """
    return jsonify({
        'status': 'success',
        'message': 'Email verification not implemented yet'
    }), 501


@auth_bp.route('/health', methods=['GET'])
def health():
    """
    Health check for auth routes
    """
    return jsonify({
        'status': 'success',
        'message': 'Auth routes are healthy',
        'endpoints': ['/login', '/signup', '/verify-email']
    }), 200