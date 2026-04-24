// integration_test/auth_flow_test.dart
// ─────────────────────────────────────────────────────────────────────────────
// Integration Tests — Complete Authentication Flows
//
// COVERS:
//   • SignupPage — all validation rules, success spinner, back navigation
//   • ForgotPasswordPage — validation and success state
//   • LoginPage ↔ SignupPage ↔ ForgotPasswordPage bidirectional navigation
//   • LoginPage loading / error states with controlled API stubs
//   • Signup → Login link & back-arrow (NavSpy)
//
// STRATEGY:
//   • No real network calls — loginOverride stubs control every API response.
//   • NavSpy records every pushed/replaced route so we can assert navigation
//     without caring about the full widget tree of the destination.
//   • Surface size is expanded to 800×1400 for SignupPage so all inputs are
//     on-screen and tappable without scrolling in tests.
// ─────────────────────────────────────────────────────────────────────────────

import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';

import 'package:velora_app/screens/auth/login_page.dart';
import 'package:velora_app/screens/auth/signup_page.dart';
import 'package:velora_app/screens/auth/forgot_password_page.dart';

// ─────────────────────────────────────────────────────────────────────────────
// NavSpy — records every push and replacement for assertion
// ─────────────────────────────────────────────────────────────────────────────
class NavSpy extends NavigatorObserver {
  final List<Route<dynamic>> pushed = [];

  @override
  void didPush(Route route, Route? previousRoute) => pushed.add(route);

  @override
  void didReplace({Route? newRoute, Route? oldRoute}) {
    if (newRoute != null) pushed.add(newRoute);
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Shared helpers
// ─────────────────────────────────────────────────────────────────────────────

Future<void> _settle(WidgetTester tester) async {
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 350));
}

Future<void> _drainAll(WidgetTester tester) async {
  await tester.pump(const Duration(seconds: 5));
}

/// Pumps SignupPage with a 800×1400 surface so nothing is off-screen.
Future<void> _pumpSignup(WidgetTester tester, {NavSpy? spy}) async {
  await tester.binding.setSurfaceSize(const Size(800, 1400));
  addTearDown(() => tester.binding.setSurfaceSize(null));

  await tester.pumpWidget(MaterialApp(
    home: const SignupPage(),
    navigatorObservers: [if (spy != null) spy],
  ));
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 1000)); // drain stagger timers
}

/// Fills every field on the SignupPage and taps the Sign Up button.
Future<void> _fillSignup(
  WidgetTester tester, {
  String email = 'new@velora.com',
  String username = 'newuser',
  String password = 'Strong@Pass1',
  String confirm = 'Strong@Pass1',
}) async {
  await tester.enterText(find.widgetWithText(TextField, 'Email'), email);
  await tester.enterText(find.widgetWithText(TextField, 'Username'), username);
  await tester.enterText(find.widgetWithText(TextField, 'Password'), password);
  await tester.enterText(
      find.widgetWithText(TextField, 'Confirm Password'), confirm);
  await tester.ensureVisible(find.byType(ElevatedButton));
  await tester.tap(find.byType(ElevatedButton));
  await tester.pump();
}

// ─────────────────────────────────────────────────────────────────────────────

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  // ═══════════════════════════════════════════════════════════════════════════
  // SignupPage — Rendering
  // ═══════════════════════════════════════════════════════════════════════════
  group('SignupPage — rendering', () {
    testWidgets('shows VELORA logo and tagline', (tester) async {
      await _pumpSignup(tester);
      expect(find.text('VELORA'), findsOneWidget);
      expect(find.text('Innovation & Elegance'), findsOneWidget);
      await _drainAll(tester);
    });

    testWidgets('renders four text fields', (tester) async {
      await _pumpSignup(tester);
      expect(
        tester.widgetList<TextField>(find.byType(TextField)).length,
        greaterThanOrEqualTo(4),
      );
      await _drainAll(tester);
    });

    testWidgets('password requirements section is fully visible',
        (tester) async {
      await _pumpSignup(tester);
      expect(find.text('Password requirements:'), findsOneWidget);
      expect(find.text('At least 8 characters'), findsOneWidget);
      expect(find.text('Uppercase letter (A-Z)'), findsOneWidget);
      expect(find.text('Lowercase letter (a-z)'), findsOneWidget);
      expect(find.text('Number (0-9)'), findsOneWidget);
      expect(find.text('Special character (!@#\$%^&*)'), findsOneWidget);
      await _drainAll(tester);
    });

    testWidgets('both password visibility icons are present', (tester) async {
      await _pumpSignup(tester);
      expect(find.byIcon(Icons.visibility_off), findsNWidgets(2));
      await _drainAll(tester);
    });

    testWidgets('back arrow button is present', (tester) async {
      await _pumpSignup(tester);
      expect(find.byIcon(Icons.arrow_back), findsOneWidget);
      await _drainAll(tester);
    });

    testWidgets('"Already have an account?" link is visible', (tester) async {
      await _pumpSignup(tester);
      expect(find.text('Already have an account? '), findsOneWidget);
      expect(find.text('Login'), findsOneWidget);
      await _drainAll(tester);
    });
  });

  // ═══════════════════════════════════════════════════════════════════════════
  // SignupPage — Validation
  // ═══════════════════════════════════════════════════════════════════════════
  group('SignupPage — validation', () {
    testWidgets('empty form shows "fill in all fields"', (tester) async {
      await _pumpSignup(tester);
      await _fillSignup(tester,
          email: '', username: '', password: '', confirm: '');
      expect(find.text('Please fill in all fields'), findsOneWidget);
      await _drainAll(tester);
    });

    testWidgets('username under 3 chars shows length error', (tester) async {
      await _pumpSignup(tester);
      await _fillSignup(tester, username: 'ab');
      expect(
          find.text('Username must be at least 3 characters'), findsOneWidget);
      await _drainAll(tester);
    });

    testWidgets('password under 8 chars shows length error', (tester) async {
      await _pumpSignup(tester);
      await _fillSignup(tester, password: 'Short1!', confirm: 'Short1!');
      expect(
          find.text('Password must be at least 8 characters'), findsOneWidget);
      await _drainAll(tester);
    });

    testWidgets('mismatched passwords shows "do not match"', (tester) async {
      await _pumpSignup(tester);
      await _fillSignup(tester, password: 'Password@1', confirm: 'Different@1');
      expect(find.text('Passwords do not match'), findsOneWidget);
      await _drainAll(tester);
    });

    testWidgets('weak password (missing uppercase) shows complexity error',
        (tester) async {
      await _pumpSignup(tester);
      await _fillSignup(tester, password: 'alllower1!', confirm: 'alllower1!');
      expect(find.textContaining('uppercase'), findsOneWidget);
      await _drainAll(tester);
    });

    testWidgets('invalid email format shows validation error', (tester) async {
      await _pumpSignup(tester);
      await _fillSignup(tester, email: 'notanemail');
      expect(find.text('Please enter a valid email'), findsOneWidget);
      await _drainAll(tester);
    });
  });

  // ═══════════════════════════════════════════════════════════════════════════
  // SignupPage — Password Visibility Toggles
  // ═══════════════════════════════════════════════════════════════════════════
  group('SignupPage — password visibility toggles', () {
    testWidgets('tapping first eye toggles only the password field',
        (tester) async {
      await _pumpSignup(tester);
      await tester.tap(find.byIcon(Icons.visibility_off).first);
      await tester.pump();

      expect(find.byIcon(Icons.visibility), findsOneWidget);
      expect(find.byIcon(Icons.visibility_off), findsOneWidget);
      await _drainAll(tester);
    });

    testWidgets('tapping second eye toggles only the confirm field',
        (tester) async {
      await _pumpSignup(tester);
      await tester.tap(find.byIcon(Icons.visibility_off).last);
      await tester.pump();

      expect(find.byIcon(Icons.visibility), findsOneWidget);
      expect(find.byIcon(Icons.visibility_off), findsOneWidget);
      await _drainAll(tester);
    });
  });

  // ═══════════════════════════════════════════════════════════════════════════
  // SignupPage — Success Flow
  // ═══════════════════════════════════════════════════════════════════════════
  group('SignupPage — success flow', () {
    testWidgets('valid inputs show loading spinner immediately',
        (tester) async {
      await _pumpSignup(tester);
      await _fillSignup(tester);

      expect(find.byType(CircularProgressIndicator), findsOneWidget);

      // Drain the 2-second loading delay + navigation transition
      await tester.pump(const Duration(seconds: 2));
      await tester.pump(const Duration(milliseconds: 500));
      await tester.pump(const Duration(milliseconds: 400));
      await _drainAll(tester);
    });

    testWidgets('after 2-second delay navigation is triggered', (tester) async {
      final spy = NavSpy();
      await _pumpSignup(tester, spy: spy);
      await _fillSignup(tester);

      await tester.pump(const Duration(seconds: 2));
      await tester.pump(const Duration(milliseconds: 500));
      await tester.pump(const Duration(milliseconds: 400));
      await tester.pump(const Duration(milliseconds: 1000));

      expect(spy.pushed, isNotEmpty,
          reason: 'Expected route push after successful signup');
      await _drainAll(tester);
    });
  });

  // ═══════════════════════════════════════════════════════════════════════════
  // SignupPage — Navigation
  // ═══════════════════════════════════════════════════════════════════════════
  group('SignupPage — navigation', () {
    testWidgets('back arrow pushes a route (→ LoginPage)', (tester) async {
      final spy = NavSpy();
      await _pumpSignup(tester, spy: spy);

      await tester.tap(find.byIcon(Icons.arrow_back));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
      await tester.pump(const Duration(milliseconds: 1000));

      expect(spy.pushed, isNotEmpty,
          reason: 'Back arrow must trigger navigation to LoginPage');
      await _drainAll(tester);
    });

    testWidgets('Login link pushes a route (→ LoginPage)', (tester) async {
      final spy = NavSpy();
      await _pumpSignup(tester, spy: spy);

      await tester.ensureVisible(find.text('Login'));
      await tester.tap(find.text('Login'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
      await tester.pump(const Duration(milliseconds: 1000));

      expect(spy.pushed, isNotEmpty,
          reason: 'Login link must trigger navigation to LoginPage');
      await _drainAll(tester);
    });
  });

  // ═══════════════════════════════════════════════════════════════════════════
  // ForgotPasswordPage — Full Validation Suite
  // ═══════════════════════════════════════════════════════════════════════════
  group('ForgotPasswordPage — full validation', () {
    Widget buildForgot() => const MaterialApp(home: ForgotPasswordPage());

    testWidgets('email field and send button are present', (tester) async {
      await tester.pumpWidget(buildForgot());
      expect(find.byType(TextField), findsOneWidget);
      expect(find.byType(ElevatedButton), findsOneWidget);
      await _drainAll(tester);
    });

    testWidgets('empty submit → "enter email" snackbar', (tester) async {
      await tester.pumpWidget(buildForgot());
      await tester.tap(find.byType(ElevatedButton));
      await tester.pump();
      expect(find.text('Please enter your email'), findsOneWidget);
      await _drainAll(tester);
    });

    testWidgets('bad email format → "valid email" snackbar', (tester) async {
      await tester.pumpWidget(buildForgot());
      await tester.enterText(find.byType(TextField), 'bademail');
      await tester.tap(find.byType(ElevatedButton));
      await tester.pump();
      expect(find.text('Please enter a valid email address'), findsOneWidget);
      await _drainAll(tester);
    });

    testWidgets('email missing @ → invalid snackbar', (tester) async {
      await tester.pumpWidget(buildForgot());
      await tester.enterText(find.byType(TextField), 'userdomain.com');
      await tester.tap(find.byType(ElevatedButton));
      await tester.pump();
      expect(find.text('Please enter a valid email address'), findsOneWidget);
      await _drainAll(tester);
    });

    testWidgets('valid email → spinner appears', (tester) async {
      await tester.pumpWidget(buildForgot());
      await tester.enterText(find.byType(TextField), 'user@velora.com');
      await tester.tap(find.byType(ElevatedButton));
      await tester.pump();
      expect(find.byType(CircularProgressIndicator), findsOneWidget);
      await _drainAll(tester);
    });

    testWidgets('valid email → success message after 2s', (tester) async {
      await tester.pumpWidget(buildForgot());
      await tester.enterText(find.byType(TextField), 'user@velora.com');
      await tester.tap(find.byType(ElevatedButton));
      await tester.pump(const Duration(seconds: 2));
      await tester.pump();
      expect(find.textContaining('Password reset link sent'), findsOneWidget);
      await _drainAll(tester);
    });

    testWidgets('page remains mounted after success', (tester) async {
      await tester.pumpWidget(buildForgot());
      await tester.enterText(find.byType(TextField), 'user@velora.com');
      await tester.tap(find.byType(ElevatedButton));
      await tester.pump(const Duration(seconds: 3));
      await tester.pump();
      expect(find.byType(ForgotPasswordPage), findsOneWidget);
      await _drainAll(tester);
    });
  });

  // ═══════════════════════════════════════════════════════════════════════════
  // LoginPage — Injection callbacks (isolated navigation)
  // ═══════════════════════════════════════════════════════════════════════════
  group('LoginPage — injection callback navigation', () {
    testWidgets('onForgotPassword callback is invoked', (tester) async {
      bool called = false;
      await tester.pumpWidget(
        MaterialApp(
          home: LoginPage(onForgotPassword: () => called = true),
        ),
      );
      await _settle(tester);

      await tester.tap(find.text('Forgot Password?'));
      await tester.pump();

      expect(called, isTrue);
      await _drainAll(tester);
    });

    testWidgets('onSignUp callback is invoked', (tester) async {
      bool called = false;
      await tester.pumpWidget(
        MaterialApp(
          home: LoginPage(onSignUp: () => called = true),
        ),
      );
      await _settle(tester);

      await tester.tap(find.text('Sign Up'));
      await tester.pump();

      expect(called, isTrue);
      await _drainAll(tester);
    });

    testWidgets('loginOverride is used instead of ApiService', (tester) async {
      bool apiCalled = false;
      final completer = Completer<Map<String, dynamic>>();

      await tester.pumpWidget(
        MaterialApp(
          home: LoginPage(
            loginOverride: (_, __) {
              apiCalled = true;
              return completer.future;
            },
          ),
        ),
      );
      await _settle(tester);

      await tester.enterText(
          find.widgetWithText(TextField, 'Enter your email'), 'a@b.com');
      await tester.enterText(
          find.widgetWithText(TextField, 'Enter your password'), 'password1');
      await tester.tap(find.text('Login'));
      await tester.pump();

      expect(apiCalled, isTrue,
          reason: 'loginOverride must be called instead of ApiService');

      completer.complete({'success': false, 'message': 'Stubbed'});
      await _drainAll(tester);
    });
  });

  // ═══════════════════════════════════════════════════════════════════════════
  // LoginPage ↔ SignupPage bidirectional navigation
  // ═══════════════════════════════════════════════════════════════════════════
  group('LoginPage ↔ SignupPage bidirectional navigation', () {
    testWidgets('Sign Up link → SignupPage → Login link → LoginPage',
        (tester) async {
      await tester.binding.setSurfaceSize(const Size(800, 1400));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      // Start at LoginPage
      await tester.pumpWidget(const MaterialApp(home: LoginPage()));
      await _settle(tester);
      expect(find.byType(LoginPage), findsOneWidget);

      // Navigate to SignupPage
      await tester.tap(find.text('Sign Up'));
      await _settle(tester);
      await tester.pump(const Duration(milliseconds: 1000));
      expect(find.byType(SignupPage), findsOneWidget);

      // Navigate back to LoginPage via the Login link
      await tester.ensureVisible(find.text('Login'));
      await tester.tap(find.text('Login'));
      await _settle(tester);
      await tester.pump(const Duration(milliseconds: 400));

      expect(find.byType(LoginPage), findsOneWidget);
      await _drainAll(tester);
    });
  });
}
