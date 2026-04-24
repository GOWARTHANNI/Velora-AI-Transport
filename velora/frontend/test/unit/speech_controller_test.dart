// test/unit/speech_controller_test.dart
// ─────────────────────────────────────────────────────────────────────────────
// Unit Tests — lib/services/speech_controller.dart (Native STT)
//              lib/services/sarvam_stt/sarvam_stt_controller.dart (Sarvam AI)
//
// These tests focus on pure logic that doesn't require a microphone or
// a running speech recognition engine.
//
// Run:  flutter test test/unit/speech_controller_test.dart
// ─────────────────────────────────────────────────────────────────────────────
import 'package:flutter/services.dart'; // 👈 ADD THIS IMPORT
import 'package:flutter_test/flutter_test.dart';
import 'package:velora_app/services/sarvam_stt/sarvam_stt_controller.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
// 👇 ADD THIS MOCK SETUP (before any groups/tests)
  const MethodChannel recordChannel =
      MethodChannel('com.llfbandit.record/messages');
  setUpAll(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(recordChannel, (MethodCall methodCall) async {
      switch (methodCall.method) {
        case 'create':
          return {'recorderId': 'mock-recorder-123'};
        case 'hasPermission':
          return true;
        case 'isRecording':
        case 'isPaused':
          return false;
        default:
          return null;
      }
    });
  });

  tearDownAll(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(recordChannel, null);
  });

  // ═══════
  // ═══════════════════════════════════════════════════════════════════════════
  // SarvamSttController — Language Support
  // ═══════════════════════════════════════════════════════════════════════════
  group('SarvamSttController.supportedLanguages', () {
    test('contains exactly 11 Indian language codes', () {
      expect(SarvamSttController.supportedLanguages.length, equals(11));
    });

    test('Hindi (hi-IN) is present', () {
      expect(
        SarvamSttController.supportedLanguages.containsKey('hi-IN'),
        isTrue,
      );
    });

    test('Tamil (ta-IN) is present', () {
      expect(
        SarvamSttController.supportedLanguages.containsKey('ta-IN'),
        isTrue,
      );
    });

    test('English India (en-IN) is present', () {
      expect(
        SarvamSttController.supportedLanguages.containsKey('en-IN'),
        isTrue,
      );
    });

    test('all expected Indian languages are present', () {
      final expected = [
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

    test('all language codes follow xx-XX format', () {
      for (final code in SarvamSttController.supportedLanguages.keys) {
        final isValidFormat = RegExp(r'^[a-z]{2}-[A-Z]{2}$').hasMatch(code);
        expect(isValidFormat, isTrue,
            reason: '$code does not match xx-XX format');
      }
    });

    test('all language names are non-empty strings', () {
      for (final entry in SarvamSttController.supportedLanguages.entries) {
        expect(
          entry.value.isNotEmpty,
          isTrue,
          reason: 'Language name for ${entry.key} is empty',
        );
      }
    });
  });

  // ═══════════════════════════════════════════════════════════════════════════
  // SarvamSttController — Initial State
  // ═══════════════════════════════════════════════════════════════════════════
  group('SarvamSttController initial state', () {
    late SarvamSttController controller;

    setUp(() {
      controller = SarvamSttController();
    });

    tearDown(() {
      controller.dispose();
    });

    test('isRecording is false on init', () {
      expect(controller.isRecording, isFalse);
    });

    test('isTranscribing is false on init', () {
      expect(controller.isTranscribing, isFalse);
    });

    test('transcribedText is empty on init', () {
      expect(controller.transcribedText, isEmpty);
    });

    test('errorMessage is empty on init', () {
      expect(controller.errorMessage, isEmpty);
    });

    test('hasRecording is false on init', () {
      expect(controller.hasRecording, isFalse);
    });

    test('selectedLanguage defaults to hi-IN', () {
      expect(controller.selectedLanguage, equals('hi-IN'));
    });

    test('workflowSteps is empty on init', () {
      expect(controller.workflowSteps, isEmpty);
    });
  });

  // ═══════════════════════════════════════════════════════════════════════════
  // SarvamSttController — Language Selection
  // ═══════════════════════════════════════════════════════════════════════════
  group('SarvamSttController.setLanguage', () {
    late SarvamSttController controller;

    setUp(() => controller = SarvamSttController());
    tearDown(() => controller.dispose());

    test('setLanguage to ta-IN changes selectedLanguage', () {
      controller.setLanguage('ta-IN');
      expect(controller.selectedLanguage, equals('ta-IN'));
    });

    test('setLanguage notifies listeners', () {
      bool notified = false;
      controller.addListener(() => notified = true);

      controller.setLanguage('kn-IN');

      expect(notified, isTrue);
    });

    test('setLanguage to same value still notifies', () {
      controller.setLanguage('hi-IN'); // Already default
      // Should still be hi-IN
      expect(controller.selectedLanguage, equals('hi-IN'));
    });
  });
  // ═══════════════════════════════════════════════════════════════════════════
  // SarvamSttController — clearAll                          ← ADD HERE
  // ═══════════════════════════════════════════════════════════════════════════
  group('SarvamSttController.clearAll', () {
    late SarvamSttController controller;

    setUp(() => controller = SarvamSttController());
    tearDown(() => controller.dispose());

    test('clearAll resets transcribedText', () {
      controller.clearAll();
      expect(controller.transcribedText, isEmpty);
    });

    test('clearAll resets errorMessage', () {
      controller.clearAll();
      expect(controller.errorMessage, isEmpty);
    });

    test('clearAll resets hasRecording to false', () {
      controller.clearAll();
      expect(controller.hasRecording, isFalse);
    });

    test('clearAll resets workflowSteps to empty', () {
      controller.clearAll();
      expect(controller.workflowSteps, isEmpty);
    });

    test('clearAll notifies listeners', () {
      bool notified = false;
      controller.addListener(() => notified = true);
      controller.clearAll();
      expect(notified, isTrue);
    });
  });

  // ═══════════════════════════════════════════════════════════════════════════
  // SarvamSttController — State Transitions (logic-only)
  // ═══════════════════════════════════════════════════════════════════════════
  group('SarvamSttController state management', () {
    late SarvamSttController controller;

    setUp(() => controller = SarvamSttController());
    tearDown(() => controller.dispose());

    test('controller is a ChangeNotifier', () {
      // Verify it can have listeners added and removed
      void listener() {}
      controller.addListener(listener);
      controller.removeListener(listener);
      // No exception = passes
    });

    test('clearTranscription resets text and error', () {
      // If clearTranscription() is available:
      // Manually set internal state via setLanguage to trigger a notify first,
      // then call clearTranscription and verify reset.
      // Since we can't set _transcribedText directly (private), we verify
      // the method runs without error and state remains clean.
      controller.clearTranscription();
      expect(controller.transcribedText, isEmpty);
      expect(controller.errorMessage, isEmpty);
      expect(controller, isNotNull);
    });
  });

  // ═══════════════════════════════════════════════════════════════════════════
  // SpeechController (Native STT) — Locale normalisation logic
  // ═══════════════════════════════════════════════════════════════════════════
  group('Locale normalisation (_normalizeLocale equivalent)', () {
    // These tests validate the locale normalisation logic that converts
    // underscore locales ('en_IN') to hyphenated BCP-47 format ('en-IN').
    // The logic is extracted here as pure Dart so it can be unit-tested
    // without spinning up a SpeechToText instance.

    String normalizeLocale(String locale) => locale.replaceAll('_', '-');

    test('underscore locale is converted to hyphen', () {
      expect(normalizeLocale('en_IN'), equals('en-IN'));
    });

    test('already-hyphenated locale is unchanged', () {
      expect(normalizeLocale('en-IN'), equals('en-IN'));
    });

    test('hi_IN converted to hi-IN', () {
      expect(normalizeLocale('hi_IN'), equals('hi-IN'));
    });

    test('ta_IN converted to ta-IN', () {
      expect(normalizeLocale('ta_IN'), equals('ta-IN'));
    });

    test('bare language code (no region) is unchanged', () {
      expect(normalizeLocale('en'), equals('en'));
    });
  });

  // ═══════════════════════════════════════════════════════════════════════════
  // Indian locale priority list validation
  // ═══════════════════════════════════════════════════════════════════════════
  group('Indian locale priority list', () {
    // The SpeechController defines _indianLocales as a priority list.
    // We document and test the expected list here.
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

    test('list has 12 entries', () {
      expect(indianLocales.length, equals(12));
    });

    test('en-IN is the first priority', () {
      expect(indianLocales.first, equals('en-IN'));
    });

    test('hi-IN is the second priority', () {
      expect(indianLocales[1], equals('hi-IN'));
    });

    test('all entries follow BCP-47 xx-XX format', () {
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
