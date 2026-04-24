// lib/utils/constants.dart
// VELORA App Constants

class AppConstants {
  // App Information
  static const String appName = 'VELORA';
  static const String appTagline = 'Innovation & Elegance';
  static const String appVersion = '1.0.0';

  // Animation Durations (in milliseconds)
  static const int splashDuration = 5000;
  static const int logoDuration = 3000;
  static const int buttonAnimationDuration = 300;
  static const int pageTransitionDuration = 300;
  static const int starAnimationMin = 2000;
  static const int starAnimationMax = 4000;

  // UI Dimensions
  static const double borderRadius = 12.0;
  static const double buttonHeight = 56.0;
  static const double inputFieldHeight = 56.0;
  static const double logoSize = 120.0;
  static const double iconSize = 40.0;

  // Spacing
  static const double spacing4 = 4.0;
  static const double spacing8 = 8.0;
  static const double spacing12 = 12.0;
  static const double spacing16 = 16.0;
  static const double spacing20 = 20.0;
  static const double spacing24 = 24.0;
  static const double spacing30 = 30.0;
  static const double spacing40 = 40.0;
  static const double spacing50 = 50.0;
  static const double spacing60 = 60.0;

  // Font Sizes
  static const double fontSizeSmall = 11.0;
  static const double fontSizeNormal = 14.0;
  static const double fontSizeMedium = 16.0;
  static const double fontSizeLarge = 18.0;
  static const double fontSizeXLarge = 24.0;
  static const double fontSizeTitle = 36.0;
  static const double fontSizeHeader = 48.0;

  // Validation
  static const int minUsernameLength = 3;
  static const int minPasswordLength = 8;
  static const int maxUsernameLength = 30;
  static const int maxPasswordLength = 50;

  // API (Placeholder for future)
  static const String baseUrl = 'https://api.velora.com';
  static const int apiTimeout = 30000; // 30 seconds

  // Storage Keys
  static const String keyIsLoggedIn = 'isLoggedIn';
  static const String keyUserEmail = 'userEmail';
  static const String keyUserToken = 'userToken';
  static const String keyRememberMe = 'rememberMe';

  // Error Messages
  static const String errorGeneric = 'Something went wrong. Please try again.';
  static const String errorNetwork = 'Network error. Please check your connection.';
  static const String errorTimeout = 'Request timeout. Please try again.';
  static const String errorInvalidCredentials = 'Invalid email or password.';

  // Success Messages
  static const String successLogin = 'Login successful!';
  static const String successSignup = 'Signup successful!';
  static const String successPasswordReset = 'Reset code sent to your email!';

  // Validation Messages
  static const String validationEmailRequired = 'Email is required';
  static const String validationEmailInvalid = 'Please enter a valid email';
  static const String validationPasswordRequired = 'Password is required';
  static const String validationPasswordLength = 'Password must be at least 8 characters';
  static const String validationPasswordWeak = 'Password must include uppercase, lowercase, number, and special character';
  static const String validationPasswordMismatch = 'Passwords do not match';
  static const String validationUsernameRequired = 'Username is required';
  static const String validationUsernameLength = 'Username must be at least 3 characters';

  // Background
  static const int starCount = 50;
  static const int particleCount = 6;
}
