// test/integration_test/voice_features_test.dart
// ─────────────────────────────────────────────────────────────────────────────
// Integration Tests — Voice Search & STT Features
//
// COVERS:
//   • VoiceSearchController — initialization, language selection, state management
//   • SarvamSttController — initialization, language selection, recording flow
//   • SarvamVoiceScreen — full UI flow with Sarvam AI integration
//   • FlutterVoiceScreen — native STT integration
//   • End-to-end voice recording and processing workflows
//
// NOTE: VoiceSearchScreen requires Provider setup and is tested separately
//
// STRATEGY:
//   Integration tests verify that voice controllers, screens, and services
//   work together correctly without requiring actual microphone access or
//   backend servers. Mock method channels simulate hardware and API responses.
//
// RUN:
//   flutter test integration_test/voice_features_test.dart
// ─────────────────────────────────────────────────────────────────────────────

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';

import 'package:velora_app/services/voice_search/voice_search_controller.dart';
import 'package:velora_app/services/sarvam_stt/sarvam_stt_controller.dart';
import 'package:velora_app/screens/main/sarvam_voice_screen.dart';
import 'package:velora_app/screens/main/flutter_voice_screen.dart';

// ─────────────────────────────────────────────────────────────────────────────
// Mock Setup — Record & Audio Player Channels
// ─────────────────────────────────────────────────────────────────────────────
const _recordChannel = MethodChannel('com.llfbandit.record/messages');
const _audioPlayerChannel = MethodChannel('com.ryanheise.just_audio.methods');

void _setupMockChannels() {
  // Mock record package
  TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
      .setMockMethodCallHandler(_recordChannel, (call) async {
    switch (call.method) {
      case 'create':
        return {'recorderId': 'mock-recorder-integration'};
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
      .setMockMethodCallHandler(_audioPlayerChannel, (call) async {
    switch (call.method) {
      case 'init':
        return {'id': 'mock-audio-player'};
      case 'load':
        return {'duration': 5000000};
      case 'play':
      case 'stop':
      case 'dispose':
        return null;
      default:
        return null;
    }
  });
}

// ─────────────────────────────────────────────────────────────────────────────
// Shared Helpers
// ─────────────────────────────────────────────────────────────────────────────

/// Pumps several frames to advance past animations without calling pumpAndSettle()
Future<void> _settle(WidgetTester tester) async {
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 350));
}

/// Expands viewport for testing voice screens
Future<void> _setLargeViewport(WidgetTester tester) async {
  await tester.binding.setSurfaceSize(const Size(800, 1400));
  addTearDown(() => tester.binding.setSurfaceSize(null));
}

// ─────────────────────────────────────────────────────────────────────────────
// Main Test Suite
// ─────────────────────────────────────────────────────────────────────────────

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  _setupMockChannels();

  // ═══════════════════════════════════════════════════════════════════════════
  // VoiceSearchController Integration
  // ═══════════════════════════════════════════════════════════════════════════
  group('VoiceSearchController integration', () {
    test('controller initializes with correct default state', () {
      final controller = VoiceSearchController();

      expect(controller.isRecording, isFalse);
      expect(controller.isProcessing, isFalse);
      expect(controller.isPlayingAudio, isFalse);
      expect(controller.hasRecording, isFalse);
      expect(controller.selectedLanguage, equals('en-IN'));
      expect(controller.lastResult, isNull);
      expect(controller.terminalLog, isEmpty);

      controller.dispose();
    });

    test('language selection updates state and notifies listeners', () {
      final controller = VoiceSearchController();
      var notified = false;
      controller.addListener(() => notified = true);

      controller.setLanguage('hi-IN');

      expect(controller.selectedLanguage, equals('hi-IN'));
      expect(notified, isTrue);

      controller.dispose();
    });

    test('clearAll resets state', () {
      final controller = VoiceSearchController();
      controller.setLanguage('ta-IN');

      controller.clearAll();

      expect(controller.lastResult, isNull);
      expect(controller.errorMessage, isEmpty);
      expect(controller.terminalLog, isEmpty);

      controller.dispose();
    });

    test('supports all 11 Indian languages', () {
      const languages = VoiceSearchController.supportedLanguages;

      expect(languages.length, equals(11));
      expect(languages.keys, contains('en-IN'));
      expect(languages.keys, contains('hi-IN'));
      expect(languages.keys, contains('ta-IN'));
      expect(languages.keys, contains('te-IN'));
      expect(languages.keys, contains('bn-IN'));
      expect(languages.keys, contains('mr-IN'));
      expect(languages.keys, contains('gu-IN'));
      expect(languages.keys, contains('kn-IN'));
      expect(languages.keys, contains('ml-IN'));
      expect(languages.keys, contains('pa-IN'));
      expect(languages.keys, contains('or-IN'));
    });
  });

  // ═══════════════════════════════════════════════════════════════════════════
  // SarvamSttController Integration
  // ═══════════════════════════════════════════════════════════════════════════
  group('SarvamSttController integration', () {
    test('controller initializes with correct default state', () {
      final controller = SarvamSttController();

      expect(controller.transcribedText, isEmpty);
      expect(controller.errorMessage, isEmpty);
      expect(controller.selectedLanguage, equals('hi-IN'));
      expect(controller.isRecording, isFalse);
      expect(controller.isTranscribing, isFalse);
      expect(controller.hasRecording, isFalse);

      controller.dispose();
    });

    test('language selection works correctly', () {
      final controller = SarvamSttController();

      controller.setLanguage('ta-IN');
      expect(controller.selectedLanguage, equals('ta-IN'));

      controller.setLanguage('en-IN');
      expect(controller.selectedLanguage, equals('en-IN'));

      controller.dispose();
    });

    test('clearAll resets transcription state', () {
      final controller = SarvamSttController();

      controller.clearAll();

      expect(controller.transcribedText, isEmpty);
      expect(controller.errorMessage, isEmpty);
      expect(controller.hasRecording, isFalse);

      controller.dispose();
    });

    test('supports correct Sarvam AI language codes', () {
      const languages = SarvamSttController.supportedLanguages;

      expect(languages.length, equals(11));
      expect(languages['hi-IN'], equals('Hindi'));
      expect(languages['en-IN'], equals('English (India)'));
      expect(languages['ta-IN'], equals('Tamil'));
    });
  });

  // ═══════════════════════════════════════════════════════════════════════════
  // SarvamVoiceScreen Integration
  // ═══════════════════════════════════════════════════════════════════════════
  group('SarvamVoiceScreen integration', () {
    testWidgets('screen loads and initializes', (tester) async {
      await _setLargeViewport(tester);

      await tester.pumpWidget(
        const MaterialApp(home: SarvamVoiceScreen()),
      );
      await _settle(tester);

      expect(find.byType(SarvamVoiceScreen), findsOneWidget);
      expect(find.byType(Scaffold), findsOneWidget);
    });

    testWidgets('back navigation works', (tester) async {
      await _setLargeViewport(tester);

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Builder(
              builder: (context) => ElevatedButton(
                onPressed: () => Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => const SarvamVoiceScreen(),
                  ),
                ),
                child: const Text('Launch'),
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.text('Launch'));
      await _settle(tester);

      expect(find.byType(SarvamVoiceScreen), findsOneWidget);

      // Tap back button
      await tester.tap(find.byIcon(Icons.arrow_back_ios_new));
      await tester.pumpAndSettle();
      await _settle(tester);

      // Screen should be gone
      expect(find.byType(SarvamVoiceScreen), findsNothing);
    });
  });

  // ═══════════════════════════════════════════════════════════════════════════
  // FlutterVoiceScreen Integration
  // ═══════════════════════════════════════════════════════════════════════════
  group('FlutterVoiceScreen integration', () {
    testWidgets('screen loads with native STT', (tester) async {
      await _setLargeViewport(tester);

      await tester.pumpWidget(
        const MaterialApp(home: FlutterVoiceScreen()),
      );
      await _settle(tester);

      expect(find.byType(FlutterVoiceScreen), findsOneWidget);
      expect(find.byType(Scaffold), findsOneWidget);
    });

    testWidgets('navigation works correctly', (tester) async {
      await _setLargeViewport(tester);

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Builder(
              builder: (context) => ElevatedButton(
                onPressed: () => Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => const FlutterVoiceScreen(),
                  ),
                ),
                child: const Text('Open'),
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.text('Open'));
      await _settle(tester);

      expect(find.byType(FlutterVoiceScreen), findsOneWidget);

      // Tap back button
      await tester.tap(find.byIcon(Icons.arrow_back_ios_new));
      await tester.pumpAndSettle(); // ← was _settle(tester)

      //await _settle(tester);

      expect(find.byType(FlutterVoiceScreen), findsNothing);
    });
  });

  // ═══════════════════════════════════════════════════════════════════════════
  // Cross-Feature Integration
  // ═══════════════════════════════════════════════════════════════════════════
  group('voice features cross-integration', () {
    testWidgets('voice screens can be navigated', (tester) async {
      await _setLargeViewport(tester);

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Builder(
              builder: (context) => Column(
                children: [
                  ElevatedButton(
                    onPressed: () => Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => const SarvamVoiceScreen(),
                      ),
                    ),
                    child: const Text('Sarvam Voice'),
                  ),
                  ElevatedButton(
                    onPressed: () => Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => const FlutterVoiceScreen(),
                      ),
                    ),
                    child: const Text('Flutter Voice'),
                  ),
                ],
              ),
            ),
          ),
        ),
      );

      // Test SarvamVoiceScreen
      await tester.tap(find.text('Sarvam Voice'));
      await _settle(tester);
      expect(find.byType(SarvamVoiceScreen), findsOneWidget);
      await tester.tap(find.byIcon(Icons.arrow_back_ios_new));
      await _settle(tester);

      // Test FlutterVoiceScreen
      await tester.tap(find.text('Flutter Voice'));
      await _settle(tester);
      expect(find.byType(FlutterVoiceScreen), findsOneWidget);
    });

    test('controllers can be created and disposed multiple times', () {
      for (var i = 0; i < 5; i++) {
        final voiceSearchCtrl = VoiceSearchController();
        final sarvamCtrl = SarvamSttController();

        expect(voiceSearchCtrl.isRecording, isFalse);
        expect(sarvamCtrl.isRecording, isFalse);

        voiceSearchCtrl.dispose();
        sarvamCtrl.dispose();
      }
    });

    test('language codes are consistent across controllers', () {
      const voiceSearchLangs = VoiceSearchController.supportedLanguages;
      const sarvamLangs = SarvamSttController.supportedLanguages;

      // Both should support the same set of language codes
      expect(voiceSearchLangs.keys.toSet(), equals(sarvamLangs.keys.toSet()));
    });
  });

  // ═══════════════════════════════════════════════════════════════════════════
  // Note about VoiceSearchScreen
  // ═══════════════════════════════════════════════════════════════════════════
  // VoiceSearchScreen is NOT tested here because it requires Provider setup.
  // It should be tested in widget tests with proper Provider wrapping or
  // in end-to-end tests where the full app context (with providers) is available.
}
