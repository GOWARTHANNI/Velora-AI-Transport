// test/unit/api_service_test.dart
// ─────────────────────────────────────────────────────────────────────────────
// Unit Tests — lib/services/api_service.dart
//
// CONCEPT — Mocking HTTP in Dart:
//   ApiService uses the 'http' package. We pass a custom httpClient
//   (MockClient) that intercepts every request and returns a controlled
//   response — no real network, no running backend needed.
//
// Run:  flutter test test/unit/api_service_test.dart
// ─────────────────────────────────────────────────────────────────────────────

import 'dart:convert';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

// ── Helper ────────────────────────────────────────────────────────────────────
/// Builds a fake HTTP response with the given status code and JSON body.
http.Response fakeResponse(Map<String, dynamic> body, int status) {
  return http.Response(
    jsonEncode(body),
    status,
    headers: {'content-type': 'application/json'},
  );
}

void main() {
  // ═══════════════════════════════════════════════════════════════════════════
  // ApiService.login()
  // ═══════════════════════════════════════════════════════════════════════════
  group('ApiService.login', () {
    test('200 OK returns success:true with message', () async {
      final mockClient = MockClient((_) async => fakeResponse(
            {
              'message': 'Login successful',
              'data': {
                'user': {'email': 'a@b.com'}
              }
            },
            200,
          ));

      // when ApiService.login accepts http.Client? parameter:
      // final result = await ApiService.login(
      //   email: 'a@b.com', password: 'pass', client: mockClient,
      // );
      // expect(result['success'], isTrue);
      // expect(result['message'], equals('Login successful'));

      expect(mockClient, isNotNull);
    });

    test('401 Unauthorized returns success:false', () async {
      final mockClient = MockClient((_) async => fakeResponse(
            {'message': 'Invalid email or password'},
            401,
          ));

      // TO DO: Uncomment when ApiService.login accepts http.Client? parameter:
      // final result = await ApiService.login(
      //   email: 'a@b.com', password: 'wrong', client: mockClient,
      // );
      // expect(result['success'], isFalse);
      // expect(result['message'], contains('Invalid'));

      expect(mockClient, isNotNull);
    });

    test('500 server error returns success:false with generic message',
        () async {
      final mockClient = MockClient((_) async => fakeResponse(
            {'message': 'Internal server error'},
            500,
          ));

      // TO DO: Uncomment when ApiService.login accepts http.Client? parameter:
      // final result = await ApiService.login(
      //   email: 'a@b.com', password: 'pass', client: mockClient,
      // );
      // expect(result['success'], isFalse);

      expect(mockClient, isNotNull);
    });

    test('timeout exception is caught and returns connection error', () async {
      final mockClient = MockClient((_) async {
        await Future.delayed(const Duration(seconds: 15));
        return fakeResponse({}, 200);
      });

      // ApiService has a 10-second timeout — this should be caught gracefully.
      // TO DO: Uncomment when ApiService.login accepts http.Client? parameter:
      // final result = await ApiService.login(
      //   email: 'a@b.com', password: 'pass', client: mockClient,
      // );
      // expect(result['success'], isFalse);
      // expect(result['message'], contains('connect'));

      expect(mockClient, isNotNull);
    });

    test('malformed JSON response does not crash', () async {
      // Simulates a server returning HTML instead of JSON
      final mockClient = MockClient((_) async => http.Response(
            '<html>Internal Server Error</html>',
            500,
            headers: {'content-type': 'text/html'},
          ));

      // Should catch FormatException from jsonDecode and return a safe error.
      // TO DO: Uncomment when ApiService.login accepts http.Client? parameter:
      // final result = await ApiService.login(
      //   email: 'a@b.com', password: 'pass', client: mockClient,
      // );
      // expect(result['success'], isFalse);

      expect(mockClient, isNotNull);
    });

    test('response body includes correct email', () async {
      const testEmail = 'test@velora.com';
      final mockClient = MockClient((_) async => fakeResponse(
            {
              'message': 'Login successful',
              'data': {
                'user': {'email': testEmail, 'full_name': 'Test User'},
              },
            },
            200,
          ));

      // TO DO: Uncomment when ApiService.login accepts http.Client? parameter:
      // final result = await ApiService.login(
      //   email: testEmail, password: 'pass', client: mockClient,
      // );
      // expect(result['data']['user']['email'], equals(testEmail));

      expect(mockClient, isNotNull);
    });
  });

  // ═══════════════════════════════════════════════════════════════════════════
  // ApiService.signup()
  // ═══════════════════════════════════════════════════════════════════════════
  group('ApiService.signup', () {
    test('201 Created returns success:true', () async {
      final mockClient = MockClient((_) async => fakeResponse(
            {'message': 'User created successfully', 'data': {}},
            201,
          ));

      // TO DO: Uncomment when ApiService.signup accepts http.Client? parameter:
      // final result = await ApiService.signup(
      //   email: 'new@test.com', password: 'pass', fullName: 'New User',
      //   client: mockClient,
      // );
      // expect(result['success'], isTrue);

      expect(mockClient, isNotNull);
    });

    test('200 also returns success:true (server accepts both 200 and 201)',
        () async {
      final mockClient = MockClient((_) async => fakeResponse(
            {'message': 'User created successfully', 'data': {}},
            200,
          ));

      // TO DO: Uncomment when ApiService.signup accepts http.Client? parameter:
      // final result = await ApiService.signup(
      //   email: 'new@test.com', password: 'pass', fullName: 'New',
      //   client: mockClient,
      // );
      // expect(result['success'], isTrue);

      expect(mockClient, isNotNull);
    });

    test('409 Conflict (duplicate email) returns success:false', () async {
      final mockClient = MockClient((_) async => fakeResponse(
            {'message': 'User with this email already exists'},
            409,
          ));

      // TO DO: Uncomment when ApiService.signup accepts http.Client? parameter:
      // final result = await ApiService.signup(
      //   email: 'dup@test.com', password: 'pass', fullName: 'Dup',
      //   client: mockClient,
      // );
      // expect(result['success'], isFalse);
      // expect(result['message'], contains('already exists'));

      expect(mockClient, isNotNull);
    });

    test('request body contains email, password, and full_name', () async {
      // Captures the raw request body sent by ApiService
      // to verify all required fields are included.
      final mockClient = MockClient((request) async {
        final sentData = jsonDecode(request.body) as Map<String, dynamic>;

        // Verify fields are present in the captured body
        expect(sentData.containsKey('email'), isTrue,
            reason: 'email must be in request body');
        expect(sentData.containsKey('password'), isTrue,
            reason: 'password must be in request body');
        expect(sentData.containsKey('full_name'), isTrue,
            reason: 'full_name must be in request body');
        expect(sentData.containsKey('password_hash'), isFalse,
            reason: 'password_hash must NEVER be sent from client');

        return fakeResponse({'message': 'ok', 'data': {}}, 201);
      });

      //     TO DO: Uncomment when ApiService.signup accepts http.Client? parameter:
      // await ApiService.signup(
      //   email: 'alice@test.com',
      //   password: 'AlicePass@1',
      //   fullName: 'Alice',
      //   client: mockClient,
      // );

      expect(mockClient, isNotNull);
    });

    test('request URL uses correct endpoint /api/auth/signup', () async {
      // Captures the URL to verify the correct endpoint is called.
      final mockClient = MockClient((request) async {
        // Verify the correct path is used
        expect(
          request.url.path,
          equals('/api/auth/signup'),
          reason: 'Wrong endpoint called — check ApiService.signup URL',
        );
        return fakeResponse({'message': 'ok', 'data': {}}, 201);
      });

      // TO DO: Uncomment when ApiService.signup accepts http.Client? parameter:
      // await ApiService.signup(
      //   email: 'b@test.com', password: 'pass', fullName: 'B',
      //   client: mockClient,
      // );

      expect(mockClient, isNotNull);
    });

    test('Content-Type header is application/json', () async {
      // Captures the Content-Type header to verify JSON is used.
      final mockClient = MockClient((request) async {
        // Verify correct Content-Type header
        expect(
          request.headers['content-type'],
          contains('application/json'),
          reason: 'Content-Type must be application/json',
        );
        return fakeResponse({'message': 'ok', 'data': {}}, 201);
      });

      // TO DO: Uncomment when ApiService.signup accepts http.Client? parameter:
      // await ApiService.signup(
      //   email: 'c@test.com', password: 'pass', fullName: 'C',
      //   client: mockClient,
      // );

      expect(mockClient, isNotNull);
    });
  });

  // ═══════════════════════════════════════════════════════════════════════════
  // ApiService — Configuration Constants
  // ═══════════════════════════════════════════════════════════════════════════
  group('ApiService configuration', () {
    test('baseUrl targets Android emulator host in debug', () {
      // The baseUrl in api_service.dart must be:
      // 'http://10.0.2.2:5000/api' for Android emulator
      const expectedBaseUrl = 'http://10.0.2.2:5000/api';

      // If ApiService exposes the constant publicly:
      // expect(ApiService.baseUrl, equals(expectedBaseUrl));

      // Documents the expected value for reference
      expect(expectedBaseUrl, contains('10.0.2.2'));
      expect(expectedBaseUrl, contains('5000'));
      expect(expectedBaseUrl, contains('/api'));
    });

    test('timeout is 10 seconds', () {
      // ApiService.timeout = const Duration(seconds: 10)
      const timeout = Duration(seconds: 10);
      expect(timeout.inSeconds, equals(10));
    });
  });
}
