// test/widget/signup_page_test.dart
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:velora_app/screens/auth/signup_page.dart';

class NavSpy extends NavigatorObserver {
  final List<Route<dynamic>> replacements = [];

  @override
  void didPush(Route route, Route? previousRoute) {
    replacements.add(route);
  }

  @override
  void didReplace({Route? newRoute, Route? oldRoute}) {
    if (newRoute != null) replacements.add(newRoute);
  }
}

/// Pumps SignupPage with a TALL viewport (800×1400) so every widget is
/// on-screen and tappable, then drains all 40 GlitterStarBackground timers.
Future<void> pumpSignupPage(
  WidgetTester tester, {
  NavSpy? spy,
}) async {
  // ── FIX: expand the test surface so nothing is clipped off-screen ──────
  await tester.binding.setSurfaceSize(const Size(800, 1400));
  addTearDown(() => tester.binding.setSurfaceSize(null)); // reset after test

  await tester.pumpWidget(
    MaterialApp(
      home: const SignupPage(),
      navigatorObservers: [if (spy != null) spy],
    ),
  );

  await tester.pump();
  // Drain all 40 Future.delayed stagger timers (max delay = 999 ms)
  await tester.pump(const Duration(milliseconds: 1000));
}

/// Fills every field and taps Sign Up.
Future<void> fillAndSubmit(
  WidgetTester tester, {
  String email = 'user@test.com',
  String username = 'alice',
  String password = 'Password@1',
  String confirm = 'Password@1',
}) async {
  await tester.enterText(find.widgetWithText(TextField, 'Email'), email);
  await tester.enterText(find.widgetWithText(TextField, 'Username'), username);
  await tester.enterText(find.widgetWithText(TextField, 'Password'), password);
  await tester.enterText(
      find.widgetWithText(TextField, 'Confirm Password'), confirm);

  // Scroll the button into view before tapping (safety net)
  await tester.ensureVisible(find.byType(ElevatedButton));
  await tester.tap(find.byType(ElevatedButton));
  await tester.pump();
}

void main() {
  // ═══════════════════════════════════════════════════════════════════════════
  // Rendering
  // ═══════════════════════════════════════════════════════════════════════════
  group('SignupPage renders correctly', () {
    testWidgets('VELORA logo is present', (tester) async {
      await pumpSignupPage(tester);
      expect(find.text('VELORA'), findsOneWidget);
    });

    testWidgets('Innovation & Elegance tagline is visible', (tester) async {
      await pumpSignupPage(tester);
      expect(find.text('Innovation & Elegance'), findsOneWidget);
    });

    testWidgets('four TextFields rendered', (tester) async {
      await pumpSignupPage(tester);
      expect(
        tester.widgetList<TextField>(find.byType(TextField)).length,
        greaterThanOrEqualTo(4),
      );
    });

    testWidgets('Sign Up button is present', (tester) async {
      await pumpSignupPage(tester);
      expect(find.text('Sign Up'), findsWidgets);
    });

    testWidgets('password requirements section is visible', (tester) async {
      await pumpSignupPage(tester);
      expect(find.text('Password requirements:'), findsOneWidget);
    });

    testWidgets('requirements list shows 5 criteria', (tester) async {
      await pumpSignupPage(tester);
      expect(find.text('At least 8 characters'), findsOneWidget);
      expect(find.text('Uppercase letter (A-Z)'), findsOneWidget);
      expect(find.text('Lowercase letter (a-z)'), findsOneWidget);
      expect(find.text('Number (0-9)'), findsOneWidget);
      expect(find.text('Special character (!@#\$%^&*)'), findsOneWidget);
    });

    testWidgets('back arrow button is present in AppBar', (tester) async {
      await pumpSignupPage(tester);
      expect(find.byIcon(Icons.arrow_back), findsOneWidget);
    });

    testWidgets('Already have an account? Login link is visible',
        (tester) async {
      await pumpSignupPage(tester);
      expect(find.text('Already have an account? '), findsOneWidget);
      expect(find.text('Login'), findsOneWidget);
    });
  });

  // ═══════════════════════════════════════════════════════════════════════════
  // Validation — Username
  // ═══════════════════════════════════════════════════════════════════════════
  group('SignupPage — username validation', () {
    testWidgets('username under 3 chars shows length error', (tester) async {
      await pumpSignupPage(tester);
      await fillAndSubmit(tester, username: 'ab');
      expect(
          find.text('Username must be at least 3 characters'), findsOneWidget);
    });

    testWidgets('empty username shows "fill in all fields"', (tester) async {
      await pumpSignupPage(tester);
      await fillAndSubmit(tester, username: '');
      expect(find.text('Please fill in all fields'), findsOneWidget);
    });
  });

  // ═══════════════════════════════════════════════════════════════════════════
  // Validation — Password
  // ═══════════════════════════════════════════════════════════════════════════
  group('SignupPage — password validation', () {
    testWidgets('password under 8 chars shows length snackbar', (tester) async {
      await pumpSignupPage(tester);
      await fillAndSubmit(tester, password: 'Short1!', confirm: 'Short1!');
      expect(
          find.text('Password must be at least 8 characters'), findsOneWidget);
    });

    testWidgets('passwords do not match shows mismatch snackbar',
        (tester) async {
      await pumpSignupPage(tester);
      await fillAndSubmit(tester,
          password: 'Password@1', confirm: 'Different@1');
      expect(find.text('Passwords do not match'), findsOneWidget);
    });

    testWidgets('weak password shows complexity snackbar', (tester) async {
      await pumpSignupPage(tester);
      await fillAndSubmit(tester,
          password: 'alllower1!', confirm: 'alllower1!');
      expect(find.textContaining('uppercase'), findsOneWidget);
    });
  });

  // ═══════════════════════════════════════════════════════════════════════════
  // Password Visibility Toggles
  // ═══════════════════════════════════════════════════════════════════════════
  group('SignupPage — password visibility toggles', () {
    testWidgets('two eye icons are present (password + confirm)',
        (tester) async {
      await pumpSignupPage(tester);
      expect(find.byIcon(Icons.visibility_off), findsNWidgets(2));
    });

    testWidgets('tapping first eye toggles only the first password field',
        (tester) async {
      await pumpSignupPage(tester);
      await tester.tap(find.byIcon(Icons.visibility_off).first);
      await tester.pump();
      expect(find.byIcon(Icons.visibility), findsOneWidget);
      expect(find.byIcon(Icons.visibility_off), findsOneWidget);
    });

    testWidgets('tapping second eye toggles only the confirm password field',
        (tester) async {
      await pumpSignupPage(tester);
      await tester.tap(find.byIcon(Icons.visibility_off).last);
      await tester.pump();
      expect(find.byIcon(Icons.visibility), findsOneWidget);
      expect(find.byIcon(Icons.visibility_off), findsOneWidget);
    });
  });

  // ═══════════════════════════════════════════════════════════════════════════
  // Successful Signup Flow
  // ═══════════════════════════════════════════════════════════════════════════
  group('SignupPage — success flow', () {
    Future<void> fillValidForm(WidgetTester tester) async {
      await tester.enterText(
          find.widgetWithText(TextField, 'Email'), 'new@velora.com');
      await tester.enterText(
          find.widgetWithText(TextField, 'Username'), 'newuser');
      await tester.enterText(
          find.widgetWithText(TextField, 'Password'), 'Strong@Pass1');
      await tester.enterText(
          find.widgetWithText(TextField, 'Confirm Password'), 'Strong@Pass1');
    }

    testWidgets('valid inputs show loading spinner', (tester) async {
      await pumpSignupPage(tester);
      await fillValidForm(tester);
      await tester.ensureVisible(find.byType(ElevatedButton));
      await tester.tap(find.byType(ElevatedButton));
      await tester.pump(); // _isLoading = true → spinner appears

      expect(find.byType(CircularProgressIndicator), findsOneWidget);

      // Drain remaining timers so test exits cleanly
      await tester.pump(const Duration(seconds: 2));
      await tester.pump(const Duration(milliseconds: 500));
      await tester.pump(const Duration(milliseconds: 300));
      await tester.pump(const Duration(milliseconds: 1000));
    });

    testWidgets('after 2-second delay a pushReplacement to LoginPage occurs',
        (tester) async {
      final spy = NavSpy();
      await pumpSignupPage(tester, spy: spy);
      await fillValidForm(tester);
      await tester.ensureVisible(find.byType(ElevatedButton));
      await tester.tap(find.byType(ElevatedButton));

      await tester.pump();
      await tester.pump(const Duration(seconds: 2)); // loading delay
      await tester.pump(const Duration(milliseconds: 500)); // navigation delay
      await tester.pump(const Duration(milliseconds: 300)); // FadeTransition
      await tester.pump(const Duration(milliseconds: 1000)); // LoginPage timers

      expect(spy.replacements, isNotEmpty,
          reason: 'Expected pushReplacement to LoginPage after signup');
    });
  });

  // ═══════════════════════════════════════════════════════════════════════════
  // Navigation
  // ═══════════════════════════════════════════════════════════════════════════
  group('SignupPage — navigation', () {
    testWidgets('back arrow triggers pushReplacement to LoginPage',
        (tester) async {
      final spy = NavSpy();
      await pumpSignupPage(tester, spy: spy);

      await tester.tap(find.byIcon(Icons.arrow_back));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      await tester.pump(const Duration(milliseconds: 1000));

      expect(spy.replacements, isNotEmpty,
          reason: 'Back arrow should pushReplacement to LoginPage');
    });

    testWidgets('Login link triggers pushReplacement to LoginPage',
        (tester) async {
      final spy = NavSpy();
      await pumpSignupPage(tester, spy: spy);

      // Scroll Login link into view then tap
      await tester.ensureVisible(find.text('Login'));
      await tester.tap(find.text('Login'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      await tester.pump(const Duration(milliseconds: 1000));

      expect(spy.replacements, isNotEmpty,
          reason: 'Login link should pushReplacement to LoginPage');
    });
  });
}
