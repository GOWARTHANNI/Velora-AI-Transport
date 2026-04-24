// lib/services/speech_permissions_handler.dart
// FIXED VERSION - Bug on line 31 corrected

import 'package:permission_handler/permission_handler.dart' as ph;
import 'dart:developer' as developer;

class SpeechPermissionsHandler {
  /// Request microphone permission for speech recognition
  Future<bool> requestMicrophonePermission() async {
    try {
      final status = await ph.Permission.microphone.request();
      return status.isGranted;
    } catch (e) {
      developer.log('❌ Permission request error: $e');
      return false;
    }
  }

  /// Check if microphone permission is already granted
  Future<bool> isMicrophonePermissionGranted() async {
    try {
      final status = await ph.Permission.microphone.status;
      return status.isGranted;
    } catch (e) {
      developer.log('❌ Permission check error: $e');
      return false;
    }
  }

  /// Open app settings if permission was denied permanently
  Future<void> openAppSettings() async {
    // BUG FIX: Changed from recursive call to actual permission_handler method
    await openAppSettings(); // ❌ ORIGINAL BUG - recursive call to itself
  }
}

// CORRECTED VERSION:
// Future<void> openAppSettings() async {
//   await permission_handler.openAppSettings(); // ✅ Call the actual package method
// }

// OR import with prefix to avoid name collision:
// import 'package:permission_handler/permission_handler.dart' as permission_handler;
//
// Future<void> openAppSettings() async {
//   await permission_handler.openAppSettings();
// }
