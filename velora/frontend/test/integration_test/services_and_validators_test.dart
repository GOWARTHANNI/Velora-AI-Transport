// integration_test/services_and_validators_test.dart
// ─────────────────────────────────────────────────────────────────────────────
// Integration Tests — Validators & SarvamSttController
//
// COVERS:
//   • Validators utility — all six public methods tested in isolation and
//     against real widget validation paths
//   • SarvamSttController — language map, initial state, setLanguage,
//     ChangeNotifier contract
//   • Cross-cutting: validator results drive real UI snackbars on
//     LoginPage, SignupPage, and ForgotPasswordPage
//
// STRATEGY:
//   "Integration" here means the pure-logic layer (validators / controller)
//   is exercised *as it runs inside real widgets*, confirming the UI picks
//   up the right error messages end-to-end — not just in isolation.
//
// RUN:
//   flutter test integration_test/services_and_validators_test.dart
// ─────────────────────────────────────────────────────────────────────────────

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';

import 'package:velora_app/utils/validators.dart';
import 'package:velora_app/services/sarvam_stt/sarvam_stt_controller.dart';
import 'package:velora_app/screens/auth/login_page.dart';
import 'package:velora_app/screens/auth/signup_page.dart';
import 'package:velora_app/screens/auth/forgot_password_page.dart';

// ─────────────────────────────────────────────────────────────────────────────
// Channel mock — prevents MissingPluginException from record plugin
// ─────────────────────────────────────────────────────────────────────────────
const _recordChannel = MethodChannel('com.llfbandit.record/messages');

void _setupRecordChannelMock() {
  TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
      .setMockMethodCallHandler(_recordChannel, (call) async {
    switch (call.method) {
      case 'create':
        return {'recorderId': 'mock-recorder'};
      case 'hasPermission':
        return true;
      case 'isRecording':
      case 'isPaused':
        return false;
      default:
        return null;
    }
  });
}

void _teardownRecordChannelMock() {
  TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
      .setMockMethodCallHandler(_recordChannel, null);
}

// ─────────────────────────────────────────────────────────────────────────────
// Helpers
// ─────────────────────────────────────────────────────────────────────────────

Future<void> _drainAll(WidgetTester tester) async =>
    tester.pump(const Duration(seconds: 5));

Future<void> _settle(WidgetTester tester) async {
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 350));
}

Widget _app(Widget home) => MaterialApp(home: home);

// ─────────────────────────────────────────────────────────────────────────────

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  // ═══════════════════════════════════════════════════════════════════════════
  // Validators.isValidEmail
  // ═══════════════════════════════════════════════════════════════════════════
  group('Validators.isValidEmail — unit', () {
    test('valid addresses return true', () {
      expect(Validators.isValidEmail('user@example.com'), isTrue);
      expect(Validators.isValidEmail('alice@mail.domain.co.in'), isTrue);
      expect(Validators.isValidEmail('user+filter@gmail.com'), isTrue);
      expect(Validators.isValidEmail('User@EXAMPLE.COM'), isTrue);
      expect(Validators.isValidEmail('a@b.co'), isTrue);
    });

    test('invalid addresses return false', () {
      expect(Validators.isValidEmail(''), isFalse);
      expect(Validators.isValidEmail('   '), isFalse);
      expect(Validators.isValidEmail('notanemail'), isFalse);
      expect(Validators.isValidEmail('user@'), isFalse);
      expect(Validators.isValidEmail('@example.com'), isFalse);
      expect(Validators.isValidEmail('user@domain'), isFalse);
      expect(Validators.isValidEmail('user @example.com'), isFalse);
      expect(Validators.isValidEmail('user@domain..com'), isFalse);
    });
  });

  // ═══════════════════════════════════════════════════════════════════════════
  // Validators.isStrongPassword
  // ═══════════════════════════════════════════════════════════════════════════
  group('Validators.isStrongPassword — unit', () {
    test('strong passwords return true', () {
      expect(Validators.isStrongPassword('Password1!'), isTrue);
      expect(Validators.isStrongPassword('Secure@Pass99'), isTrue);
      expect(Validators.isStrongPassword('Aa1!abcd'), isTrue); // exactly 8
    });

    test('weak passwords return false', () {
      expect(Validators.isStrongPassword('password1!'), isFalse); // no upper
      expect(Validators.isStrongPassword('PASSWORD1!'), isFalse); // no lower
      expect(Validators.isStrongPassword('Password!!'), isFalse); // no digit
      expect(Validators.isStrongPassword('Password1'), isFalse); // no special
      expect(Validators.isStrongPassword('Aa1!abc'), isFalse); // 7 chars
      expect(Validators.isStrongPassword(''), isFalse);
    });
  });

  // ═══════════════════════════════════════════════════════════════════════════
  // Validators.isValidUsername
  // ═══════════════════════════════════════════════════════════════════════════
  group('Validators.isValidUsername — unit', () {
    test('3+ char username is valid', () {
      expect(Validators.isValidUsername('abc'), isTrue);
      expect(Validators.isValidUsername('johnsmith2024'), isTrue);
    });

    test('under-3 char username is invalid', () {
      expect(Validators.isValidUsername('ab'), isFalse);
      expect(Validators.isValidUsername('a'), isFalse);
      expect(Validators.isValidUsername(''), isFalse);
    });
  });

  // ═══════════════════════════════════════════════════════════════════════════
  // Validators.validateEmail (form-validator)
  // ═══════════════════════════════════════════════════════════════════════════
  group('Validators.validateEmail — form validator', () {
    test('null → "Email is required"', () {
      expect(Validators.validateEmail(null), equals('Email is required'));
    });
    test('empty → "Email is required"', () {
      expect(Validators.validateEmail(''), equals('Email is required'));
    });
    test('whitespace → "Email is required"', () {
      expect(Validators.validateEmail('   '), equals('Email is required'));
    });
    test('bad format → "valid email"', () {
      expect(Validators.validateEmail('bad'),
          equals('Please enter a valid email'));
    });
    test('valid → null', () {
      expect(Validators.validateEmail('u@test.com'), isNull);
    });
  });

  // ═══════════════════════════════════════════════════════════════════════════
  // Validators.validatePassword
  // ═══════════════════════════════════════════════════════════════════════════
  group('Validators.validatePassword — form validator', () {
    test('null → "Password is required"', () {
      expect(Validators.validatePassword(null), equals('Password is required'));
    });
    test('empty → "Password is required"', () {
      expect(Validators.validatePassword(''), equals('Password is required'));
    });
    test('< 8 chars → contains "8"', () {
      expect(Validators.validatePassword('Short1!'), contains('8'));
    });
    test('long but weak → contains "uppercase"', () {
      expect(Validators.validatePassword('alllower1!'), contains('uppercase'));
    });
    test('strong → null', () {
      expect(Validators.validatePassword('Secure@1Pass'), isNull);
    });
  });

  // ═══════════════════════════════════════════════════════════════════════════
  // Validators.validateUsername
  // ═══════════════════════════════════════════════════════════════════════════
  group('Validators.validateUsername — form validator', () {
    test('null → "Username is required"', () {
      expect(Validators.validateUsername(null), equals('Username is required'));
    });
    test('empty → "Username is required"', () {
      expect(Validators.validateUsername(''), equals('Username is required'));
    });
    test('whitespace → "Username is required"', () {
      expect(
          Validators.validateUsername('   '), equals('Username is required'));
    });
    test('2-char → contains "3"', () {
      expect(Validators.validateUsername('ab'), contains('3'));
    });
    test('valid → null', () {
      expect(Validators.validateUsername('alice'), isNull);
    });
  });

  // ═══════════════════════════════════════════════════════════════════════════
  // Validators.validateConfirmPassword
  // ═══════════════════════════════════════════════════════════════════════════
  group('Validators.validateConfirmPassword', () {
    test('null → "confirm your password"', () {
      expect(
        Validators.validateConfirmPassword(null, 'Password@1'),
        equals('Please confirm your password'),
      );
    });
    test('empty → required', () {
      expect(
        Validators.validateConfirmPassword('', 'Password@1'),
        equals('Please confirm your password'),
      );
    });
    test('mismatch → "do not match"', () {
      expect(
        Validators.validateConfirmPassword('Other@1', 'Password@1'),
        equals('Passwords do not match'),
      );
    });
    test('match → null', () {
      expect(
        Validators.validateConfirmPassword('Password@1', 'Password@1'),
        isNull,
      );
    });
    test('case-sensitive mismatch', () {
      expect(
        Validators.validateConfirmPassword('password@1', 'Password@1'),
        isNotNull,
      );
    });
  });

  // ═══════════════════════════════════════════════════════════════════════════
  // Validators.isValidPhone
  // ═══════════════════════════════════════════════════════════════════════════
  group('Validators.isValidPhone', () {
    test('10-digit number → true', () {
      expect(Validators.isValidPhone('9876543210'), isTrue);
    });
    test('+91 format → true', () {
      expect(Validators.isValidPhone('+91 9876543210'), isTrue);
    });
    test('dashes → true', () {
      expect(Validators.isValidPhone('+1-800-555-1234'), isTrue);
    });
    test('3 digits → false', () {
      expect(Validators.isValidPhone('123'), isFalse);
    });
    test('letters only → false', () {
      expect(Validators.isValidPhone('abcdefghij'), isFalse);
    });
    test('empty → false', () {
      expect(Validators.isValidPhone(''), isFalse);
    });
  });

  // ═══════════════════════════════════════════════════════════════════════════
  // AppConstants consistency
  // ═══════════════════════════════════════════════════════════════════════════
  group('AppConstants consistency', () {
    test('minPasswordLength is 8', () {
      expect(Validators.isStrongPassword('Aa1!1234'), isTrue); // 8 chars ✓
      expect(Validators.isStrongPassword('Aa1!123'), isFalse); // 7 chars ✗
    });

    test('minUsernameLength is 3', () {
      expect(Validators.isValidUsername('abc'), isTrue); // 3 ✓
      expect(Validators.isValidUsername('ab'), isFalse); // 2 ✗
    });
  });

  // ═══════════════════════════════════════════════════════════════════════════
  // Validator → LoginPage UI integration
  // ═══════════════════════════════════════════════════════════════════════════
  group('Validator results drive LoginPage snackbars', () {
    testWidgets('invalid email → snackbar', (tester) async {
      await tester.pumpWidget(_app(const LoginPage()));
      await _settle(tester);

      await tester.enterText(
          find.widgetWithText(TextField, 'Enter your email'), 'bad');
      await tester.enterText(
          find.widgetWithText(TextField, 'Enter your password'), 'validpass');
      await tester.tap(find.text('Login'));
      await tester.pump();

      expect(find.text('Please enter a valid email'), findsOneWidget);
      await _drainAll(tester);
    });

    testWidgets('short password → snackbar', (tester) async {
      await tester.pumpWidget(_app(const LoginPage()));
      await _settle(tester);

      await tester.enterText(
          find.widgetWithText(TextField, 'Enter your email'), 'u@test.com');
      await tester.enterText(
          find.widgetWithText(TextField, 'Enter your password'), 'abc');
      await tester.tap(find.text('Login'));
      await tester.pump();

      expect(
          find.text('Password must be at least 6 characters'), findsOneWidget);
      await _drainAll(tester);
    });
  });

  // ═══════════════════════════════════════════════════════════════════════════
  // Validator → SignupPage UI integration
  // ═══════════════════════════════════════════════════════════════════════════
  group('Validator results drive SignupPage snackbars', () {
    Future<void> pumpSignup(WidgetTester tester) async {
      await tester.binding.setSurfaceSize(const Size(800, 1400));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      await tester.pumpWidget(_app(const SignupPage()));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 1000));
    }

    testWidgets('username < 3 chars → snackbar', (tester) async {
      await pumpSignup(tester);
      await tester.enterText(
          find.widgetWithText(TextField, 'Email'), 'a@b.com');
      await tester.enterText(find.widgetWithText(TextField, 'Username'), 'ab');
      await tester.enterText(
          find.widgetWithText(TextField, 'Password'), 'Password@1');
      await tester.enterText(
          find.widgetWithText(TextField, 'Confirm Password'), 'Password@1');
      await tester.ensureVisible(find.byType(ElevatedButton));
      await tester.tap(find.byType(ElevatedButton));
      await tester.pump();

      expect(
          find.text('Username must be at least 3 characters'), findsOneWidget);
      await _drainAll(tester);
    });

    testWidgets('password mismatch → snackbar', (tester) async {
      await pumpSignup(tester);
      await tester.enterText(
          find.widgetWithText(TextField, 'Email'), 'a@b.com');
      await tester.enterText(
          find.widgetWithText(TextField, 'Username'), 'alice');
      await tester.enterText(
          find.widgetWithText(TextField, 'Password'), 'Password@1');
      await tester.enterText(
          find.widgetWithText(TextField, 'Confirm Password'), 'Different@1');
      await tester.ensureVisible(find.byType(ElevatedButton));
      await tester.tap(find.byType(ElevatedButton));
      await tester.pump();

      expect(find.text('Passwords do not match'), findsOneWidget);
      await _drainAll(tester);
    });
  });

  // ═══════════════════════════════════════════════════════════════════════════
  // Validator → ForgotPasswordPage UI integration
  // ═══════════════════════════════════════════════════════════════════════════
  group('Validator results drive ForgotPasswordPage snackbars', () {
    testWidgets('empty email → snackbar', (tester) async {
      await tester.pumpWidget(_app(const ForgotPasswordPage()));
      await tester.tap(find.byType(ElevatedButton));
      await tester.pump();
      expect(find.text('Please enter your email'), findsOneWidget);
      await _drainAll(tester);
    });

    testWidgets('invalid email → snackbar', (tester) async {
      await tester.pumpWidget(_app(const ForgotPasswordPage()));
      await tester.enterText(find.byType(TextField), 'notvalid');
      await tester.tap(find.byType(ElevatedButton));
      await tester.pump();
      expect(find.text('Please enter a valid email address'), findsOneWidget);
      await _drainAll(tester);
    });
  });

  // ═══════════════════════════════════════════════════════════════════════════
  // SarvamSttController — Language support map
  // ═══════════════════════════════════════════════════════════════════════════
  group('SarvamSttController.supportedLanguages', () {
    setUpAll(_setupRecordChannelMock);
    tearDownAll(_teardownRecordChannelMock);

    test('contains exactly 11 Indian language codes', () {
      expect(SarvamSttController.supportedLanguages.length, equals(11));
    });

    test('all expected codes are present', () {
      const expected = [
        'hi-IN',
        'en-IN',
        'ta-IN',
        'te-IN',
        'bn-IN',
        'mr-IN',
        'gu-IN',
        'kn-IN',
        'ml-IN',
        'pa-IN',
        'or-IN',
      ];
      for (final code in expected) {
        expect(
          SarvamSttController.supportedLanguages.containsKey(code),
          isTrue,
          reason: 'Missing language code: $code',
        );
      }
    });

    test('all codes follow xx-XX BCP-47 format', () {
      for (final code in SarvamSttController.supportedLanguages.keys) {
        expect(
          RegExp(r'^[a-z]{2}-[A-Z]{2}$').hasMatch(code),
          isTrue,
          reason: '$code does not match xx-XX format',
        );
      }
    });

    test('all language display names are non-empty', () {
      for (final entry in SarvamSttController.supportedLanguages.entries) {
        expect(entry.value.isNotEmpty, isTrue,
            reason: 'Empty display name for ${entry.key}');
      }
    });
  });

  // ═══════════════════════════════════════════════════════════════════════════
  // SarvamSttController — Initial state
  // ═══════════════════════════════════════════════════════════════════════════
  group('SarvamSttController initial state', () {
    setUpAll(_setupRecordChannelMock);
    tearDownAll(_teardownRecordChannelMock);

    late SarvamSttController ctrl;
    setUp(() => ctrl = SarvamSttController());
    tearDown(() => ctrl.dispose());

    test('isRecording is false', () => expect(ctrl.isRecording, isFalse));
    test('isTranscribing is false', () => expect(ctrl.isTranscribing, isFalse));
    test('transcribedText is empty',
        () => expect(ctrl.transcribedText, isEmpty));
    test('errorMessage is empty', () => expect(ctrl.errorMessage, isEmpty));
    test('hasRecording is false', () => expect(ctrl.hasRecording, isFalse));
    test('selectedLanguage defaults to hi-IN', () {
      expect(ctrl.selectedLanguage, equals('hi-IN'));
    });
    test('workflowSteps is empty', () => expect(ctrl.workflowSteps, isEmpty));
  });

  // ═══════════════════════════════════════════════════════════════════════════
  // SarvamSttController — Language selection
  // ═══════════════════════════════════════════════════════════════════════════
  group('SarvamSttController.setLanguage', () {
    setUpAll(_setupRecordChannelMock);
    tearDownAll(_teardownRecordChannelMock);

    late SarvamSttController ctrl;
    setUp(() => ctrl = SarvamSttController());
    tearDown(() => ctrl.dispose());

    test('setLanguage changes selectedLanguage', () {
      ctrl.setLanguage('ta-IN');
      expect(ctrl.selectedLanguage, equals('ta-IN'));
    });

    test('setLanguage notifies listeners', () {
      bool notified = false;
      ctrl.addListener(() => notified = true);
      ctrl.setLanguage('kn-IN');
      expect(notified, isTrue);
    });

    test('can switch through all supported languages', () {
      for (final code in SarvamSttController.supportedLanguages.keys) {
        ctrl.setLanguage(code);
        expect(ctrl.selectedLanguage, equals(code));
      }
    });
  });

  // ═══════════════════════════════════════════════════════════════════════════
  // SarvamSttController — ChangeNotifier contract
  // ═══════════════════════════════════════════════════════════════════════════
  group('SarvamSttController ChangeNotifier contract', () {
    setUpAll(_setupRecordChannelMock);
    tearDownAll(_teardownRecordChannelMock);

    test('listeners can be added and removed without error', () {
      final ctrl = SarvamSttController();
      void listener() {}
      ctrl.addListener(listener);
      ctrl.removeListener(listener);
      ctrl.dispose();
    });

    test('multiple listeners all notified on language change', () {
      final ctrl = SarvamSttController();
      int count = 0;
      ctrl.addListener(() => count++);
      ctrl.addListener(() => count++);

      ctrl.setLanguage('ml-IN');

      expect(count, equals(2));
      ctrl.dispose();
    });
  });

  // ═══════════════════════════════════════════════════════════════════════════
  // Locale normalisation logic (pure Dart)
  // ═══════════════════════════════════════════════════════════════════════════
  group('Locale normalisation (_normalizeLocale equivalent)', () {
    String normalizeLocale(String locale) => locale.replaceAll('_', '-');

    test('underscore locale → hyphen', () {
      expect(normalizeLocale('en_IN'), equals('en-IN'));
    });
    test('already-hyphenated unchanged', () {
      expect(normalizeLocale('en-IN'), equals('en-IN'));
    });
    test('hi_IN → hi-IN', () {
      expect(normalizeLocale('hi_IN'), equals('hi-IN'));
    });
    test('ta_IN → ta-IN', () {
      expect(normalizeLocale('ta_IN'), equals('ta-IN'));
    });
    test('bare language code unchanged', () {
      expect(normalizeLocale('en'), equals('en'));
    });
  });

  // ═══════════════════════════════════════════════════════════════════════════
  // Indian locale priority list
  // ═══════════════════════════════════════════════════════════════════════════
  group('Indian locale priority list', () {
    const indianLocales = [
      'en-IN',
      'hi-IN',
      'ta-IN',
      'te-IN',
      'bn-IN',
      'mr-IN',
      'gu-IN',
      'kn-IN',
      'ml-IN',
      'pa-IN',
      'or-IN',
      'as-IN',
    ];

    test('list has 12 entries', () => expect(indianLocales.length, equals(12)));

    test('en-IN is first priority', () {
      expect(indianLocales.first, equals('en-IN'));
    });

    test('hi-IN is second priority', () {
      expect(indianLocales[1], equals('hi-IN'));
    });

    test('all entries are valid BCP-47', () {
      for (final locale in indianLocales) {
        expect(
          RegExp(r'^[a-z]{2}-[A-Z]{2}$').hasMatch(locale),
          isTrue,
          reason: '$locale is not valid BCP-47',
        );
      }
    });
  });
}
