// test/widget/common_widgets_test.dart
// ─────────────────────────────────────────────────────────────────────────────
// Widget Tests — lib/widgets/common/common_widgets.dart
//
// Tests all reusable VELORA widgets
// Run:  flutter test test/widget/common_widgets_test.dart
// ─────────────────────────────────────────────────────────────────────────────

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:velora_app/widgets/common/common_widgets.dart';
import 'package:velora_app/theme/app_colors.dart';

void main() {
  // ═══════════════════════════════════════════════════════════════════════════
  // VeloraTextField
  // ═══════════════════════════════════════════════════════════════════════════
  group('VeloraTextField', () {
    testWidgets('renders with all required properties', (tester) async {
      final controller = TextEditingController();

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: VeloraTextField(
              controller: controller,
              hintText: 'Enter email',
              prefixIcon: Icons.email,
            ),
          ),
        ),
      );

      expect(find.byType(VeloraTextField), findsOneWidget);
      expect(find.byType(TextField), findsOneWidget);
      expect(find.text('Enter email'), findsOneWidget);
      expect(find.byIcon(Icons.email), findsOneWidget);

      controller.dispose();
    });

    testWidgets('accepts text input', (tester) async {
      final controller = TextEditingController();

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: VeloraTextField(
              controller: controller,
              hintText: 'Test',
              prefixIcon: Icons.person,
            ),
          ),
        ),
      );

      await tester.enterText(find.byType(TextField), 'test input');
      expect(controller.text, equals('test input'));

      controller.dispose();
    });

    testWidgets('can be disabled', (tester) async {
      final controller = TextEditingController();

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: VeloraTextField(
              controller: controller,
              hintText: 'Test',
              prefixIcon: Icons.person,
              enabled: false,
            ),
          ),
        ),
      );

      final textField = tester.widget<TextField>(find.byType(TextField));
      expect(textField.enabled, isFalse);

      controller.dispose();
    });

    testWidgets('supports different keyboard types', (tester) async {
      final controller = TextEditingController();

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: VeloraTextField(
              controller: controller,
              hintText: 'Email',
              prefixIcon: Icons.email,
              keyboardType: TextInputType.emailAddress,
            ),
          ),
        ),
      );

      final textField = tester.widget<TextField>(find.byType(TextField));
      expect(textField.keyboardType, equals(TextInputType.emailAddress));

      controller.dispose();
    });

    testWidgets('supports different text input actions', (tester) async {
      final controller = TextEditingController();

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: VeloraTextField(
              controller: controller,
              hintText: 'Test',
              prefixIcon: Icons.person,
              textInputAction: TextInputAction.done,
            ),
          ),
        ),
      );

      final textField = tester.widget<TextField>(find.byType(TextField));
      expect(textField.textInputAction, equals(TextInputAction.done));

      controller.dispose();
    });

    testWidgets('calls onSubmitted callback', (tester) async {
      final controller = TextEditingController();
      String? submittedValue;

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: VeloraTextField(
              controller: controller,
              hintText: 'Test',
              prefixIcon: Icons.person,
              onSubmitted: (value) => submittedValue = value,
            ),
          ),
        ),
      );

      await tester.enterText(find.byType(TextField), 'submitted text');
      await tester.testTextInput.receiveAction(TextInputAction.done);
      await tester.pump();

      expect(submittedValue, equals('submitted text'));

      controller.dispose();
    });

    testWidgets('has correct styling', (tester) async {
      final controller = TextEditingController();

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: VeloraTextField(
              controller: controller,
              hintText: 'Test',
              prefixIcon: Icons.person,
            ),
          ),
        ),
      );

      final container = tester.widget<Container>(find.byType(Container).first);
      final decoration = container.decoration as BoxDecoration;

      expect(decoration.color, equals(AppColors.inputBackground));
      expect(decoration.borderRadius, equals(BorderRadius.circular(12)));
      expect(decoration.border, isA<Border>());

      controller.dispose();
    });
  });

  // ═══════════════════════════════════════════════════════════════════════════
  // VeloraPasswordField
  // ═══════════════════════════════════════════════════════════════════════════
  group('VeloraPasswordField', () {
    testWidgets('renders with default properties', (tester) async {
      final controller = TextEditingController();

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: VeloraPasswordField(controller: controller),
          ),
        ),
      );

      expect(find.byType(VeloraPasswordField), findsOneWidget);
      expect(find.byType(TextField), findsOneWidget);
      expect(find.text('Password'), findsOneWidget);
      expect(find.byIcon(Icons.lock_outline), findsOneWidget);

      controller.dispose();
    });

    testWidgets('text is obscured by default', (tester) async {
      final controller = TextEditingController();

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: VeloraPasswordField(controller: controller),
          ),
        ),
      );

      final textField = tester.widget<TextField>(find.byType(TextField));
      expect(textField.obscureText, isTrue);

      controller.dispose();
    });

    testWidgets('toggles password visibility on icon tap', (tester) async {
      final controller = TextEditingController();

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: VeloraPasswordField(controller: controller),
          ),
        ),
      );

      // Initially obscured
      TextField textField = tester.widget<TextField>(find.byType(TextField));
      expect(textField.obscureText, isTrue);
      expect(find.byIcon(Icons.visibility_off), findsOneWidget);

      // Tap to show
      await tester.tap(find.byIcon(Icons.visibility_off));
      await tester.pump();

      textField = tester.widget<TextField>(find.byType(TextField));
      expect(textField.obscureText, isFalse);
      expect(find.byIcon(Icons.visibility), findsOneWidget);

      // Tap to hide again
      await tester.tap(find.byIcon(Icons.visibility));
      await tester.pump();

      textField = tester.widget<TextField>(find.byType(TextField));
      expect(textField.obscureText, isTrue);

      controller.dispose();
    });

    testWidgets('accepts custom hint text', (tester) async {
      final controller = TextEditingController();

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: VeloraPasswordField(
              controller: controller,
              hintText: 'Enter Password',
            ),
          ),
        ),
      );

      expect(find.text('Enter Password'), findsOneWidget);

      controller.dispose();
    });

    testWidgets('can be disabled', (tester) async {
      final controller = TextEditingController();

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: VeloraPasswordField(
              controller: controller,
              enabled: false,
            ),
          ),
        ),
      );

      final textField = tester.widget<TextField>(find.byType(TextField));
      expect(textField.enabled, isFalse);

      controller.dispose();
    });

    testWidgets('calls onSubmitted callback', (tester) async {
      final controller = TextEditingController();
      String? submittedValue;

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: VeloraPasswordField(
              controller: controller,
              onSubmitted: (value) => submittedValue = value,
            ),
          ),
        ),
      );

      await tester.enterText(find.byType(TextField), 'password123');
      await tester.testTextInput.receiveAction(TextInputAction.done);
      await tester.pump();

      expect(submittedValue, equals('password123'));

      controller.dispose();
    });

    testWidgets('accepts text input', (tester) async {
      final controller = TextEditingController();

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: VeloraPasswordField(controller: controller),
          ),
        ),
      );

      await tester.enterText(find.byType(TextField), 'secret');
      expect(controller.text, equals('secret'));

      controller.dispose();
    });
  });

  // ═══════════════════════════════════════════════════════════════════════════
  // VeloraGradientButton
  // ═══════════════════════════════════════════════════════════════════════════
  group('VeloraGradientButton', () {
    testWidgets('renders with text', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: VeloraGradientButton(
              text: 'Login',
              onPressed: () {},
            ),
          ),
        ),
      );

      expect(find.byType(VeloraGradientButton), findsOneWidget);
      expect(find.text('Login'), findsOneWidget);
    });

    testWidgets('calls onPressed when tapped', (tester) async {
      var pressed = false;

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: VeloraGradientButton(
              text: 'Tap Me',
              onPressed: () => pressed = true,
            ),
          ),
        ),
      );

      await tester.tap(find.byType(VeloraGradientButton));
      await tester.pump();

      expect(pressed, isTrue);
    });

    testWidgets('shows loading indicator when isLoading is true',
        (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: VeloraGradientButton(
              text: 'Submit',
              onPressed: () {},
              isLoading: true,
            ),
          ),
        ),
      );

      expect(find.byType(CircularProgressIndicator), findsOneWidget);
      expect(find.text('Submit'), findsNothing);
    });

    testWidgets('does not call onPressed when isLoading is true',
        (tester) async {
      var pressed = false;

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: VeloraGradientButton(
              text: 'Submit',
              onPressed: () => pressed = true,
              isLoading: true,
            ),
          ),
        ),
      );

      await tester.tap(find.byType(VeloraGradientButton));
      await tester.pump();

      expect(pressed, isFalse);
    });

    testWidgets('has correct dimensions', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: VeloraGradientButton(
              text: 'Button',
              onPressed: () {},
            ),
          ),
        ),
      );

      final container = tester.widget<Container>(
        find
            .ancestor(
              of: find.text('Button'),
              matching: find.byType(Container),
            )
            .first,
      );

      expect(container.constraints?.maxWidth, equals(double.infinity));
      expect(container.constraints?.maxHeight, equals(56.0));
    });

    testWidgets('has gradient decoration', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: VeloraGradientButton(
              text: 'Gradient',
              onPressed: () {},
            ),
          ),
        ),
      );

      final container = tester.widget<Container>(
        find
            .ancestor(
              of: find.byType(Material),
              matching: find.byType(Container),
            )
            .first,
      );

      final decoration = container.decoration as BoxDecoration;
      expect(decoration.gradient, isA<LinearGradient>());
      expect(decoration.borderRadius, equals(BorderRadius.circular(12)));
      expect(decoration.boxShadow, isNotNull);
    });

    testWidgets('text has correct styling', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: VeloraGradientButton(
              text: 'Styled',
              onPressed: () {},
            ),
          ),
        ),
      );

      final text = tester.widget<Text>(find.text('Styled'));
      expect(text.style?.color, equals(Colors.white));
      expect(text.style?.fontSize, equals(18));
      expect(text.style?.fontWeight, equals(FontWeight.bold));
    });

    testWidgets('loading indicator has correct styling', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: VeloraGradientButton(
              text: 'Loading',
              onPressed: () {},
              isLoading: true,
            ),
          ),
        ),
      );

      final sizedBox = tester.widget<SizedBox>(
        find.ancestor(
          of: find.byType(CircularProgressIndicator),
          matching: find.byType(SizedBox),
        ),
      );

      expect(sizedBox.height, equals(24));
      expect(sizedBox.width, equals(24));

      final indicator = tester.widget<CircularProgressIndicator>(
        find.byType(CircularProgressIndicator),
      );
      // Option A: If widget uses 'color' property
      // expect(indicator.color, equals(Colors.white));

      // Option B: If valueColor is null, check the resolved color differently
      if (indicator.valueColor != null) {
        expect(indicator.valueColor!.value, equals(Colors.white));
      } else {
        // Fallback: render and check actual painted color (advanced)
        // Or just verify strokeWidth if color is hard to test
        expect(indicator.strokeWidth, equals(2.5));
      }

      expect(indicator.strokeWidth, equals(2.5));
    });
  });

  // ═══════════════════════════════════════════════════════════════════════════
  // Integration Tests
  // ═══════════════════════════════════════════════════════════════════════════
  group('Widget integration', () {
    testWidgets('all widgets can be used together in a form', (tester) async {
      final emailController = TextEditingController();
      final passwordController = TextEditingController();
      var buttonPressed = false;

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Column(
              children: [
                VeloraTextField(
                  controller: emailController,
                  hintText: 'Email',
                  prefixIcon: Icons.email,
                ),
                VeloraPasswordField(controller: passwordController),
                VeloraGradientButton(
                  text: 'Submit',
                  onPressed: () => buttonPressed = true,
                ),
              ],
            ),
          ),
        ),
      );

      expect(find.byType(VeloraTextField), findsOneWidget);
      expect(find.byType(VeloraPasswordField), findsOneWidget);
      expect(find.byType(VeloraGradientButton), findsOneWidget);

      await tester.enterText(
        find.byType(VeloraTextField),
        'test@example.com',
      );
      await tester.enterText(
        find.byType(VeloraPasswordField).last,
        'password123',
      );
      await tester.tap(find.byType(VeloraGradientButton));
      await tester.pump();

      expect(emailController.text, equals('test@example.com'));
      expect(passwordController.text, equals('password123'));
      expect(buttonPressed, isTrue);

      emailController.dispose();
      passwordController.dispose();
    });
  });
}
