// test/widget/flutter_voice_screen_test.dart
// ─────────────────────────────────────────────────────────────────────────────
// Widget Tests — lib/Screens/main/flutter_voice_screen.dart
//
// Tests the native Flutter speech-to-text screen
// Run:  flutter test test/widget/flutter_voice_screen_test.dart
// ─────────────────────────────────────────────────────────────────────────────

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:velora_app/screens/main/flutter_voice_screen.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  // Helper to pump the screen with expanded viewport
  Future<void> pumpFlutterVoiceScreen(WidgetTester tester) async {
    await tester.binding.setSurfaceSize(const Size(800, 1400));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    await tester.pumpWidget(
      const MaterialApp(home: FlutterVoiceScreen()),
    );

    // Initial pump
    await tester.pump();
    // Wait for glitter stars to initialize
    await tester.pump(const Duration(milliseconds: 1000));
  }

  // ═══════════════════════════════════════════════════════════════════════════
  // Rendering Tests
  // ═══════════════════════════════════════════════════════════════════════════
  group('FlutterVoiceScreen renders correctly', () {
    testWidgets('screen renders without crashing', (tester) async {
      await pumpFlutterVoiceScreen(tester);
      expect(find.byType(FlutterVoiceScreen), findsOneWidget);
    });

    testWidgets('back button is present', (tester) async {
      await pumpFlutterVoiceScreen(tester);
      expect(find.byIcon(Icons.arrow_back_ios_new), findsOneWidget);
    });

    testWidgets('has scaffold structure', (tester) async {
      await pumpFlutterVoiceScreen(tester);
      expect(find.byType(Scaffold), findsOneWidget);
      expect(find.byType(SafeArea), findsOneWidget);
    });

    testWidgets('contains scrollable content', (tester) async {
      await pumpFlutterVoiceScreen(tester);
      expect(find.byType(SingleChildScrollView), findsOneWidget);
    });
  });

  // ═══════════════════════════════════════════════════════════════════════════
  // Navigation Tests
  // ═══════════════════════════════════════════════════════════════════════════
  group('FlutterVoiceScreen navigation', () {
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
                      builder: (_) => const FlutterVoiceScreen(),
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

      expect(find.byType(FlutterVoiceScreen), findsOneWidget);

      await tester.tap(find.byIcon(Icons.arrow_back_ios_new));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));

      expect(popped, isTrue);
      expect(find.byType(FlutterVoiceScreen), findsNothing);
    });

    testWidgets('back button has tooltip', (tester) async {
      await pumpFlutterVoiceScreen(tester);
// ✅ Use ancestor finder to get the IconButton parent
      final backButtonFinder = find.ancestor(
        of: find.byIcon(Icons.arrow_back_ios_new),
        matching: find.byType(IconButton),
      );

      expect(backButtonFinder, findsOneWidget);

      final backButton = tester.widget<IconButton>(backButtonFinder);
      expect(backButton.tooltip, equals('Back to Home'));
    });

    // ═══════════════════════════════════════════════════════════════════════════
    // UI Elements Tests
    // ═══════════════════════════════════════════════════════════════════════════
    group('FlutterVoiceScreen UI elements', () {
      testWidgets('contains instruction text', (tester) async {
        await pumpFlutterVoiceScreen(tester);

        // Should have some instructional content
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
        await pumpFlutterVoiceScreen(tester);
        expect(find.byType(Container), findsWidgets);
      });

      testWidgets('uses Column layout', (tester) async {
        await pumpFlutterVoiceScreen(tester);
        expect(find.byType(Column), findsWidgets);
      });
    });

    // ═══════════════════════════════════════════════════════════════════════════
    // State Management Tests
    // ═══════════════════════════════════════════════════════════════════════════
    group('FlutterVoiceScreen state management', () {
      testWidgets('is a StatefulWidget', (tester) async {
        await pumpFlutterVoiceScreen(tester);
        expect(find.byType(FlutterVoiceScreen), findsOneWidget);

        final state = tester.state<State>(find.byType(FlutterVoiceScreen));
        expect(state, isNotNull);
      });

      testWidgets('handles initialization', (tester) async {
        await pumpFlutterVoiceScreen(tester);

        // Screen should be rendered after initialization
        expect(find.byType(FlutterVoiceScreen), findsOneWidget);
      });
    });

    // ═══════════════════════════════════════════════════════════════════════════
    // Lifecycle Tests
    // ═══════════════════════════════════════════════════════════════════════════
    group('FlutterVoiceScreen lifecycle', () {
      testWidgets('disposes cleanly', (tester) async {
        await pumpFlutterVoiceScreen(tester);

        expect(find.byType(FlutterVoiceScreen), findsOneWidget);

        // Pop the screen
        Navigator.of(tester.element(find.byType(FlutterVoiceScreen))).pop();
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 500));

        // Screen should be removed
        expect(find.byType(FlutterVoiceScreen), findsNothing);
      });
    });

    // ═══════════════════════════════════════════════════════════════════════════
    // Accessibility Tests
    // ═══════════════════════════════════════════════════════════════════════════
    group('FlutterVoiceScreen accessibility', () {
      testWidgets('back button is tappable', (tester) async {
        await pumpFlutterVoiceScreen(tester);

        final backButton = find.ancestor(
          of: find.byIcon(Icons.arrow_back_ios_new),
          matching: find.byType(IconButton),
        );

        expect(backButton, findsOneWidget);

        final iconButton = tester.widget<IconButton>(backButton);
        expect(iconButton.onPressed, isNotNull);
      });
      testWidgets('has SafeArea for device notches', (tester) async {
        await pumpFlutterVoiceScreen(tester);
        expect(find.byType(SafeArea), findsOneWidget);
      });
    });

    // ═══════════════════════════════════════════════════════════════════════════
    // Responsive Design Tests
    // ═══════════════════════════════════════════════════════════════════════════
    group('FlutterVoiceScreen responsive design', () {
      testWidgets('handles small screen size', (tester) async {
        await tester.binding.setSurfaceSize(const Size(320, 568));
        addTearDown(() => tester.binding.setSurfaceSize(null));

        await tester.pumpWidget(
          const MaterialApp(home: FlutterVoiceScreen()),
        );
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 500));

        expect(find.byType(FlutterVoiceScreen), findsOneWidget);
      });

      testWidgets('handles large screen size', (tester) async {
        await tester.binding.setSurfaceSize(const Size(1920, 1080));
        addTearDown(() => tester.binding.setSurfaceSize(null));

        await tester.pumpWidget(
          const MaterialApp(home: FlutterVoiceScreen()),
        );
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 500));

        expect(find.byType(FlutterVoiceScreen), findsOneWidget);
      });
    });
  });
}
