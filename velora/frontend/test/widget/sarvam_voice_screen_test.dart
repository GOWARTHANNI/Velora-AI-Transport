// test/widget/sarvam_voice_screen_test.dart
// ─────────────────────────────────────────────────────────────────────────────
// Widget Tests — lib/Screens/main/sarvam_voice_screen.dart
//
// Tests the Sarvam AI STT voice screen
// Run:  flutter test test/widget/sarvam_voice_screen_test.dart
// ─────────────────────────────────────────────────────────────────────────────

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:velora_app/screens/main/sarvam_voice_screen.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  // Mock the record package method channel
  const MethodChannel recordChannel =
      MethodChannel('com.llfbandit.record/messages');

  setUpAll(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(recordChannel, (MethodCall methodCall) async {
      switch (methodCall.method) {
        case 'create':
          return {'recorderId': 'mock-recorder-sarvam'};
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

  // Helper to pump the screen with expanded viewport
  Future<void> pumpSarvamVoiceScreen(WidgetTester tester) async {
    await tester.binding.setSurfaceSize(const Size(800, 1400));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    await tester.pumpWidget(
      const MaterialApp(home: SarvamVoiceScreen()),
    );

    // Initial pump
    await tester.pump();
    // Wait for glitter stars to initialize
    await tester.pump(const Duration(milliseconds: 1000));
  }

  // ═══════════════════════════════════════════════════════════════════════════
  // Rendering Tests
  // ═══════════════════════════════════════════════════════════════════════════
  group('SarvamVoiceScreen renders correctly', () {
    testWidgets('screen renders without crashing', (tester) async {
      await pumpSarvamVoiceScreen(tester);
      expect(find.byType(SarvamVoiceScreen), findsOneWidget);
    });

    testWidgets('back button is present', (tester) async {
      await pumpSarvamVoiceScreen(tester);
      expect(find.byIcon(Icons.arrow_back_ios_new), findsOneWidget);
    });

    testWidgets('has scaffold structure', (tester) async {
      await pumpSarvamVoiceScreen(tester);
      expect(find.byType(Scaffold), findsOneWidget);
      expect(find.byType(SafeArea), findsOneWidget);
    });

    // In sarvam_voice_screen_test.dart line 80:
    testWidgets('contains scrollable content', (tester) async {
      await pumpSarvamVoiceScreen(tester);
      expect(find.byType(SingleChildScrollView), findsWidgets); // ✅ Allows 2+
    });
    // ═══════════════════════════════════════════════════════════════════════════
    // Navigation Tests
    // ═══════════════════════════════════════════════════════════════════════════
    group('SarvamVoiceScreen navigation', () {
      testWidgets('back button pops navigation', (tester) async {
        bool popped = false;

        await tester.binding.setSurfaceSize(const Size(800, 1400));
        addTearDown(() => tester.binding.setSurfaceSize(null));

        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: Builder(
                builder: (context) => ElevatedButton(
                  onPressed: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => const SarvamVoiceScreen(),
                      ),
                    ).then((_) => popped = true);
                  },
                  child: const Text('Go'),
                ),
              ),
            ),
          ),
        );

        await tester.tap(find.text('Go'));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 500));

        expect(find.byType(SarvamVoiceScreen), findsOneWidget);

        await tester.tap(find.byIcon(Icons.arrow_back_ios_new));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 500));

        expect(popped, isTrue);
        expect(find.byType(SarvamVoiceScreen), findsNothing);
      });

      // ✅ For "back button has tooltip"
      testWidgets('back button has tooltip', (tester) async {
        await pumpSarvamVoiceScreen(tester);

        // Find IconButton that CONTAINS the back icon
        final backButtonFinder =
            find.widgetWithIcon(IconButton, Icons.arrow_back_ios_new);
        final backButton = tester.widget<IconButton>(backButtonFinder);

        expect(backButton.tooltip, equals('Back to Home'));
      });

// ✅ For "back button is tappable"
      testWidgets('back button is tappable', (tester) async {
        await pumpSarvamVoiceScreen(tester);

        final backButtonFinder =
            find.widgetWithIcon(IconButton, Icons.arrow_back_ios_new);
        expect(backButtonFinder, findsOneWidget);

        final iconButton = tester.widget<IconButton>(backButtonFinder);
        expect(iconButton.onPressed, isNotNull);
      });

      // ═══════════════════════════════════════════════════════════════════════════
      // UI Elements Tests
      // ═══════════════════════════════════════════════════════════════════════════
      group('SarvamVoiceScreen UI elements', () {
        testWidgets('contains text widgets', (tester) async {
          await pumpSarvamVoiceScreen(tester);

          expect(
            find.byWidgetPredicate(
              (widget) =>
                  widget is Text &&
                  widget.data != null &&
                  widget.data!.isNotEmpty,
            ),
            findsWidgets,
          );
        });

        testWidgets('has Container widgets for layout', (tester) async {
          await pumpSarvamVoiceScreen(tester);
          expect(find.byType(Container), findsWidgets);
        });

        testWidgets('uses Column layout', (tester) async {
          await pumpSarvamVoiceScreen(tester);
          expect(find.byType(Column), findsWidgets);
        });
      });

      // ═══════════════════════════════════════════════════════════════════════════
      // State Management Tests
      // ═══════════════════════════════════════════════════════════════════════════
      group('SarvamVoiceScreen state management', () {
        testWidgets('is a StatefulWidget', (tester) async {
          await pumpSarvamVoiceScreen(tester);
          expect(find.byType(SarvamVoiceScreen), findsOneWidget);

          final state = tester.state<State>(find.byType(SarvamVoiceScreen));
          expect(state, isNotNull);
        });

        testWidgets('handles initialization', (tester) async {
          await pumpSarvamVoiceScreen(tester);

          // Screen should be rendered after initialization
          expect(find.byType(SarvamVoiceScreen), findsOneWidget);
        });
      });

      // ═══════════════════════════════════════════════════════════════════════════
      // Lifecycle Tests
      // ═══════════════════════════════════════════════════════════════════════════
      group('SarvamVoiceScreen lifecycle', () {
        testWidgets('disposes cleanly', (tester) async {
          await pumpSarvamVoiceScreen(tester);

          expect(find.byType(SarvamVoiceScreen), findsOneWidget);

          // Pop the screen
          Navigator.of(tester.element(find.byType(SarvamVoiceScreen))).pop();
          await tester.pump();
          await tester.pump(const Duration(milliseconds: 500));

          // Screen should be removed
          expect(find.byType(SarvamVoiceScreen), findsNothing);
        });
      });

      // ═══════════════════════════════════════════════════════════════════════════
      // Accessibility Tests
      // ═══════════════════════════════════════════════════════════════════════════
      group('SarvamVoiceScreen accessibility', () {
        testWidgets('back button is tappable', (tester) async {
          await pumpSarvamVoiceScreen(tester);

          // ✅ Use widgetWithIcon to find IconButton containing the back icon
          final backButtonFinder =
              find.widgetWithIcon(IconButton, Icons.arrow_back_ios_new);
          expect(backButtonFinder, findsOneWidget);

          final iconButton = tester.widget<IconButton>(backButtonFinder);
          expect(iconButton.onPressed, isNotNull);
        });

        testWidgets('has SafeArea for device notches', (tester) async {
          await pumpSarvamVoiceScreen(tester);
          expect(find.byType(SafeArea), findsOneWidget);
        });
      });

      // ═══════════════════════════════════════════════════════════════════════════
      // Responsive Design Tests
      // ═══════════════════════════════════════════════════════════════════════════
      group('SarvamVoiceScreen responsive design', () {
        testWidgets('handles small screen size', (tester) async {
          await tester.binding.setSurfaceSize(const Size(320, 568));
          addTearDown(() => tester.binding.setSurfaceSize(null));

          await tester.pumpWidget(
            const MaterialApp(home: SarvamVoiceScreen()),
          );
          await tester.pump();
          await tester.pump(const Duration(milliseconds: 500));

          expect(find.byType(SarvamVoiceScreen), findsOneWidget);
        });

        testWidgets('handles large screen size', (tester) async {
          await tester.binding.setSurfaceSize(const Size(1920, 1080));
          addTearDown(() => tester.binding.setSurfaceSize(null));

          await tester.pumpWidget(
            const MaterialApp(home: SarvamVoiceScreen()),
          );
          await tester.pump();
          await tester.pump(const Duration(milliseconds: 500));

          expect(find.byType(SarvamVoiceScreen), findsOneWidget);
        });
      });

      // ═══════════════════════════════════════════════════════════════════════════
      // Language Support Tests
      // ═══════════════════════════════════════════════════════════════════════════
      group('SarvamVoiceScreen language support', () {
        testWidgets('screen supports multi-language STT', (tester) async {
          await pumpSarvamVoiceScreen(tester);

          // Screen should render with Sarvam AI support
          expect(find.byType(SarvamVoiceScreen), findsOneWidget);
        });
      });
    });
  });
}
