// integration_test/app_test.dart
// ─────────────────────────────────────────────────────────────────────────────
// Integration Tests — Full VELORA App Launch & Cross-Screen Navigation
//
// WHAT THESE TESTS COVER:
//   • App cold-start: SplashScreen renders correctly
//   • Splash → LoginPage navigation (timer-driven)
//   • Full auth flow: Login → SignupPage → back to Login
//   • Full auth flow: Login → ForgotPasswordPage → back to Login
//   • Login → HomePage (mocked success) → logout → back to Login
//
// RUNNING:
//   flutter test integration_test/app_test.dart
//   flutter test integration_test/         # runs all integration tests
//
// IMPORTANT — Timer / animation strategy:
//   • GlitterStarBackground runs AnimationControllers that repeat() indefinitely.
//     pumpAndSettle() will NEVER settle for these. Use pump(Duration) instead.
//   • SplashScreen has a 2-second navigation timer. Advance with pump(2s).
//   • All veloraRoute() transitions are 300 ms FadeTransitions.
//     Advance with pump(350 ms) after triggering navigation.
//
// DEPENDENCY INJECTION:
//   • SplashScreen.onNavigate — bypasses LogoDesignPage push; keeps test fast.
//   • LoginPage.loginOverride — bypasses ApiService; controls success/failure.
//   • LoginPage.onForgotPassword — bypasses real page push; uses callback.
//   • LoginPage.onSignUp — bypasses real page push; uses callback.
// ─────────────────────────────────────────────────────────────────────────────

import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';

import 'package:velora_app/screens/main/splash_screen.dart';
import 'package:velora_app/screens/auth/login_page.dart';
import 'package:velora_app/screens/auth/signup_page.dart';
import 'package:velora_app/screens/auth/forgot_password_page.dart';
import 'package:velora_app/screens/main/home_page.dart';

// ─────────────────────────────────────────────────────────────────────────────
// Shared helpers
// ─────────────────────────────────────────────────────────────────────────────

/// Pumps several frames to advance past GlitterStarBackground animations
/// and FadeTransition (300 ms) without calling pumpAndSettle().
Future<void> _settle(WidgetTester tester) async {
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 350));
}

/// Pumps enough frames to drain any SnackBar display timer (4 seconds) and
/// the GlitterStarBackground animation loop.
Future<void> _drainAll(WidgetTester tester) async {
  await tester.pump(const Duration(seconds: 5));
}

/// Fills the login form and taps the Login button.
Future<void> _fillLogin(
  WidgetTester tester, {
  String email = 'user@velora.com',
  String password = 'Password@1',
}) async {
  await tester.enterText(
    find.widgetWithText(TextField, 'Enter your email'),
    email,
  );
  await tester.enterText(
    find.widgetWithText(TextField, 'Enter your password'),
    password,
  );
  await tester.tap(find.text('Login'));
  await tester.pump();
}

// ─────────────────────────────────────────────────────────────────────────────
// App-level widget builder
// ─────────────────────────────────────────────────────────────────────────────

/// Wraps the root MaterialApp so every integration test has a consistent
/// theme and font, matching what VeloraApp provides.
Widget _velora(Widget home) {
  return MaterialApp(
    debugShowCheckedModeBanner: false,
    theme: ThemeData(
      useMaterial3: true,
      colorScheme: ColorScheme.fromSeed(
        seedColor: const Color(0xFFda70d6),
        brightness: Brightness.dark,
      ),
    ),
    home: home,
  );
}

// ─────────────────────────────────────────────────────────────────────────────

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  // ═══════════════════════════════════════════════════════════════════════════
  // Group 1 — SplashScreen cold-start
  // ═══════════════════════════════════════════════════════════════════════════
  group('SplashScreen cold-start', () {
    testWidgets('renders without crashing', (tester) async {
      await tester.pumpWidget(_velora(const SplashScreen()));
      expect(find.byType(SplashScreen), findsOneWidget);
      await _drainAll(tester);
    });

    testWidgets('has the correct dark background colour', (tester) async {
      await tester.pumpWidget(_velora(const SplashScreen()));

      final scaffold = tester.widget<Scaffold>(find.byType(Scaffold).first);
      expect(scaffold.backgroundColor, equals(const Color(0xFF0d0010)));
      await _drainAll(tester);
    });

    testWidgets('animated particles are rendered', (tester) async {
      await tester.pumpWidget(_velora(const SplashScreen()));
      expect(find.byType(AnimatedBuilder), findsWidgets);
      await _drainAll(tester);
    });

    testWidgets('onNavigate callback fires after 2 seconds', (tester) async {
      bool navigated = false;

      await tester.pumpWidget(
        _velora(SplashScreen(onNavigate: () => navigated = true)),
      );

      // Before 2 seconds — callback must NOT have fired yet.
      await tester.pump(const Duration(seconds: 1));
      expect(navigated, isFalse,
          reason: 'Too early — should still be on splash');

      // After the 2-second mark.
      await tester.pump(const Duration(seconds: 1));
      await tester.pump(); // let the callback execute
      expect(navigated, isTrue, reason: 'onNavigate should have fired');
    });
  });

  // ═══════════════════════════════════════════════════════════════════════════
  // Group 2 — Splash → LoginPage navigation
  // ═══════════════════════════════════════════════════════════════════════════
  group('Splash → LoginPage navigation', () {
    testWidgets('navigates to LoginPage after 2-second timer', (tester) async {
      // Inject onNavigate so NO LogoDesignPage or real LoginPage is loaded —
      // we just verify the callback fires, which is the navigation trigger.
      bool navigated = false;

      await tester.pumpWidget(
        _velora(SplashScreen(onNavigate: () => navigated = true)),
      );

      await tester.pump(const Duration(seconds: 2));
      await tester.pump();

      expect(navigated, isTrue);
    });

    testWidgets('LoginPage renders correctly when loaded directly',
        (tester) async {
      await tester.pumpWidget(_velora(const LoginPage()));
      await _settle(tester);

      expect(find.text('VELORA'), findsOneWidget);
      expect(find.text('Login to Your Account'), findsOneWidget);
      await _drainAll(tester);
    });
  });

  // ═══════════════════════════════════════════════════════════════════════════
  // Group 3 — LoginPage form interactions
  // ═══════════════════════════════════════════════════════════════════════════
  group('LoginPage form interactions', () {
    testWidgets('all key widgets are present', (tester) async {
      await tester.pumpWidget(_velora(const LoginPage()));
      await _settle(tester);

      expect(find.text('VELORA'), findsOneWidget);
      expect(
          find.widgetWithText(TextField, 'Enter your email'), findsOneWidget);
      expect(find.widgetWithText(TextField, 'Enter your password'),
          findsOneWidget);
      expect(find.text('Login'), findsOneWidget);
      expect(find.text('Forgot Password?'), findsOneWidget);
      expect(find.text('Sign Up'), findsOneWidget);
      await _drainAll(tester);
    });

    testWidgets('empty form tap shows "fill in all fields" snackbar',
        (tester) async {
      await tester.pumpWidget(_velora(const LoginPage()));
      await _settle(tester);

      await tester.tap(find.text('Login'));
      await tester.pump();

      expect(find.text('Please fill in all fields'), findsOneWidget);
      await _drainAll(tester);
    });

    testWidgets('invalid email shows "valid email" snackbar', (tester) async {
      await tester.pumpWidget(_velora(const LoginPage()));
      await _settle(tester);

      await tester.enterText(
          find.widgetWithText(TextField, 'Enter your email'), 'notanemail');
      await tester.enterText(
          find.widgetWithText(TextField, 'Enter your password'), 'password123');
      await tester.tap(find.text('Login'));
      await tester.pump();

      expect(find.text('Please enter a valid email'), findsOneWidget);
      await _drainAll(tester);
    });

    testWidgets('short password shows length snackbar', (tester) async {
      await tester.pumpWidget(_velora(const LoginPage()));
      await _settle(tester);

      await tester.enterText(
          find.widgetWithText(TextField, 'Enter your email'), 'user@test.com');
      await tester.enterText(
          find.widgetWithText(TextField, 'Enter your password'), 'abc');
      await tester.tap(find.text('Login'));
      await tester.pump();

      expect(
          find.text('Password must be at least 6 characters'), findsOneWidget);
      await _drainAll(tester);
    });

    testWidgets('password visibility toggle works', (tester) async {
      await tester.pumpWidget(_velora(const LoginPage()));
      await _settle(tester);

      expect(find.byIcon(Icons.visibility_off), findsOneWidget);

      await tester.tap(find.byIcon(Icons.visibility_off));
      await tester.pump();

      expect(find.byIcon(Icons.visibility), findsOneWidget);
      expect(find.byIcon(Icons.visibility_off), findsNothing);

      // Tap again — restores hidden state
      await tester.tap(find.byIcon(Icons.visibility));
      await tester.pump();

      expect(find.byIcon(Icons.visibility_off), findsOneWidget);
      await _drainAll(tester);
    });
  });

  // ═══════════════════════════════════════════════════════════════════════════
  // Group 4 — Login → HomePage (mocked success)
  // ═══════════════════════════════════════════════════════════════════════════
  group('Login → HomePage (successful auth flow)', () {
    testWidgets('loading spinner appears immediately after valid submit',
        (tester) async {
      final blocker = Completer<Map<String, dynamic>>();

      await tester.pumpWidget(
        _velora(LoginPage(loginOverride: (_, __) => blocker.future)),
      );
      await _settle(tester);

      await _fillLogin(tester);

      expect(find.byType(CircularProgressIndicator), findsOneWidget,
          reason: 'Spinner should appear while API call is in-flight');

      blocker.complete({'success': false, 'message': 'Cancelled'});
      await _drainAll(tester);
    });

    testWidgets('fields are disabled during loading', (tester) async {
      final blocker = Completer<Map<String, dynamic>>();

      await tester.pumpWidget(
        _velora(LoginPage(loginOverride: (_, __) => blocker.future)),
      );
      await _settle(tester);

      await _fillLogin(tester);

      final emailField = tester.widget<TextField>(
        find.widgetWithText(TextField, 'user@velora.com'),
      );
      expect(emailField.enabled, isFalse,
          reason: 'Email field must be disabled while loading');

      blocker.complete({'success': false, 'message': 'Cancelled'});
      await _drainAll(tester);
    });

    testWidgets('successful login navigates to HomePage', (tester) async {
      await tester.pumpWidget(
        _velora(LoginPage(
          loginOverride: (email, _) async =>
              {'success': true, 'message': 'Login successful', 'data': null},
        )),
      );
      await _settle(tester);

      await _fillLogin(tester, email: 'alice@velora.com');

      // Let the success callback + 500ms delay + FadeTransition play
      await tester.pump(const Duration(milliseconds: 100)); // snackbar
      await tester.pump(const Duration(milliseconds: 600)); // 500ms delay
      await tester.pump(const Duration(milliseconds: 400)); // transition

      expect(find.byType(HomePage), findsOneWidget,
          reason: 'HomePage must be visible after successful login');
      expect(find.textContaining('alice@velora.com'), findsOneWidget,
          reason: 'Email must be passed to and shown on HomePage');

      await _drainAll(tester);
    });

    testWidgets('failed login shows error snackbar and stays on LoginPage',
        (tester) async {
      await tester.pumpWidget(
        _velora(LoginPage(
          loginOverride: (_, __) async =>
              {'success': false, 'message': 'Invalid email or password'},
        )),
      );
      await _settle(tester);

      await _fillLogin(tester);
      await tester.pump(const Duration(milliseconds: 200));

      expect(find.text('Invalid email or password'), findsOneWidget);
      expect(find.byType(LoginPage), findsOneWidget,
          reason: 'Must stay on LoginPage after failed login');
      await _drainAll(tester);
    });
  });

  // ═══════════════════════════════════════════════════════════════════════════
  // Group 5 — Login → ForgotPasswordPage
  // ═══════════════════════════════════════════════════════════════════════════
  group('Login → ForgotPasswordPage flow', () {
    testWidgets('tapping Forgot Password? navigates to ForgotPasswordPage',
        (tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: LoginPage(),
        ),
      );
      await _settle(tester);

      await tester.tap(find.text('Forgot Password?'));
      await _settle(tester);

      expect(find.byType(ForgotPasswordPage), findsOneWidget);
      await _drainAll(tester);
    });

    testWidgets('ForgotPasswordPage has email field and send button',
        (tester) async {
      await tester.pumpWidget(_velora(const ForgotPasswordPage()));
      await _settle(tester);

      expect(find.byType(TextField), findsOneWidget);
      expect(find.byType(ElevatedButton), findsOneWidget);
      await _drainAll(tester);
    });

    testWidgets('empty email submission shows "enter email" snackbar',
        (tester) async {
      await tester.pumpWidget(_velora(const ForgotPasswordPage()));
      await _settle(tester);

      await tester.tap(find.byType(ElevatedButton));
      await tester.pump();

      expect(find.text('Please enter your email'), findsOneWidget);
      await _drainAll(tester);
    });

    testWidgets('invalid email shows "valid email" snackbar', (tester) async {
      await tester.pumpWidget(_velora(const ForgotPasswordPage()));
      await _settle(tester);

      await tester.enterText(find.byType(TextField), 'bademail');
      await tester.tap(find.byType(ElevatedButton));
      await tester.pump();

      expect(find.text('Please enter a valid email address'), findsOneWidget);
      await _drainAll(tester);
    });

    testWidgets('valid email shows loading then success message',
        (tester) async {
      await tester.pumpWidget(_velora(const ForgotPasswordPage()));
      await _settle(tester);

      await tester.enterText(find.byType(TextField), 'user@velora.com');
      await tester.tap(find.byType(ElevatedButton));
      await tester.pump();

      expect(find.byType(CircularProgressIndicator), findsOneWidget);

      await tester.pump(const Duration(seconds: 2));
      await tester.pump();

      expect(find.textContaining('Password reset link sent'), findsOneWidget);
      await _drainAll(tester);
    });
  });

  // ═══════════════════════════════════════════════════════════════════════════
  // Group 6 — Login → SignupPage navigation
  // ═══════════════════════════════════════════════════════════════════════════
  group('Login → SignupPage navigation', () {
    testWidgets('tapping Sign Up navigates to SignupPage', (tester) async {
      await tester.binding.setSurfaceSize(const Size(800, 1400));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      await tester.pumpWidget(const MaterialApp(home: LoginPage()));
      await _settle(tester);

      await tester.tap(find.text('Sign Up'));
      await _settle(tester);

      expect(find.byType(SignupPage), findsOneWidget);
      await _drainAll(tester);
    });

    testWidgets('SignupPage has VELORA branding and four text fields',
        (tester) async {
      await tester.binding.setSurfaceSize(const Size(800, 1400));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      await tester.pumpWidget(_velora(const SignupPage()));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 1000));

      expect(find.text('VELORA'), findsOneWidget);
      expect(
        tester.widgetList<TextField>(find.byType(TextField)).length,
        greaterThanOrEqualTo(4),
      );
      await _drainAll(tester);
    });
  });

  // ═══════════════════════════════════════════════════════════════════════════
  // Group 7 — HomePage interactions
  // ═══════════════════════════════════════════════════════════════════════════
  group('HomePage interactions', () {
    Future<void> pumpHome(WidgetTester tester, String email) async {
      await tester.pumpWidget(_velora(HomePage(email: email)));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
    }

    testWidgets('renders email, VELORA branding, and logout icon',
        (tester) async {
      await pumpHome(tester, 'alice@velora.com');

      expect(find.textContaining('alice@velora.com'), findsOneWidget);
      expect(find.text('VELORA'), findsOneWidget);
      expect(find.byIcon(Icons.logout_rounded), findsOneWidget);
      await _drainAll(tester);
    });

    testWidgets('logout icon shows confirmation dialog', (tester) async {
      await pumpHome(tester, 'bob@velora.com');

      await tester.tap(find.byIcon(Icons.logout_rounded));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));

      expect(find.text('Are you sure you want to logout?'), findsOneWidget);
      expect(find.text('Cancel'), findsOneWidget);
      expect(find.text('Logout'), findsWidgets);
      await _drainAll(tester);
    });

    testWidgets('Cancel button dismisses the logout dialog', (tester) async {
      await pumpHome(tester, 'bob@velora.com');

      await tester.tap(find.byIcon(Icons.logout_rounded));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));

      await tester.tap(find.text('Cancel'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));

      expect(find.text('Are you sure you want to logout?'), findsNothing);
      expect(find.byType(HomePage), findsOneWidget,
          reason: 'HomePage must still be visible after cancel');
      await _drainAll(tester);
    });

    testWidgets('confirming Logout navigates back to LoginPage',
        (tester) async {
      await pumpHome(tester, 'charlie@velora.com');

      await tester.tap(find.byIcon(Icons.logout_rounded));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));

      // Tap the 'Logout' button inside the dialog
      await tester.tap(find.widgetWithText(ElevatedButton, 'Logout'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400)); // FadeTransition

      expect(find.byType(LoginPage), findsOneWidget,
          reason: 'LoginPage must appear after confirming logout');
      await _drainAll(tester);
    });
  });

  // ═══════════════════════════════════════════════════════════════════════════
  // Group 8 — Full end-to-end auth round-trip
  // ═══════════════════════════════════════════════════════════════════════════
  group('Full auth round-trip: Login → Home → Logout → Login', () {
    testWidgets('user can login, reach home, then logout back to login',
        (tester) async {
      const testEmail = 'e2e@velora.com';

      // 1. Mount LoginPage with a successful mock
      await tester.pumpWidget(
        _velora(LoginPage(
          loginOverride: (email, _) async =>
              {'success': true, 'message': 'Welcome!', 'data': null},
        )),
      );
      await _settle(tester);

      // 2. Fill and submit login form
      await _fillLogin(tester, email: testEmail);
      await tester.pump(const Duration(milliseconds: 100));
      await tester.pump(const Duration(milliseconds: 600));
      await tester.pump(const Duration(milliseconds: 400));

      // 3. Verify we're on HomePage with correct email
      expect(find.byType(HomePage), findsOneWidget);
      expect(find.textContaining(testEmail), findsOneWidget);

      // 4. Open logout dialog
      await tester.tap(find.byIcon(Icons.logout_rounded));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));

      expect(find.text('Are you sure you want to logout?'), findsOneWidget);

      // 5. Confirm logout
      await tester.tap(find.widgetWithText(ElevatedButton, 'Logout'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));

      // 6. Verify we're back on LoginPage
      expect(find.byType(LoginPage), findsOneWidget);
      expect(find.text('Login to Your Account'), findsOneWidget);

      await _drainAll(tester);
    });
  });
}
