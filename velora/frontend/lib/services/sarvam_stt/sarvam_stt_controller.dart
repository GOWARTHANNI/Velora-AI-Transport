// lib/services/sarvam_stt/sarvam_stt_controller.dart
// Sarvam AI Speech-to-Text Controller (FIXED VERSION)
// Records audio locally → sends WAV to Python backend → returns transcription

import 'dart:async';
import 'dart:convert';
import 'dart:io'; // ✅ Required for Directory, File, SocketException
import 'package:flutter/foundation.dart' show kIsWeb; // ✅ Web check
import 'package:flutter/material.dart';
import 'package:record/record.dart';
import 'package:http/http.dart' as http;
import 'package:http_parser/http_parser.dart';

class SarvamSttController extends ChangeNotifier {
  final AudioRecorder _recorder = AudioRecorder();

  // ── State ──
  String _transcribedText = '';
  String _errorMessage = '';
  String _selectedLanguage = 'hi-IN';
  bool _isRecording = false;
  bool _isTranscribing = false;
  bool _hasRecording = false;
  String? _lastRecordingPath;
  final List<String> _workflowSteps = [];

  // ──────────────────────────────────────────────────────────────
  // 🔧 CONFIGURATION: Backend URL
  // ──────────────────────────────────────────────────────────────
  // Choose the URL based on your setup:

  // ✅ For DESKTOP development (macOS/Linux/Windows):
  //static const String _backendBaseUrl = 'http://192.168.1.33:5000';

  // For ANDROID EMULATOR (replace the above):
  static const String _backendBaseUrl = 'http://10.0.2.2:5000';

  // For REAL ANDROID DEVICE (replace the above):
  // Find your machine IP:
  //   macOS/Linux: ifconfig | grep "inet " | grep -v 127.0.0.1
  //   Windows: ipconfig | findstr "IPv4"
  //static const String _backendBaseUrl = 'http://192.168.163.76:5000';

  // For WEB (Flutter web doesn't support audio recording, so this won't work)
  // static const String _backendBaseUrl = 'http://localhost:5000';
  // ──────────────────────────────────────────────────────────────

  // ── Sarvam AI supported languages ──
  static const Map<String, String> supportedLanguages = {
    'hi-IN': 'Hindi',
    'en-IN': 'English (India)',
    'ta-IN': 'Tamil',
    'te-IN': 'Telugu',
    'bn-IN': 'Bengali',
    'mr-IN': 'Marathi',
    'gu-IN': 'Gujarati',
    'kn-IN': 'Kannada',
    'ml-IN': 'Malayalam',
    'pa-IN': 'Punjabi',
    'or-IN': 'Odia',
  };

  // ────────────────────── Stable local audio folder ──────────────────────

  /// Returns a stable folder path that both Flutter and Python can access.
  /// Saves to ~/Documents/velora_audio/ on Mac/Linux or
  /// C:\Users\<name>\Documents\velora_audio\ on Windows.
  Future<String> _getAudioDirectory() async {
    // ✅ Prevent Platform error on web
    if (kIsWeb) {
      throw UnsupportedError('Audio recording is not supported on web. '
          'Please use desktop or mobile platform.');
    }

    String homeDir;

    if (Platform.isWindows) {
      // Windows: USERPROFILE = C:\Users\<username>
      homeDir = Platform.environment['USERPROFILE'] ??
          Platform.environment['HOMEDRIVE']! +
              Platform.environment['HOMEPATH']!;
    } else {
      // macOS / Linux: HOME = /Users/<username> or /home/<username>
      homeDir = Platform.environment['HOME'] ?? Directory.systemTemp.path;
    }

    final audioDir = Directory('$homeDir${Platform.pathSeparator}Documents'
        '${Platform.pathSeparator}velora_audio');

    if (!await audioDir.exists()) {
      await audioDir.create(recursive: true);
    }

    return audioDir.path;
  }

  // ────────────────────── Initialization ──────────────────────

  Future<void> initialize() async {
    _log('🔧 [FLUTTER] Sarvam STT Controller initializing...');
    _log('🌐 [FLUTTER] Backend URL: $_backendBaseUrl');

    try {
      final hasPermission = await _recorder.hasPermission();
      if (hasPermission) {
        _log('✅ [FLUTTER] Microphone permission granted');
      } else {
        _log('⚠️  [FLUTTER] Microphone permission NOT granted');
        _errorMessage = 'Microphone permission required for recording';
      }

      // Log the exact folder where audio will be saved
      final dir = await _getAudioDirectory();
      _log('📂 [FLUTTER] Audio will be saved to: $dir');
      _log('   Your Python server can access: $dir');

      notifyListeners();
    } catch (e) {
      _log('❌ [FLUTTER] Init error: $e');
      _errorMessage = 'Failed to initialize recorder: $e';
      notifyListeners();
    }
  }

  // ────────────────────── Recording ──────────────────────

  Future<void> startRecording() async {
    try {
      // Prevent recording on web
      if (kIsWeb) {
        _errorMessage = 'Audio recording is not supported on web. '
            'Please run on desktop or mobile.';
        _log('❌ [FLUTTER] Web platform not supported');
        notifyListeners();
        return;
      }

      _errorMessage = '';
      _workflowSteps.clear();

      _log('🎙️ [FLUTTER] Step 1: Checking recorder permission...');

      final hasPermission = await _recorder.hasPermission();
      if (!hasPermission) {
        _errorMessage = 'Microphone permission denied';
        _log('❌ [FLUTTER] Permission denied');
        notifyListeners();
        return;
      }
      _log('✅ [FLUTTER] Permission OK');

      // Save to ~/Documents/velora_audio/ (stable, accessible by Python)
      final audioDir = await _getAudioDirectory();
      final timestamp = DateTime.now().millisecondsSinceEpoch;
      _lastRecordingPath =
          '$audioDir${Platform.pathSeparator}sarvam_$timestamp.wav';

      _log('📂 [FLUTTER] Step 2: Audio will be saved to:');
      _log('   $_lastRecordingPath');

      // WAV 16kHz mono — optimal format for Sarvam AI STT
      const config = RecordConfig(
        encoder: AudioEncoder.wav,
        sampleRate: 16000,
        numChannels: 1,
        bitRate: 256000,
      );

      _log('🎤 [FLUTTER] Step 3: Starting audio recording...');
      _log('   Format: WAV | SampleRate: 16kHz | Channels: Mono');
      _log('   Language selected: $_selectedLanguage');

      await _recorder.start(config, path: _lastRecordingPath!);
      _isRecording = true;
      _hasRecording = false;
      _log('🔴 [FLUTTER] Recording in progress... Speak now!');
      notifyListeners();
    } catch (e) {
      _errorMessage = 'Recording failed: $e';
      _log('❌ [FLUTTER] Recording error: $e');
      _isRecording = false;
      notifyListeners();
    }
  }

  Future<void> stopRecording() async {
    try {
      _log('⏹️ [FLUTTER] Step 4: Stopping recording...');

      final path = await _recorder.stop();
      _isRecording = false;

      if (path != null && path.isNotEmpty) {
        _lastRecordingPath = path;
        final file = File(path);
        final fileSize = await file.length();
        final fileSizeKB = (fileSize / 1024).toStringAsFixed(1);

        _log('✅ [FLUTTER] Step 5: Audio saved locally');
        _log('   Path: $path');
        _log('   Size: $fileSizeKB KB');

        // Validate that the WAV file has real audio data (> 1 KB)
        if (fileSize < 1024) {
          _errorMessage =
              'Recording too short or empty ($fileSizeKB KB). Please speak longer.';
          _log('⚠️  [FLUTTER] File too small — likely no audio captured');
          _hasRecording = false;
        } else {
          _hasRecording = true;
          _log('   ✅ Audio data looks valid — ready to transcribe');
        }
      } else {
        _log('⚠️  [FLUTTER] Recording stopped but no file saved');
        _hasRecording = false;
      }
      notifyListeners();
    } catch (e) {
      _errorMessage = 'Stop recording failed: $e';
      _log('❌ [FLUTTER] Stop error: $e');
      _isRecording = false;
      notifyListeners();
    }
  }
  // ────────────────────── Send to Python Backend → Sarvam AI ──────────────────────

  Future<void> sendToSarvamApi() async {
    if (_lastRecordingPath == null || !_hasRecording) {
      _errorMessage = 'No recording to transcribe';
      notifyListeners();
      return;
    }

    _isTranscribing = true;
    _errorMessage = '';
    notifyListeners();

    try {
      final file = File(_lastRecordingPath!);
      if (!await file.exists()) {
        _errorMessage = 'Audio file not found at path';
        _log('❌ [FLUTTER] File missing: $_lastRecordingPath');
        _isTranscribing = false;
        notifyListeners();
        return;
      }

      final fileSize = await file.length();
      _log('📤 [FLUTTER] Step 6: Sending audio to Python backend...');
      _log('   URL: $_backendBaseUrl/api/stt/transcribe');
      _log('   File: ${file.path.split(Platform.pathSeparator).last}');
      _log('   Size: ${(fileSize / 1024).toStringAsFixed(1)} KB');
      _log('   Language: $_selectedLanguage');

      final uri = Uri.parse('$_backendBaseUrl/api/stt/transcribe');
      final request = http.MultipartRequest('POST', uri);

      request.fields['language_code'] = _selectedLanguage;
      request.files.add(
        await http.MultipartFile.fromPath(
          'audio',
          file.path,
          contentType: MediaType('audio', 'wav'),
        ),
      );

      request.headers.addAll({
        'Accept': 'application/json',
        'User-Agent': 'Flutter-SarvamSTT/1.0',
      });

      _log('🌐 [FLUTTER] Step 7: HTTP POST request sent...');
      _log('   Waiting for Python backend to call Sarvam AI...');
      _log('   (Sarvam AI typically takes 2-5 seconds for processing)');

      final streamedResponse = await request.send().timeout(
        const Duration(seconds: 60),
        onTimeout: () {
          throw TimeoutException('Request timed out after 60 seconds');
        },
      );

      final response = await http.Response.fromStream(streamedResponse);

      _log('📨 [FLUTTER] Step 8: Response received from backend');
      _log('   HTTP Status: ${response.statusCode}');

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);

        if (data['status'] == 'success') {
          _transcribedText = data['transcript'] ?? '';
          _log('✅ [FLUTTER] Step 9: Transcription successful!');
          _log('   Transcript: "$_transcribedText"');
          _log('   Language: ${data['language_code'] ?? _selectedLanguage}');

          if (data['debug'] != null) {
            _log('   ── Backend Debug Info ──');
            final debug = data['debug'];
            if (debug is Map) {
              debug.forEach((k, v) => _log('   $k: $v'));
            }
          }
        } else {
          _errorMessage = data['message'] ?? 'Transcription failed';
          _log('⚠️  [FLUTTER] Backend returned error: $_errorMessage');
        }
      } else {
        _errorMessage = 'Server error: ${response.statusCode}';
        _log('❌ [FLUTTER] HTTP Error: ${response.statusCode}');
        _log('   Body: ${response.body.substring(0, 200)}');

        // Try to parse error from response
        try {
          final errorData = jsonDecode(response.body);
          if (errorData['message'] != null) {
            _errorMessage = errorData['message'];
          }
        } catch (_) {}
      }
    } on SocketException catch (e) {
      // Friendly error message explaining exactly what to do
      _errorMessage = 'Cannot reach Python server at $_backendBaseUrl.\n'
          'Make sure: python connect.py is running in a terminal\n'
          'and the URL is correct (check Device vs. Emulator vs. Real Device)';
      _log('❌ [FLUTTER] Connection refused: $e');
      _log('   ✅ Fix: Start your Python server in a separate terminal:');
      _log('   └─ python connect.py');
      _log('');
      _log('   ✅ Check the backend URL matches your setup:');
      _log('   ├─ Desktop: http://127.0.0.1:5000');
      _log('   ├─ Android Emulator: http://10.0.2.2:5000');
      _log('   └─ Real Device: http://YOUR_MACHINE_IP:5000');
    } on TimeoutException {
      _errorMessage = 'Request timed out (60s). Is Python server busy?';
      _log('❌ [FLUTTER] Timeout after 60s');
      _log('   Check if Python server is still running:');
      _log('   └─ python connect.py');
    } catch (e) {
      _errorMessage = 'Transcription error: $e';
      _log('❌ [FLUTTER] Error: $e');
    }

    _isTranscribing = false;
    notifyListeners();
  }

  // ────────────────────── Helpers ──────────────────────

  void setLanguage(String langCode) {
    _selectedLanguage = langCode;
    _log(
        '🔧 [FLUTTER] Language changed to: $langCode (${supportedLanguages[langCode]})');
    notifyListeners();
  }

  void clearAll() {
    _transcribedText = '';
    _errorMessage = '';
    _hasRecording = false;
    _workflowSteps.clear();
    notifyListeners();
  }

  void _log(String message) {
    debugPrint(message);
    _workflowSteps.add(message);
  }

  // Add this method alongside the other public methods like setLanguage()
  void clearTranscription() {
    _transcribedText = '';
    _errorMessage = '';
    notifyListeners();
  }

  // ── Getters ──
  String get transcribedText => _transcribedText;
  String get errorMessage => _errorMessage;
  String get selectedLanguage => _selectedLanguage;
  bool get isRecording => _isRecording;
  bool get isTranscribing => _isTranscribing;
  bool get hasRecording => _hasRecording;
  String? get lastRecordingPath => _lastRecordingPath;
  List<String> get workflowSteps => List.unmodifiable(_workflowSteps);

  @override
  void dispose() {
    _recorder.dispose();
    super.dispose();
  }
}
