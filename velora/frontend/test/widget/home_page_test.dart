import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:velora_app/screens/main/home_page.dart';

void main() {
  Future<void> pumpHomePage(WidgetTester tester, String email) async {
    await tester.pumpWidget(
      MaterialApp(home: HomePage(email: email)),
    );
    // ✅ Fixed pump — no pumpAndSettle (repeat() never settles)
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
  }

  group('HomePage renders correctly', () {
    testWidgets('email is displayed on screen', (WidgetTester tester) async {
      addTearDown(tester.view.resetPhysicalSize);

      await pumpHomePage(tester, 'alice@velora.com');

      expect(find.textContaining('alice@velora.com'), findsOneWidget);
    });

    testWidgets('VELORA branding is visible', (WidgetTester tester) async {
      addTearDown(tester.view.resetPhysicalSize);

      await pumpHomePage(tester, 'test@velora.com');

      expect(find.text('VELORA'), findsOneWidget);
    });

    testWidgets('logout icon is present', (WidgetTester tester) async {
      addTearDown(tester.view.resetPhysicalSize);

      await pumpHomePage(tester, 'test@velora.com');

      expect(find.byIcon(Icons.logout_rounded), findsOneWidget);
    });
  });

  group('HomePage logout flow', () {
    testWidgets('tapping logout shows confirmation dialog',
        (WidgetTester tester) async {
      addTearDown(tester.view.resetPhysicalSize);

      await pumpHomePage(tester, 'test@velora.com');

      await tester.tap(find.byIcon(Icons.logout_rounded));
      // ✅ Fixed pump instead of pumpAndSettle
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));

      expect(find.text('Are you sure you want to logout?'), findsOneWidget);
    });

    testWidgets('cancel button dismisses dialog', (WidgetTester tester) async {
      addTearDown(tester.view.resetPhysicalSize);

      await pumpHomePage(tester, 'test@velora.com');

      await tester.tap(find.byIcon(Icons.logout_rounded));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));

      await tester.tap(find.text('Cancel'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));

      expect(find.text('Are you sure you want to logout?'), findsNothing);
    });

    testWidgets('logout button exists in dialog', (WidgetTester tester) async {
      addTearDown(tester.view.resetPhysicalSize);

      await pumpHomePage(tester, 'test@velora.com');

      await tester.tap(find.byIcon(Icons.logout_rounded));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));

      expect(find.text('Logout'), findsWidgets);
    });
  });

  group('HomePage voice screen buttons', () {
    testWidgets('voice-related buttons are present',
        (WidgetTester tester) async {
      addTearDown(tester.view.resetPhysicalSize);

      await pumpHomePage(tester, 'test@velora.com');

      expect(find.byType(GestureDetector), findsWidgets);
    });
  });
}
