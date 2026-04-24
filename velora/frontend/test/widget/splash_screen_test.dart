// test/widget/splash_screen_test.dart
// ─────────────────────────────────────────────────────────────────────────────
// Widget Tests — lib/screens/main/splash_screen.dart
// Run:  flutter test test/widget/splash_screen_test.dart
// ─────────────────────────────────────────────────────────────────────────────

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:velora_app/screens/main/splash_screen.dart';

// ✅ Bare splash — no navigation callback, used by non-navigation tests
Widget buildSplashScreen() => const MaterialApp(home: SplashScreen());

void main() {
  group('SplashScreen', () {
    testWidgets('renders without crashing', (tester) async {
      await tester.pumpWidget(buildSplashScreen());
      expect(find.byType(SplashScreen), findsOneWidget);
    });

    testWidgets('background is dark-themed', (tester) async {
      await tester.pumpWidget(buildSplashScreen());

      final scaffold = tester.widget<Scaffold>(find.byType(Scaffold));
      expect(scaffold.backgroundColor, equals(const Color(0xFF0d0010)));
    });

    testWidgets('navigates away after 2 seconds', (tester) async {
      bool navigated = false;

      // ✅ Inject callback — LogoDesignPage is NEVER loaded, no foreign timers
      await tester.pumpWidget(
        MaterialApp(
          home: SplashScreen(
            onNavigate: () => navigated = true,
          ),
        ),
      );

      // ✅ Advance past the 2-second timer
      await tester.pump(const Duration(seconds: 2));

      // ✅ One frame to execute the callback
      await tester.pump();

      // ✅ Verify navigation was triggered
      expect(navigated, isTrue);
    });

    testWidgets('animated particles are rendered', (tester) async {
      await tester.pumpWidget(buildSplashScreen());
      expect(find.byType(AnimatedBuilder), findsWidgets);
    });

    testWidgets('dispose cleans up controllers without error', (tester) async {
      await tester.pumpWidget(buildSplashScreen());
      await tester.pump();

      // Replace widget → triggers dispose() on SplashScreen
      await tester.pumpWidget(const MaterialApp(home: Scaffold()));
    });
  });
}
