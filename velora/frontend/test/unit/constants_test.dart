// test/unit/constants_test.dart
// ─────────────────────────────────────────────────────────────────────────────
// Unit Tests — lib/utils/constants.dart
//
// Tests all app-wide constants to ensure consistency
// Run:  flutter test test/unit/constants_test.dart
// ─────────────────────────────────────────────────────────────────────────────

import 'package:flutter_test/flutter_test.dart';
import 'package:velora_app/utils/constants.dart';

void main() {
  // ═══════════════════════════════════════════════════════════════════════════
  // App Information
  // ═══════════════════════════════════════════════════════════════════════════
  group('AppConstants.appInformation', () {
    test('appName is VELORA', () {
      expect(AppConstants.appName, equals('VELORA'));
    });

    test('appTagline is defined', () {
      expect(AppConstants.appTagline, isNotEmpty);
      expect(AppConstants.appTagline, equals('Innovation & Elegance'));
    });

    test('appVersion follows semantic versioning', () {
      expect(AppConstants.appVersion, matches(RegExp(r'^\d+\.\d+\.\d+$')));
    });
  });

  // ═══════════════════════════════════════════════════════════════════════════
  // Animation Durations
  // ═══════════════════════════════════════════════════════════════════════════
  group('AppConstants.animationDurations', () {
    test('splashDuration is 5 seconds', () {
      expect(AppConstants.splashDuration, equals(5000));
    });

    test('logoDuration is 3 seconds', () {
      expect(AppConstants.logoDuration, equals(3000));
    });

    test('buttonAnimationDuration is 300ms', () {
      expect(AppConstants.buttonAnimationDuration, equals(300));
    });

    test('pageTransitionDuration is 300ms', () {
      expect(AppConstants.pageTransitionDuration, equals(300));
    });

    test('starAnimationMin is less than starAnimationMax', () {
      expect(AppConstants.starAnimationMin,
          lessThan(AppConstants.starAnimationMax));
    });

    test('starAnimationMin is 2 seconds', () {
      expect(AppConstants.starAnimationMin, equals(2000));
    });

    test('starAnimationMax is 4 seconds', () {
      expect(AppConstants.starAnimationMax, equals(4000));
    });

    test('all durations are positive', () {
      expect(AppConstants.splashDuration, greaterThan(0));
      expect(AppConstants.logoDuration, greaterThan(0));
      expect(AppConstants.buttonAnimationDuration, greaterThan(0));
      expect(AppConstants.pageTransitionDuration, greaterThan(0));
      expect(AppConstants.starAnimationMin, greaterThan(0));
      expect(AppConstants.starAnimationMax, greaterThan(0));
    });
  });

  // ═══════════════════════════════════════════════════════════════════════════
  // UI Dimensions
  // ═══════════════════════════════════════════════════════════════════════════
  group('AppConstants.uiDimensions', () {
    test('borderRadius is 12.0', () {
      expect(AppConstants.borderRadius, equals(12.0));
    });

    test('buttonHeight is 56.0', () {
      expect(AppConstants.buttonHeight, equals(56.0));
    });

    test('inputFieldHeight is 56.0', () {
      expect(AppConstants.inputFieldHeight, equals(56.0));
    });

    test('buttonHeight equals inputFieldHeight', () {
      expect(AppConstants.buttonHeight, equals(AppConstants.inputFieldHeight));
    });

    test('logoSize is 120.0', () {
      expect(AppConstants.logoSize, equals(120.0));
    });

    test('iconSize is 40.0', () {
      expect(AppConstants.iconSize, equals(40.0));
    });

    test('all dimensions are positive', () {
      expect(AppConstants.borderRadius, greaterThan(0));
      expect(AppConstants.buttonHeight, greaterThan(0));
      expect(AppConstants.inputFieldHeight, greaterThan(0));
      expect(AppConstants.logoSize, greaterThan(0));
      expect(AppConstants.iconSize, greaterThan(0));
    });
  });

  // ═══════════════════════════════════════════════════════════════════════════
  // Spacing
  // ═══════════════════════════════════════════════════════════════════════════
  group('AppConstants.spacing', () {
    test('spacing values are in ascending order', () {
      expect(AppConstants.spacing4, lessThan(AppConstants.spacing8));
      expect(AppConstants.spacing8, lessThan(AppConstants.spacing12));
      expect(AppConstants.spacing12, lessThan(AppConstants.spacing16));
      expect(AppConstants.spacing16, lessThan(AppConstants.spacing20));
      expect(AppConstants.spacing20, lessThan(AppConstants.spacing24));
      expect(AppConstants.spacing24, lessThan(AppConstants.spacing30));
      expect(AppConstants.spacing30, lessThan(AppConstants.spacing40));
      expect(AppConstants.spacing40, lessThan(AppConstants.spacing50));
      expect(AppConstants.spacing50, lessThan(AppConstants.spacing60));
    });

    test('spacing4 is 4.0', () {
      expect(AppConstants.spacing4, equals(4.0));
    });

    test('spacing8 is 8.0', () {
      expect(AppConstants.spacing8, equals(8.0));
    });

    test('spacing60 is 60.0', () {
      expect(AppConstants.spacing60, equals(60.0));
    });

    test('all spacing values are positive', () {
      expect(AppConstants.spacing4, greaterThan(0));
      expect(AppConstants.spacing8, greaterThan(0));
      expect(AppConstants.spacing12, greaterThan(0));
      expect(AppConstants.spacing16, greaterThan(0));
      expect(AppConstants.spacing20, greaterThan(0));
      expect(AppConstants.spacing24, greaterThan(0));
      expect(AppConstants.spacing30, greaterThan(0));
      expect(AppConstants.spacing40, greaterThan(0));
      expect(AppConstants.spacing50, greaterThan(0));
      expect(AppConstants.spacing60, greaterThan(0));
    });
  });

  // ═══════════════════════════════════════════════════════════════════════════
  // Font Sizes
  // ═══════════════════════════════════════════════════════════════════════════
  group('AppConstants.fontSizes', () {
    test('font sizes are in ascending order', () {
      expect(AppConstants.fontSizeSmall, lessThan(AppConstants.fontSizeNormal));
      expect(
          AppConstants.fontSizeNormal, lessThan(AppConstants.fontSizeMedium));
      expect(AppConstants.fontSizeMedium, lessThan(AppConstants.fontSizeLarge));
      expect(AppConstants.fontSizeLarge, lessThan(AppConstants.fontSizeXLarge));
      expect(AppConstants.fontSizeXLarge, lessThan(AppConstants.fontSizeTitle));
      expect(AppConstants.fontSizeTitle, lessThan(AppConstants.fontSizeHeader));
    });

    test('fontSizeSmall is 11.0', () {
      expect(AppConstants.fontSizeSmall, equals(11.0));
    });

    test('fontSizeNormal is 14.0', () {
      expect(AppConstants.fontSizeNormal, equals(14.0));
    });

    test('fontSizeHeader is 48.0', () {
      expect(AppConstants.fontSizeHeader, equals(48.0));
    });

    test('all font sizes are positive', () {
      expect(AppConstants.fontSizeSmall, greaterThan(0));
      expect(AppConstants.fontSizeNormal, greaterThan(0));
      expect(AppConstants.fontSizeMedium, greaterThan(0));
      expect(AppConstants.fontSizeLarge, greaterThan(0));
      expect(AppConstants.fontSizeXLarge, greaterThan(0));
      expect(AppConstants.fontSizeTitle, greaterThan(0));
      expect(AppConstants.fontSizeHeader, greaterThan(0));
    });
  });

  // ═══════════════════════════════════════════════════════════════════════════
  // Validation
  // ═══════════════════════════════════════════════════════════════════════════
  group('AppConstants.validation', () {
    test('minUsernameLength is 3', () {
      expect(AppConstants.minUsernameLength, equals(3));
    });

    test('minPasswordLength is 8', () {
      expect(AppConstants.minPasswordLength, equals(8));
    });

    test('maxUsernameLength is 30', () {
      expect(AppConstants.maxUsernameLength, equals(30));
    });

    test('maxPasswordLength is 50', () {
      expect(AppConstants.maxPasswordLength, equals(50));
    });

    test('min lengths are less than max lengths', () {
      expect(AppConstants.minUsernameLength,
          lessThan(AppConstants.maxUsernameLength));
      expect(AppConstants.minPasswordLength,
          lessThan(AppConstants.maxPasswordLength));
    });

    test('all validation lengths are positive', () {
      expect(AppConstants.minUsernameLength, greaterThan(0));
      expect(AppConstants.minPasswordLength, greaterThan(0));
      expect(AppConstants.maxUsernameLength, greaterThan(0));
      expect(AppConstants.maxPasswordLength, greaterThan(0));
    });
  });

  // ═══════════════════════════════════════════════════════════════════════════
  // API Configuration
  // ═══════════════════════════════════════════════════════════════════════════
  group('AppConstants.api', () {
    test('baseUrl is defined', () {
      expect(AppConstants.baseUrl, isNotEmpty);
    });

    test('baseUrl is a valid URL format', () {
      expect(AppConstants.baseUrl, startsWith('http'));
    });

    test('apiTimeout is 30 seconds', () {
      expect(AppConstants.apiTimeout, equals(30000));
    });

    test('apiTimeout is positive', () {
      expect(AppConstants.apiTimeout, greaterThan(0));
    });
  });

  // ═══════════════════════════════════════════════════════════════════════════
  // Storage Keys
  // ═══════════════════════════════════════════════════════════════════════════
  group('AppConstants.storageKeys', () {
    test('keyIsLoggedIn is defined', () {
      expect(AppConstants.keyIsLoggedIn, equals('isLoggedIn'));
    });

    test('keyUserEmail is defined', () {
      expect(AppConstants.keyUserEmail, equals('userEmail'));
    });

    test('keyUserToken is defined', () {
      expect(AppConstants.keyUserToken, equals('userToken'));
    });

    test('keyRememberMe is defined', () {
      expect(AppConstants.keyRememberMe, equals('rememberMe'));
    });

    test('all storage keys are non-empty', () {
      expect(AppConstants.keyIsLoggedIn, isNotEmpty);
      expect(AppConstants.keyUserEmail, isNotEmpty);
      expect(AppConstants.keyUserToken, isNotEmpty);
      expect(AppConstants.keyRememberMe, isNotEmpty);
    });

    test('all storage keys are unique', () {
      final keys = [
        AppConstants.keyIsLoggedIn,
        AppConstants.keyUserEmail,
        AppConstants.keyUserToken,
        AppConstants.keyRememberMe,
      ];
      expect(keys.toSet().length, equals(keys.length));
    });
  });

  // ═══════════════════════════════════════════════════════════════════════════
  // Error Messages
  // ═══════════════════════════════════════════════════════════════════════════
  group('AppConstants.errorMessages', () {
    test('errorGeneric is defined', () {
      expect(AppConstants.errorGeneric, isNotEmpty);
    });

    test('errorNetwork is defined', () {
      expect(AppConstants.errorNetwork, isNotEmpty);
    });

    test('errorTimeout is defined', () {
      expect(AppConstants.errorTimeout, isNotEmpty);
    });

    test('errorInvalidCredentials is defined', () {
      expect(AppConstants.errorInvalidCredentials, isNotEmpty);
    });

    test('all error messages are user-friendly', () {
      expect(AppConstants.errorGeneric, contains('try again'));
      expect(AppConstants.errorNetwork, contains('connection'));
      expect(AppConstants.errorTimeout, contains('timeout'));
      expect(AppConstants.errorInvalidCredentials, contains('Invalid'));
    });
  });

  // ═══════════════════════════════════════════════════════════════════════════
  // Success Messages
  // ═══════════════════════════════════════════════════════════════════════════
  group('AppConstants.successMessages', () {
    test('successLogin is defined', () {
      expect(AppConstants.successLogin, equals('Login successful!'));
    });

    test('successSignup is defined', () {
      expect(AppConstants.successSignup, equals('Signup successful!'));
    });

    test('successPasswordReset is defined', () {
      expect(AppConstants.successPasswordReset, isNotEmpty);
    });

    test('all success messages end with exclamation', () {
      expect(AppConstants.successLogin, endsWith('!'));
      expect(AppConstants.successSignup, endsWith('!'));
      expect(AppConstants.successPasswordReset, endsWith('!'));
    });
  });

  // ═══════════════════════════════════════════════════════════════════════════
  // Validation Messages
  // ═══════════════════════════════════════════════════════════════════════════
  group('AppConstants.validationMessages', () {
    test('all validation messages are defined', () {
      expect(AppConstants.validationEmailRequired, isNotEmpty);
      expect(AppConstants.validationEmailInvalid, isNotEmpty);
      expect(AppConstants.validationPasswordRequired, isNotEmpty);
      expect(AppConstants.validationPasswordLength, isNotEmpty);
      expect(AppConstants.validationPasswordWeak, isNotEmpty);
      expect(AppConstants.validationPasswordMismatch, isNotEmpty);
      expect(AppConstants.validationUsernameRequired, isNotEmpty);
      expect(AppConstants.validationUsernameLength, isNotEmpty);
    });

    test('password length message includes min length', () {
      expect(
        AppConstants.validationPasswordLength,
        contains(AppConstants.minPasswordLength.toString()),
      );
    });

    test('username length message includes min length', () {
      expect(
        AppConstants.validationUsernameLength,
        contains(AppConstants.minUsernameLength.toString()),
      );
    });

    test('password weak message mentions requirements', () {
      expect(AppConstants.validationPasswordWeak, contains('uppercase'));
      expect(AppConstants.validationPasswordWeak, contains('lowercase'));
      expect(AppConstants.validationPasswordWeak, contains('number'));
      expect(AppConstants.validationPasswordWeak, contains('special'));
    });
  });

  // ═══════════════════════════════════════════════════════════════════════════
  // Background Configuration
  // ═══════════════════════════════════════════════════════════════════════════
  group('AppConstants.background', () {
    test('starCount is 50', () {
      expect(AppConstants.starCount, equals(50));
    });

    test('particleCount is 6', () {
      expect(AppConstants.particleCount, equals(6));
    });

    test('starCount and particleCount are positive', () {
      expect(AppConstants.starCount, greaterThan(0));
      expect(AppConstants.particleCount, greaterThan(0));
    });
  });
}
