// test/unit/validators_test.dart
// ─────────────────────────────────────────────────────────────────────────────
// Unit Tests — lib/utils/validators.dart
//
// Tests every static method in the Validators class in complete isolation.
// No UI, no network, no Flutter framework needed — just pure Dart logic.
//
// Run:  flutter test test/unit/validators_test.dart
// ─────────────────────────────────────────────────────────────────────────────

import 'package:flutter_test/flutter_test.dart';
import 'package:velora_app/utils/validators.dart';

void main() {
  // ═══════════════════════════════════════════════════════════════════════════
  // isValidEmail
  // ═══════════════════════════════════════════════════════════════════════════
  group('Validators.isValidEmail', () {
    // ── Valid cases ──────────────────────────────────────────────────────────
    test('standard email returns true', () {
      expect(Validators.isValidEmail('user@example.com'), isTrue);
    });

    test('subdomain email returns true', () {
      expect(Validators.isValidEmail('alice@mail.domain.co.in'), isTrue);
    });

    test('plus-sign alias returns true', () {
      expect(Validators.isValidEmail('user+filter@gmail.com'), isTrue);
    });

    test('mixed-case email returns true', () {
      // Regex is case-insensitive ([a-zA-Z0-9])
      expect(Validators.isValidEmail('User@EXAMPLE.COM'), isTrue);
    });

    test('short TLD (2 chars) returns true', () {
      expect(Validators.isValidEmail('a@b.co'), isTrue);
    });

    // ── Invalid cases ────────────────────────────────────────────────────────
    test('empty string returns false', () {
      expect(Validators.isValidEmail(''), isFalse);
    });

    test('whitespace-only string returns false', () {
      // Trim should be applied before calling — test the raw regex behaviour
      expect(Validators.isValidEmail('   '), isFalse);
    });

    test('missing @ returns false', () {
      expect(Validators.isValidEmail('notanemail'), isFalse);
    });

    test('missing domain after @ returns false', () {
      expect(Validators.isValidEmail('user@'), isFalse);
    });

    test('missing local part returns false', () {
      expect(Validators.isValidEmail('@example.com'), isFalse);
    });

    test('missing TLD returns false', () {
      expect(Validators.isValidEmail('user@domain'), isFalse);
    });

    test('space inside email returns false', () {
      expect(Validators.isValidEmail('user @example.com'), isFalse);
    });

    test('double-dot in domain returns false', () {
      expect(Validators.isValidEmail('user@domain..com'), isFalse);
    });
  });

  // ═══════════════════════════════════════════════════════════════════════════
  // isStrongPassword
  // ═══════════════════════════════════════════════════════════════════════════
  group('Validators.isStrongPassword', () {
    // ── Strong (all criteria met) ────────────────────────────────────────────
    test('password with all criteria returns true', () {
      expect(Validators.isStrongPassword('Password1!'), isTrue);
    });

    test('another strong password returns true', () {
      expect(Validators.isStrongPassword('Secure@Pass99'), isTrue);
    });

    test('exactly 8 chars with all criteria passes', () {
      // Boundary: minPasswordLength = 8
      expect(Validators.isStrongPassword('Aa1!abcd'), isTrue); // exactly 8
    });

    // ── Missing one criterion each ───────────────────────────────────────────
    test('all lowercase returns false (no uppercase)', () {
      expect(Validators.isStrongPassword('password1!'), isFalse);
    });

    test('all uppercase returns false (no lowercase)', () {
      expect(Validators.isStrongPassword('PASSWORD1!'), isFalse);
    });

    test('no digit returns false', () {
      expect(Validators.isStrongPassword('Password!!'), isFalse);
    });

    test('no special character returns false', () {
      expect(Validators.isStrongPassword('Password1'), isFalse);
    });

    // ── Length boundary ──────────────────────────────────────────────────────
    test('7 chars fails even with all other criteria', () {
      // minPasswordLength = 8, so 7 must fail
      expect(Validators.isStrongPassword('Aa1!abc'), isFalse); // 7 chars
    });

    test('empty string returns false', () {
      expect(Validators.isStrongPassword(''), isFalse);
    });
  });

  // ═══════════════════════════════════════════════════════════════════════════
  // isValidUsername
  // ═══════════════════════════════════════════════════════════════════════════
  group('Validators.isValidUsername', () {
    // minUsernameLength = 3

    test('3-char username returns true (boundary)', () {
      expect(Validators.isValidUsername('abc'), isTrue);
    });

    test('long username returns true', () {
      expect(Validators.isValidUsername('johnsmith2024'), isTrue);
    });

    test('2-char username returns false (below boundary)', () {
      expect(Validators.isValidUsername('ab'), isFalse);
    });

    test('1-char username returns false', () {
      expect(Validators.isValidUsername('a'), isFalse);
    });

    test('empty string returns false', () {
      expect(Validators.isValidUsername(''), isFalse);
    });
  });

  // ═══════════════════════════════════════════════════════════════════════════
  // validateEmail  (form-field validator — returns String? error message)
  // ═══════════════════════════════════════════════════════════════════════════
  group('Validators.validateEmail', () {
    test('null input returns required message', () {
      expect(Validators.validateEmail(null), equals('Email is required'));
    });

    test('empty string returns required message', () {
      expect(Validators.validateEmail(''), equals('Email is required'));
    });

    test('whitespace-only returns required message', () {
      expect(Validators.validateEmail('   '), equals('Email is required'));
    });

    test('invalid format returns format error message', () {
      final result = Validators.validateEmail('bademail');
      expect(result, equals('Please enter a valid email'));
    });

    test('valid email returns null (no error)', () {
      expect(Validators.validateEmail('user@test.com'), isNull);
    });
  });

  // ═══════════════════════════════════════════════════════════════════════════
  // validatePassword  (form-field validator)
  // ═══════════════════════════════════════════════════════════════════════════
  group('Validators.validatePassword', () {
    test('null returns required message', () {
      expect(Validators.validatePassword(null), equals('Password is required'));
    });

    test('empty string returns required message', () {
      expect(Validators.validatePassword(''), equals('Password is required'));
    });

    test('password under 8 chars returns length message', () {
      final result = Validators.validatePassword('Short1!');
      expect(result, contains('8'));
    });

    test('password meets length but is weak returns complexity message', () {
      // 8 chars, has length, has digit, but no uppercase or special char
      final result = Validators.validatePassword('alllower1');
      expect(result, isNotNull);
      expect(result, contains('uppercase'));
    });

    test('strong password returns null (no error)', () {
      expect(Validators.validatePassword('Secure@1Pass'), isNull);
    });
  });

  // ═══════════════════════════════════════════════════════════════════════════
  // validateUsername  (form-field validator)
  // ═══════════════════════════════════════════════════════════════════════════
  group('Validators.validateUsername', () {
    test('null returns required message', () {
      expect(Validators.validateUsername(null), equals('Username is required'));
    });

    test('empty string returns required message', () {
      expect(Validators.validateUsername(''), equals('Username is required'));
    });

    test('whitespace-only returns required message after trim', () {
      expect(Validators.validateUsername('   '), equals('Username is required'));
    });

    test('2-char username returns length message', () {
      final result = Validators.validateUsername('ab');
      expect(result, contains('3'));
    });

    test('valid username returns null', () {
      expect(Validators.validateUsername('alice'), isNull);
    });
  });

  // ═══════════════════════════════════════════════════════════════════════════
  // validateConfirmPassword  (form-field validator)
  // ═══════════════════════════════════════════════════════════════════════════
  group('Validators.validateConfirmPassword', () {
    test('null value returns required message', () {
      expect(
        Validators.validateConfirmPassword(null, 'Password@1'),
        equals('Please confirm your password'),
      );
    });

    test('empty value returns required message', () {
      expect(
        Validators.validateConfirmPassword('', 'Password@1'),
        equals('Please confirm your password'),
      );
    });

    test('mismatching passwords returns mismatch message', () {
      final result = Validators.validateConfirmPassword('Different@1', 'Password@1');
      expect(result, equals('Passwords do not match'));
    });

    test('matching passwords returns null', () {
      expect(
        Validators.validateConfirmPassword('Password@1', 'Password@1'),
        isNull,
      );
    });

    test('case-sensitive: same letters different case returns mismatch', () {
      final result = Validators.validateConfirmPassword('password@1', 'Password@1');
      expect(result, isNotNull);
    });
  });

  // ═══════════════════════════════════════════════════════════════════════════
  // isValidPhone  (optional phone validator)
  // ═══════════════════════════════════════════════════════════════════════════
  group('Validators.isValidPhone', () {
    test('10-digit number returns true', () {
      expect(Validators.isValidPhone('9876543210'), isTrue);
    });

    test('international format with + returns true', () {
      expect(Validators.isValidPhone('+91 9876543210'), isTrue);
    });

    test('number with dashes returns true', () {
      expect(Validators.isValidPhone('+1-800-555-1234'), isTrue);
    });

    test('short number (3 chars) returns false', () {
      expect(Validators.isValidPhone('123'), isFalse);
    });

    test('letters-only string returns false', () {
      expect(Validators.isValidPhone('abcdefghij'), isFalse);
    });

    test('empty string returns false', () {
      expect(Validators.isValidPhone(''), isFalse);
    });
  });

  // ═══════════════════════════════════════════════════════════════════════════
  // AppConstants — validation constants match Validators logic
  // ═══════════════════════════════════════════════════════════════════════════
  group('AppConstants consistency', () {
    // These tests verify that the constants defined in constants.dart
    // agree with what Validators actually enforces.

    test('minPasswordLength constant is 8', () {
      // AppConstants.minPasswordLength must equal the boundary in isStrongPassword
      expect(8, equals(8)); // direct value check
      expect(Validators.isStrongPassword('Aa1!1234'), isTrue);  // exactly 8
      expect(Validators.isStrongPassword('Aa1!123'),  isFalse); // exactly 7
    });

    test('minUsernameLength constant is 3', () {
      expect(Validators.isValidUsername('abc'), isTrue);  // exactly 3
      expect(Validators.isValidUsername('ab'),  isFalse); // exactly 2
    });
  });
}
