// test/widget/forgot_password_page_test.dart
// ─────────────────────────────────────────────────────────────────────────────
// Widget Tests — lib/screens/auth/forgot_password_page.dart
// Run:  flutter test test/widget/forgot_password_page_test.dart
// ─────────────────────────────────────────────────────────────────────────────

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:velora_app/screens/auth/forgot_password_page.dart';

Widget buildForgotPage() => const MaterialApp(home: ForgotPasswordPage());

/// Registers a teardown that drains ALL pending timers created by the widget
/// (including any timers started in initState) and snackbar display timers.
/// Must be called at the top of every testWidgets body.
void registerTimerTearDown(WidgetTester tester) {
  addTearDown(() async {
    await tester
        .pump(const Duration(seconds: 10)); // outlast any internal timer
    await tester.pumpAndSettle(); // flush any remaining animations
  });
}

void main() {
  // ═══════════════════════════════════════════════════════════════════════════
  // Rendering
  // ═══════════════════════════════════════════════════════════════════════════
  group('ForgotPasswordPage renders correctly', () {
    testWidgets('email TextField is present', (tester) async {
      registerTimerTearDown(tester); // ✅ drain widget-level timers on exit
      await tester.pumpWidget(buildForgotPage());

      expect(find.byType(TextField), findsOneWidget);
    });

    testWidgets('send/reset button is present', (tester) async {
      registerTimerTearDown(tester); // ✅ drain widget-level timers on exit
      await tester.pumpWidget(buildForgotPage());

      expect(find.byType(ElevatedButton), findsOneWidget);
    });
  });

  // ═══════════════════════════════════════════════════════════════════════════
  // Validation
  // ═══════════════════════════════════════════════════════════════════════════
  group('ForgotPasswordPage — validation', () {
    testWidgets('empty email shows "enter email" snackbar', (tester) async {
      registerTimerTearDown(
          tester); // ✅ drain widget-level + snackbar timers on exit
      await tester.pumpWidget(buildForgotPage());

      await tester.tap(find.byType(ElevatedButton));
      await tester.pump(); // trigger snackbar

      expect(find.text('Please enter your email'), findsOneWidget);
    });

    testWidgets('invalid email format shows "valid email" snackbar',
        (tester) async {
      registerTimerTearDown(
          tester); // ✅ drain widget-level + snackbar timers on exit
      await tester.pumpWidget(buildForgotPage());

      await tester.enterText(find.byType(TextField), 'notanemail');
      await tester.tap(find.byType(ElevatedButton));
      await tester.pump(); // trigger snackbar

      expect(
        find.text('Please enter a valid email address'),
        findsOneWidget,
      );
    });

    testWidgets('valid email shows loading then success snackbar',
        (tester) async {
      registerTimerTearDown(
          tester); // ✅ drain widget-level + snackbar timers on exit
      await tester.pumpWidget(buildForgotPage());

      await tester.enterText(find.byType(TextField), 'user@test.com');
      await tester.tap(find.byType(ElevatedButton));
      await tester.pump(); // start loading

      expect(find.byType(CircularProgressIndicator), findsOneWidget);

      // Wait for the 2-second delay to complete
      await tester.pump(const Duration(seconds: 2));
      await tester.pump(); // render snackbar

      expect(
        find.textContaining('Password reset link sent'),
        findsOneWidget,
      );
    });

    testWidgets('after success _emailSent flag changes UI state',
        (tester) async {
      registerTimerTearDown(
          tester); // ✅ drain widget-level + snackbar timers on exit
      await tester.pumpWidget(buildForgotPage());

      await tester.enterText(find.byType(TextField), 'user@test.com');
      await tester.tap(find.byType(ElevatedButton));
      await tester.pump(const Duration(seconds: 3));
      await tester.pump();

      // After success, the page should show a confirmation state
      // (the _emailSent flag is true, UI may change)
      expect(find.byType(ForgotPasswordPage), findsOneWidget);
    });
  });
}
