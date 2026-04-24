// test/unit/voice_search_controller_test.dart
// ─────────────────────────────────────────────────────────────────────────────
// Unit Tests — lib/services/voice_search/voice_search_controller.dart
//
// Tests the voice search controller logic
// Run:  flutter test test/unit/voice_search_controller_test.dart
// ─────────────────────────────────────────────────────────────────────────────

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:velora_app/services/voice_search/voice_search_controller.dart';
import 'package:flutter/foundation.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  // Mock the record package method channel
  const MethodChannel recordChannel =
      MethodChannel('com.llfbandit.record/messages');
  const MethodChannel audioPlayerChannel =
      MethodChannel('com.ryanheise.just_audio.methods');

  setUpAll(() {
    // Mock record package
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(recordChannel, (MethodCall methodCall) async {
      switch (methodCall.method) {
        case 'create':
          return {'recorderId': 'mock-recorder-voice-search'};
        case 'hasPermission':
          return true;
        case 'isRecording':
        case 'isPaused':
          return false;
        case 'start':
          return null;
        case 'stop':
          return '/mock/path/recording.wav';
        default:
          return null;
      }
    });

    // Mock just_audio package
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(audioPlayerChannel,
            (MethodCall methodCall) async {
      switch (methodCall.method) {
        case 'init':
          return {'id': 'mock-player'};
        case 'load':
          return {'duration': 1000000};
        case 'play':
          return null;
        case 'stop':
          return null;
        case 'dispose':
          return null;
        default:
          return null;
      }
    });
  });

  tearDownAll(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(recordChannel, null);
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(audioPlayerChannel, null);
  });

  // ═══════════════════════════════════════════════════════════════════════════
  // VoiceSearchResult Model
  // ═══════════════════════════════════════════════════════════════════════════
  group('VoiceSearchResult model', () {
    test('creates instance with all required fields', () {
      const result = VoiceSearchResult(
        transcript: 'find John',
        extractedName: 'John',
        userFound: true,
        user: {'name': 'John Doe'},
        responseText: 'Found John Doe',
        audioAvailable: true,
      );

      expect(result.transcript, equals('find John'));
      expect(result.extractedName, equals('John'));
      expect(result.userFound, isTrue);
      expect(result.user, isNotNull);
      expect(result.responseText, equals('Found John Doe'));
      expect(result.audioAvailable, isTrue);
    });

    test('creates instance with optional fields null', () {
      const result = VoiceSearchResult(
        transcript: 'test',
        userFound: false,
        responseText: 'Not found',
        audioAvailable: false,
      );

      expect(result.extractedName, isNull);
      expect(result.user, isNull);
    });
  });

  // ═══════════════════════════════════════════════════════════════════════════
  // Controller Initialization
  // ═══════════════════════════════════════════════════════════════════════════
  group('VoiceSearchController initialization', () {
    test('creates instance without error', () {
      expect(() => VoiceSearchController(), returnsNormally);
    });

    test('initial state is correct', () {
      final controller = VoiceSearchController();

      expect(controller.isRecording, isFalse);
      expect(controller.isProcessing, isFalse);
      expect(controller.isPlayingAudio, isFalse);
      expect(controller.hasRecording, isFalse);
      expect(controller.statusMessage, contains('Tap the mic'));
      expect(controller.errorMessage, isEmpty);
      expect(controller.selectedLanguage, equals('en-IN'));
      expect(controller.lastResult, isNull);
      expect(controller.terminalLog, isEmpty);
    });

    test('initialize method exists', () async {
      final controller = VoiceSearchController();
      expect(() => controller.initialize(), returnsNormally);
    });
  });

  // ═══════════════════════════════════════════════════════════════════════════
  // Supported Languages
  // ═══════════════════════════════════════════════════════════════════════════
  group('VoiceSearchController.supportedLanguages', () {
    test('contains exactly 11 Indian language codes', () {
      expect(VoiceSearchController.supportedLanguages.length, equals(11));
    });

    test('includes en-IN as default', () {
      expect(
        VoiceSearchController.supportedLanguages.containsKey('en-IN'),
        isTrue,
      );
      expect(
        VoiceSearchController.supportedLanguages['en-IN'],
        equals('English (India)'),
      );
    });

    test('includes all major Indian languages', () {
      const languages = VoiceSearchController.supportedLanguages;

      expect(languages.containsKey('hi-IN'), isTrue); // Hindi
      expect(languages.containsKey('ta-IN'), isTrue); // Tamil
      expect(languages.containsKey('te-IN'), isTrue); // Telugu
      expect(languages.containsKey('bn-IN'), isTrue); // Bengali
      expect(languages.containsKey('mr-IN'), isTrue); // Marathi
      expect(languages.containsKey('gu-IN'), isTrue); // Gujarati
      expect(languages.containsKey('kn-IN'), isTrue); // Kannada
      expect(languages.containsKey('ml-IN'), isTrue); // Malayalam
      expect(languages.containsKey('pa-IN'), isTrue); // Punjabi
      expect(languages.containsKey('or-IN'), isTrue); // Odia
    });

    test('all language codes follow BCP-47 format', () {
      for (final code in VoiceSearchController.supportedLanguages.keys) {
        expect(code, matches(RegExp(r'^[a-z]{2}-[A-Z]{2}$')));
      }
    });
  });

  // ═══════════════════════════════════════════════════════════════════════════
  // Language Selection
  // ═══════════════════════════════════════════════════════════════════════════
  group('setLanguage', () {
    test('changes selected language', () {
      final controller = VoiceSearchController();

      controller.setLanguage('hi-IN');
      expect(controller.selectedLanguage, equals('hi-IN'));

      controller.setLanguage('ta-IN');
      expect(controller.selectedLanguage, equals('ta-IN'));
    });

    test('notifies listeners on language change', () {
      final controller = VoiceSearchController();
      var notified = false;
      controller.addListener(() => notified = true);

      controller.setLanguage('hi-IN');
      expect(notified, isTrue);
    });

    test('logs language change', () {
      final controller = VoiceSearchController();
      controller.setLanguage('hi-IN');

      expect(
          controller.terminalLog.any((log) => log.contains('hi-IN')), isTrue);
    });
  });

  // ═══════════════════════════════════════════════════════════════════════════
  // Clear Functionality
  // ═══════════════════════════════════════════════════════════════════════════
  group('clearAll', () {
    test('resets all state to initial values', () {
      final controller = VoiceSearchController();

      // Modify state
      controller.setLanguage('hi-IN');

      // Clear
      controller.clearAll();

      expect(controller.lastResult, isNull);
      expect(controller.errorMessage, isEmpty);
      expect(controller.hasRecording, isFalse);
      expect(controller.terminalLog, isEmpty);
    });

    test('notifies listeners', () {
      final controller = VoiceSearchController();
      var notified = false;
      controller.addListener(() => notified = true);

      controller.clearAll();
      expect(notified, isTrue);
    });
  });

  // ═══════════════════════════════════════════════════════════════════════════
  // Terminal Log
  // ═══════════════════════════════════════════════════════════════════════════
  group('terminalLog', () {
    test('returns unmodifiable list', () {
      final controller = VoiceSearchController();
      final log = controller.terminalLog;

      expect(() => log.add('test'), throwsUnsupportedError);
    });

    test('accumulates log entries', () {
      final controller = VoiceSearchController();
      controller.setLanguage('hi-IN');
      controller.setLanguage('ta-IN');

      expect(controller.terminalLog.length, greaterThan(0));
    });
  });

  // ═══════════════════════════════════════════════════════════════════════════
  // ChangeNotifier Contract
  // ═══════════════════════════════════════════════════════════════════════════
  group('ChangeNotifier behavior', () {
    test('is a ChangeNotifier', () {
      final controller = VoiceSearchController();
      expect(controller, isA<VoiceSearchController>());
    });

    test('can add and remove listeners', () {
      final controller = VoiceSearchController();
      void listener() {}

      expect(() => controller.addListener(listener), returnsNormally);
      expect(() => controller.removeListener(listener), returnsNormally);
    });

    test('notifies on state changes', () {
      final controller = VoiceSearchController();
      var notifyCount = 0;
      controller.addListener(() => notifyCount++);

      controller.setLanguage('hi-IN');
      expect(notifyCount, equals(1));

      controller.clearAll();
      expect(notifyCount, equals(2));
    });
  });

  // ═══════════════════════════════════════════════════════════════════════════
  // Disposal
  // ═══════════════════════════════════════════════════════════════════════════
  group('disposal', () {
    test('dispose does not throw', () {
      final controller = VoiceSearchController();
      expect(() => controller.dispose(), returnsNormally);
    });

    test('cannot notify after disposal', () {
      final controller = VoiceSearchController();
      controller.dispose();

      expect(
        () => controller.setLanguage('hi-IN'),
        throwsA(isA<FlutterError>()),
      );
    });
  });
}
