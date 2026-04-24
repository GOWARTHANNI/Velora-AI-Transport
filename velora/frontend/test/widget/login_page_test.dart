// test/widget/login_page_test.dart
// ─────────────────────────────────────────────────────────────────────────────
// Widget Tests — lib/screens/auth/login_page.dart
//
// WHY THE PREVIOUS VERSIONS DIDN'T WORK
// ─────────────────────────────────────────────────────────────────────────────
// • Navigation: LoginPage uses Navigator.push(context, veloraRoute(Widget))
//   — a direct Route object, NOT a named push. onGenerateRoute never fires
//   for direct pushes, so it was useless. The fix is injecting onForgotPassword
//   and onSignUp callbacks into LoginPage itself.
//
// • Network: ApiService.login() is a static method. HttpOverrides only
//   intercepts dart:io sockets, but if ApiService uses dio (which manages
//   its own adapters), HttpOverrides has no effect. The fix is injecting
//   a loginOverride callback that replaces the entire ApiService call.
//
// • Pending timers: GlitterStarBackground runs an AnimationController
//   that outlives the test. Fix: drain with tester.pump(5s) at end of
//   every test.
//
// CHANGES REQUIRED IN login_page.dart (see updated file)
// ─────────────────────────────────────────────────────────────────────────────
// Three optional constructor parameters added — production code is unchanged
// because all three default to null and the original behaviour is preserved:
//
//   LoginPage({
//     this.onForgotPassword,   // VoidCallback?
//     this.onSignUp,           // VoidCallback?
//     this.loginOverride,      // Future<Map<String,dynamic>> Function(email, pw)?
//   })
//
// Run:  flutter test test/widget/login_page_test.dart
// ─────────────────────────────────────────────────────────────────────────────

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:velora_app/screens/auth/login_page.dart';

// ─────────────────────────────────────────────────────────────────────────────
// Builders
// ─────────────────────────────────────────────────────────────────────────────

/// Standard build — no navigation hooks, no login override.
/// Used for every test that doesn't touch navigation or the API.
Widget buildLoginPage({
  VoidCallback? onForgotPassword,
  VoidCallback? onSignUp,
  Future<Map<String, dynamic>> Function(String, String)? loginOverride,
}) {
  return MaterialApp(
    home: LoginPage(
      onForgotPassword: onForgotPassword,
      onSignUp: onSignUp,
      loginOverride: loginOverride,
    ),
  );
}

// ─────────────────────────────────────────────────────────────────────────────
// Helpers
// ─────────────────────────────────────────────────────────────────────────────

/// Drains GlitterStarBackground's AnimationController and any SnackBar timers.
/// Must be called at the END of every test that doesn't call pumpAndSettle().
Future<void> _drainTimers(WidgetTester tester) =>
    tester.pump(const Duration(seconds: 5));

/// Fills both fields and taps Login.
Future<void> _fillAndSubmit(WidgetTester tester,
    {String email = 'user@test.com', String password = 'password123'}) async {
  await tester.enterText(
      find.widgetWithText(TextField, 'Enter your email'), email);
  await tester.enterText(
      find.widgetWithText(TextField, 'Enter your password'), password);
  await tester.tap(find.text('Login'));
  await tester.pump();
}

// ─────────────────────────────────────────────────────────────────────────────

void main() {
  // ═══════════════════════════════════════════════════════════════════════════
  // Rendering
  // ═══════════════════════════════════════════════════════════════════════════
  group('LoginPage renders correctly', () {
    testWidgets('VELORA logo text is visible', (tester) async {
      await tester.pumpWidget(buildLoginPage());
      expect(find.text('VELORA'), findsOneWidget);
      await _drainTimers(tester);
    });

    testWidgets('Login to Your Account subtitle is visible', (tester) async {
      await tester.pumpWidget(buildLoginPage());
      expect(find.text('Login to Your Account'), findsOneWidget);
      await _drainTimers(tester);
    });

    testWidgets('email TextField is present', (tester) async {
      await tester.pumpWidget(buildLoginPage());
      expect(find.byType(TextField), findsWidgets);
      expect(
          find.widgetWithText(TextField, 'Enter your email'), findsOneWidget);
      await _drainTimers(tester);
    });

    testWidgets('password TextField is present with hint', (tester) async {
      await tester.pumpWidget(buildLoginPage());
      expect(find.widgetWithText(TextField, 'Enter your password'),
          findsOneWidget);
      await _drainTimers(tester);
    });

    testWidgets('Login button is present', (tester) async {
      await tester.pumpWidget(buildLoginPage());
      expect(find.text('Login'), findsOneWidget);
      await _drainTimers(tester);
    });

    testWidgets('Forgot Password link is present', (tester) async {
      await tester.pumpWidget(buildLoginPage());
      expect(find.text('Forgot Password?'), findsOneWidget);
      await _drainTimers(tester);
    });

    testWidgets('Sign Up link is present', (tester) async {
      await tester.pumpWidget(buildLoginPage());
      expect(find.text('Sign Up'), findsOneWidget);
      await _drainTimers(tester);
    });

    testWidgets('eye icon for password visibility toggle is present',
        (tester) async {
      await tester.pumpWidget(buildLoginPage());
      expect(find.byIcon(Icons.visibility_off), findsOneWidget);
      await _drainTimers(tester);
    });
  });

  // ═══════════════════════════════════════════════════════════════════════════
  // Form Validation — Empty Fields
  // ═══════════════════════════════════════════════════════════════════════════
  group('LoginPage — empty field validation', () {
    testWidgets('tapping Login with empty fields shows snackbar',
        (tester) async {
      await tester.pumpWidget(buildLoginPage());
      await tester.tap(find.text('Login'));
      await tester.pump();
      expect(find.text('Please fill in all fields'), findsOneWidget);
      await _drainTimers(tester);
    });

    testWidgets('tapping Login with only email shows snackbar', (tester) async {
      await tester.pumpWidget(buildLoginPage());
      await tester.enterText(
          find.widgetWithText(TextField, 'Enter your email'), 'user@test.com');
      await tester.tap(find.text('Login'));
      await tester.pump();
      expect(find.text('Please fill in all fields'), findsOneWidget);
      await _drainTimers(tester);
    });
  });

  // ═══════════════════════════════════════════════════════════════════════════
  // Form Validation — Invalid Email
  // ═══════════════════════════════════════════════════════════════════════════
  group('LoginPage — email validation', () {
    testWidgets('invalid email format shows snackbar', (tester) async {
      await tester.pumpWidget(buildLoginPage());
      await _fillAndSubmit(tester, email: 'notanemail');
      expect(find.text('Please enter a valid email'), findsOneWidget);
      await _drainTimers(tester);
    });

    testWidgets('email missing @ shows snackbar', (tester) async {
      await tester.pumpWidget(buildLoginPage());
      await _fillAndSubmit(tester, email: 'userdomain.com');
      expect(find.text('Please enter a valid email'), findsOneWidget);
      await _drainTimers(tester);
    });
  });

  // ═══════════════════════════════════════════════════════════════════════════
  // Form Validation — Short Password
  // ═══════════════════════════════════════════════════════════════════════════
  group('LoginPage — password validation', () {
    testWidgets('password under 6 chars shows length warning', (tester) async {
      await tester.pumpWidget(buildLoginPage());
      await _fillAndSubmit(tester, password: 'abc');
      expect(
          find.text('Password must be at least 6 characters'), findsOneWidget);
      await _drainTimers(tester);
    });
  });

  // ═══════════════════════════════════════════════════════════════════════════
  // Password Visibility Toggle
  // ═══════════════════════════════════════════════════════════════════════════
  group('LoginPage — password visibility', () {
    testWidgets('eye icon tap toggles password visibility', (tester) async {
      await tester.pumpWidget(buildLoginPage());
      expect(find.byIcon(Icons.visibility_off), findsOneWidget);
      expect(find.byIcon(Icons.visibility), findsNothing);

      await tester.tap(find.byIcon(Icons.visibility_off));
      await tester.pump();

      expect(find.byIcon(Icons.visibility), findsOneWidget);
      expect(find.byIcon(Icons.visibility_off), findsNothing);
      await _drainTimers(tester);
    });

    testWidgets('second tap hides password again', (tester) async {
      await tester.pumpWidget(buildLoginPage());
      await tester.tap(find.byIcon(Icons.visibility_off));
      await tester.pump();
      await tester.tap(find.byIcon(Icons.visibility));
      await tester.pump();
      expect(find.byIcon(Icons.visibility_off), findsOneWidget);
      await _drainTimers(tester);
    });
  });

  // ═══════════════════════════════════════════════════════════════════════════
  // Navigation
  // FIX: inject callbacks so no real page is ever constructed or pushed.
  // ═══════════════════════════════════════════════════════════════════════════
  group('LoginPage — navigation', () {
    testWidgets('tapping Forgot Password calls onForgotPassword',
        (tester) async {
      bool called = false;

      await tester.pumpWidget(
        buildLoginPage(onForgotPassword: () => called = true),
      );

      await tester.tap(find.text('Forgot Password?'));
      await tester.pump();

      expect(called, isTrue,
          reason: 'onForgotPassword callback should have been invoked');
      await _drainTimers(tester);
    });

    testWidgets('tapping Sign Up calls onSignUp', (tester) async {
      bool called = false;

      await tester.pumpWidget(
        buildLoginPage(onSignUp: () => called = true),
      );

      await tester.tap(find.text('Sign Up'));
      await tester.pump();

      expect(called, isTrue,
          reason: 'onSignUp callback should have been invoked');
      await _drainTimers(tester);
    });
  });

  // ═══════════════════════════════════════════════════════════════════════════
  // Loading State
  // FIX: inject loginOverride with a never-completing Completer so ApiService
  //      is bypassed entirely — no network call, no dio, no http package.
  // ═══════════════════════════════════════════════════════════════════════════
  group('LoginPage — loading state', () {
    // Returns a login override backed by a Completer that never completes,
    // locking the widget in its loading state indefinitely.
    Future<Map<String, dynamic>> Function(String, String) frozenLogin() {
      final completer = Completer<Map<String, dynamic>>();
      return (_, __) => completer.future; // intentionally never resolved
    }

    testWidgets('login button shows CircularProgressIndicator while loading',
        (tester) async {
      await tester.pumpWidget(buildLoginPage(loginOverride: frozenLogin()));

      await _fillAndSubmit(tester);

      expect(find.byType(CircularProgressIndicator), findsOneWidget);
      // No _drainTimers: completer keeps the future alive, no stray timers.
      await _drainTimers(tester); // ← ADD THIS LINE
    });

    testWidgets('fields are disabled while loading', (tester) async {
      await tester.pumpWidget(buildLoginPage(loginOverride: frozenLogin()));

      await _fillAndSubmit(tester);

      final emailField = tester.widget<TextField>(
        find.widgetWithText(TextField, 'user@test.com'),
      );
      expect(emailField.enabled, isFalse);
      await _drainTimers(tester); // ← ADD THIS
    });
  });
}
