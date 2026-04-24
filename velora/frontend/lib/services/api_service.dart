import 'dart:convert';
import 'package:flutter/widgets.dart';
import 'package:http/http.dart' as http;
//import 'dart:developer' as developer;

class ApiService {
  // Use the SAME URL that worked in browser

  // static const String baseUrl =   'http://192.168.1.33:5000/api'; //Real IP address of the machine running the backend server
  static const String baseUrl =
      'http://10.0.2.2:5000/api'; // Special IP for Android emulator to access host machine
  //static const String baseUrl = 'http://127.0.0.1:5000/api';    // Localhost (won't work on mobile devices/emulators)

  static const Duration timeout = Duration(seconds: 10);

  static Future<Map<String, dynamic>> login({
    required String email,
    required String password,
    http.Client? client, // ← ADD THIS
  }) async {
    final httpClient = client ?? http.Client(); // ← ADD THIS

    try {
      debugPrint('🔍 Attempting login to: $baseUrl/auth/login');
      debugPrint('📧 Email: $email');

      final url = Uri.parse('$baseUrl/auth/login');

      final response = await httpClient
          .post(
            url,
            headers: {
              'Content-Type': 'application/json',
            },
            body: jsonEncode({
              'email': email,
              'password': password,
            }),
          )
          .timeout(timeout);

      debugPrint('📡 Response status: ${response.statusCode}');
      debugPrint('📦 Response body: ${response.body}');

      final data = jsonDecode(response.body);

      if (response.statusCode == 200) {
        return {
          'success': true,
          'message': data['message'] ?? 'Login successful',
          'data': data['data'],
        };
      } else {
        return {
          'success': false,
          'message': data['message'] ?? 'Login failed',
        };
      }
    } catch (e) {
      debugPrint('❌ ERROR in login: $e');
      return {
        'success': false,
        'message': 'Cannot connect to server: ${e.toString()}',
      };
    }
  }

  static Future<Map<String, dynamic>> signup({
    required String email,
    required String password,
    required String fullName,
    http.Client? client, // ← ADD THIS
  }) async {
    final httpClient = client ?? http.Client(); // ← ADD THIS

    try {
      final url = Uri.parse('$baseUrl/auth/signup');

      final response = await httpClient
          .post(
            url,
            headers: {
              'Content-Type': 'application/json',
            },
            body: jsonEncode({
              'email': email,
              'password': password,
              'full_name': fullName,
            }),
          )
          .timeout(timeout);

      final data = jsonDecode(response.body);

      if (response.statusCode == 201 || response.statusCode == 200) {
        return {
          'success': true,
          'message': data['message'] ?? 'Signup successful',
          'data': data['data'],
        };
      } else {
        return {
          'success': false,
          'message': data['message'] ?? 'Signup failed',
        };
      }
    } catch (e) {
      return {
        'success': false,
        'message': 'Cannot connect to server: ${e.toString()}',
      };
    }
  }
}
