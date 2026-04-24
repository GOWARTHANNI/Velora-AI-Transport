// test/unit/navigation_service_test.dart
// ─────────────────────────────────────────────────────────────────────────────
// Unit Tests — lib/utils/navigation_service.dart
//
// Tests the custom navigation route builder
// Run:  flutter test test/unit/navigation_service_test.dart
// ─────────────────────────────────────────────────────────────────────────────

import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart'; // Add this import for Ticker
import 'package:flutter_test/flutter_test.dart';
import 'package:velora_app/utils/navigation_service.dart';

void main() {
  // ═══════════════════════════════════════════════════════════════════════════
  // veloraRoute Function
  // ═══════════════════════════════════════════════════════════════════════════
  group('veloraRoute', () {
    test('returns a PageRouteBuilder', () {
      final route = veloraRoute(const Placeholder());
      expect(route, isA<PageRouteBuilder>());
    });

    test('route has correct transition duration', () {
      final route = veloraRoute(const Placeholder()) as PageRouteBuilder;
      expect(
          route.transitionDuration, equals(const Duration(milliseconds: 300)));
    });

    test('route has transparent barrier color', () {
      final route = veloraRoute(const Placeholder()) as PageRouteBuilder;
      expect(route.barrierColor, equals(Colors.transparent));
    });

    testWidgets('route builds the provided page', (tester) async {
      const testWidget = Text('Test Page');
      final route = veloraRoute(testWidget) as PageRouteBuilder;

      await tester.pumpWidget(const MaterialApp(home: Scaffold()));
      final context = tester.element(find.byType(Scaffold));

      final builtPage = route.pageBuilder(
        context,
        Animation<double>.fromValueListenable(ValueNotifier(0.0)),
        Animation<double>.fromValueListenable(ValueNotifier(0.0)),
      );

      expect(builtPage, equals(testWidget));
    });

    testWidgets('route uses FadeTransition', (tester) async {
      await tester.pumpWidget(const MaterialApp(home: Scaffold()));
      final context = tester.element(find.byType(Scaffold));

      final route = veloraRoute(const Text('Test')) as PageRouteBuilder;
      final animation = AnimationController(
        vsync: const TestVSync(),
        duration: const Duration(milliseconds: 300),
      );

      final transition = route.transitionsBuilder(
        context,
        animation,
        Animation<double>.fromValueListenable(ValueNotifier(0.0)),
        const Text('Child'),
      );

      expect(transition, isA<FadeTransition>());
      animation.dispose();
    });

    testWidgets('FadeTransition uses the provided animation', (tester) async {
      await tester.pumpWidget(const MaterialApp(home: Scaffold()));
      final context = tester.element(find.byType(Scaffold));

      final route = veloraRoute(const Text('Test')) as PageRouteBuilder;
      final animation = AnimationController(
        vsync: const TestVSync(),
        duration: const Duration(milliseconds: 300),
      );

      final transition = route.transitionsBuilder(
        context,
        animation,
        Animation<double>.fromValueListenable(ValueNotifier(0.0)),
        const Text('Child'),
      ) as FadeTransition;

      expect(transition.opacity, equals(animation));
      animation.dispose();
    });

    testWidgets('FadeTransition wraps the child widget', (tester) async {
      await tester.pumpWidget(const MaterialApp(home: Scaffold()));
      final context = tester.element(find.byType(Scaffold));

      final route = veloraRoute(const Text('Test')) as PageRouteBuilder;
      const childWidget = Text('Child Widget');

      final transition = route.transitionsBuilder(
        context,
        AnimationController(
          vsync: const TestVSync(),
          duration: const Duration(milliseconds: 300),
        ),
        Animation<double>.fromValueListenable(ValueNotifier(0.0)),
        childWidget,
      ) as FadeTransition;

      expect(transition.child, equals(childWidget));
    });

    test('can create route with generic type', () {
      final route = veloraRoute<String>(const Placeholder());
      expect(route, isA<Route<String>>());
    });

    test('creates different route instances for different pages', () {
      final route1 = veloraRoute(const Text('Page 1'));
      final route2 = veloraRoute(const Text('Page 2'));

      expect(route1, isNot(equals(route2)));
    });
  });

  // ═══════════════════════════════════════════════════════════════════════════
  // Integration with Navigator
  // ═══════════════════════════════════════════════════════════════════════════
  group('veloraRoute integration', () {
    testWidgets('route can be pushed to navigator', (tester) async {
      final navigatorKey = GlobalKey<NavigatorState>();

      await tester.pumpWidget(
        MaterialApp(
          navigatorKey: navigatorKey,
          home: const Scaffold(body: Text('Home')),
        ),
      );

      navigatorKey.currentState!.push(
        veloraRoute(const Scaffold(body: Text('Second Page'))),
      );

      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));

      expect(find.text('Second Page'), findsOneWidget);
    });

    testWidgets('route transition is smooth', (tester) async {
      final navigatorKey = GlobalKey<NavigatorState>();

      await tester.pumpWidget(
        MaterialApp(
          navigatorKey: navigatorKey,
          home: const Scaffold(body: Text('Home')),
        ),
      );

      navigatorKey.currentState!.push(
        veloraRoute(const Scaffold(body: Text('Second Page'))),
      );

      // Check at start of transition
      await tester.pump();
      expect(find.text('Home'), findsOneWidget);

      // Check during transition
      await tester.pump(const Duration(milliseconds: 150));
      // Both pages might be visible during fade

      // Check after transition
      await tester.pump(const Duration(milliseconds: 200));
      expect(find.text('Second Page'), findsOneWidget);
    });
  });
}

// Helper class for animation controller testing
class TestVSync implements TickerProvider {
  const TestVSync();

  @override
  Ticker createTicker(TickerCallback onTick) {
    return Ticker(onTick);
  }
}
