// integration_test/integration_test_runner.dart
// ─────────────────────────────────────────────────────────────────────────────
// Single entry-point that runs ALL integration test suites.
//
// Usage:
//   flutter test integration_test/integration_test_runner.dart
//
// Or run suites individually:
//   flutter test integration_test/app_test.dart
//   flutter test integration_test/auth_flow_test.dart
//   flutter test integration_test/services_and_validators_test.dart
//
// On a real device / emulator:
//   flutter test integration_test/integration_test_runner.dart \
//     -d <device-id>
// ─────────────────────────────────────────────────────────────────────────────

// ignore: unused_import
import 'app_test.dart' as app;
// ignore: unused_import
import 'auth_flow_test.dart' as auth;
// ignore: unused_import
import 'services_and_validators_test.dart' as services;

void main() {
  app.main();
  auth.main();
  services.main();
}
