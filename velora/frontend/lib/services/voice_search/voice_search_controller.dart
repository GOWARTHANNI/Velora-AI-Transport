// lib/services/voice_search/voice_search_controller.dart
//
// Velora — Voice Search + Sarvam AI TTS Controller
//
// Workflow:
//   1. Record user's voice (WAV, 16kHz mono)
//   2. POST audio to Python /api/voice-search/find-user
//   3. Python: STT → extract name → MongoDB search → TTS
//   4. Receive JSON with transcript, user info and base64 WAV audio
//   5. Decode base64 WAV and play it back with just_audio
//
// This file is COMPLETELY INDEPENDENT of SarvamSttController.
// It shares nothing except the recorder config pattern.

import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:record/record.dart';
import 'package:http/http.dart' as http;
import 'package:http_parser/http_parser.dart';
import 'package:just_audio/just_audio.dart';
import 'package:path_provider/path_provider.dart';

// ─────────────────────────────────────────────────────────────────────────────
// Model: result returned after a voice-search cycle
// ─────────────────────────────────────────────────────────────────────────────

class VoiceSearchResult {
  final String transcript;
  final String? extractedName;
  final bool userFound;
  final Map<String, dynamic>? user;
  final String responseText;
  final bool audioAvailable;

  const VoiceSearchResult({
    required this.transcript,
    this.extractedName,
    required this.userFound,
    this.user,
    required this.responseText,
    required this.audioAvailable,
  });
}

// ─────────────────────────────────────────────────────────────────────────────
// Controller
// ─────────────────────────────────────────────────────────────────────────────

class VoiceSearchController extends ChangeNotifier {
  // ── Private ────────────────────────────────────────────────────────────────
  final AudioRecorder _recorder = AudioRecorder();
  final AudioPlayer _player = AudioPlayer();

  // ── State ──────────────────────────────────────────────────────────────────
  bool _isRecording = false;
  bool _isProcessing = false; // covers STT + DB + TTS
  bool _isPlayingAudio = false;
  bool _hasRecording = false;

  String _statusMessage = 'Tap the mic and say  "find <name>"';
  String _errorMessage = '';
  String? _lastRecordingPath;
  String _selectedLanguage = 'en-IN';

  VoiceSearchResult? _lastResult;
  final List<String> _terminalLog = [];

  // ── Backend URL ────────────────────────────────────────────────────────────
  // ✅ Desktop / macOS / Linux / Windows:
  //static const String _backendBaseUrl = 'http://192.168.1.33:5000';

  // ✅ Android Emulator:
  static const String _backendBaseUrl = 'http://10.0.2.2:5000';

  // ✅ Real Android device — replace with your machine's LAN IP:
  //static const String _backendBaseUrl = 'http://192.168.163.76:5000';
  // ───────────────────────────────────────────────────────────────────────────

  static const Map<String, String> supportedLanguages = {
    'en-IN': 'English (India)',
    'hi-IN': 'Hindi',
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

  // ── Getters ────────────────────────────────────────────────────────────────
  bool get isRecording => _isRecording;
  bool get isProcessing => _isProcessing;
  bool get isPlayingAudio => _isPlayingAudio;
  bool get hasRecording => _hasRecording;
  String get statusMessage => _statusMessage;
  String get errorMessage => _errorMessage;
  String get selectedLanguage => _selectedLanguage;
  VoiceSearchResult? get lastResult => _lastResult;
  List<String> get terminalLog => List.unmodifiable(_terminalLog);

  // ── Initialization ─────────────────────────────────────────────────────────

  Future<void> initialize() async {
    _tLog('🔧 [VS] VoiceSearch Controller initializing...');
    _tLog('🌐 [VS] Backend: $_backendBaseUrl');

    if (kIsWeb) {
      _errorMessage = 'Voice search is not supported on web.';
      _tLog('❌ [VS] Web platform not supported');
      notifyListeners();
      return;
    }

    final ok = await _recorder.hasPermission();
    if (ok) {
      _tLog('✅ [VS] Microphone permission granted');
    } else {
      _errorMessage = 'Microphone permission required';
      _tLog('⚠️  [VS] Microphone permission not granted');
    }

    // Listen to player state to update _isPlayingAudio
    _player.playerStateStream.listen((state) {
      final playing = state.playing;
      if (playing != _isPlayingAudio) {
        _isPlayingAudio = playing;
        notifyListeners();
      }
    });

    notifyListeners();
  }

  // ── Audio folder ───────────────────────────────────────────────────────────

  Future<String> _getAudioDir() async {
    if (kIsWeb) throw UnsupportedError('Web not supported');

    String homeDir;
    if (Platform.isWindows) {
      homeDir = Platform.environment['USERPROFILE'] ??
          (Platform.environment['HOMEDRIVE']! +
              Platform.environment['HOMEPATH']!);
    } else {
      homeDir = Platform.environment['HOME'] ?? Directory.systemTemp.path;
    }

    final dir = Directory(
        '$homeDir${Platform.pathSeparator}Documents${Platform.pathSeparator}velora_voice_search');
    if (!await dir.exists()) await dir.create(recursive: true);
    return dir.path;
  }

  // ── Recording ──────────────────────────────────────────────────────────────

  Future<void> startRecording() async {
    if (kIsWeb) {
      _setError('Voice search is not supported on web.');
      return;
    }

    _tLog('');
    _tLog('══════════════════════════════════════');
    _tLog('🎙️  [VS] Step 1: Starting voice recording');

    _errorMessage = '';
    _lastResult = null;
    _statusMessage = 'Recording… say  "find <name>"';

    final hasPermission = await _recorder.hasPermission();
    if (!hasPermission) {
      _setError('Microphone permission denied');
      _tLog('❌ [VS] Permission denied');
      return;
    }

    final audioDir = await _getAudioDir();
    final timestamp = DateTime.now().millisecondsSinceEpoch;
    _lastRecordingPath = '$audioDir${Platform.pathSeparator}vs_$timestamp.wav';

    const config = RecordConfig(
      encoder: AudioEncoder.wav,
      sampleRate: 16000,
      numChannels: 1,
      bitRate: 256000,
    );

    await _recorder.start(config, path: _lastRecordingPath!);
    _isRecording = true;
    _hasRecording = false;

    _tLog('✅ [VS] Recording started');
    _tLog('   Path: $_lastRecordingPath');
    _tLog('   Format: WAV 16kHz mono');
    notifyListeners();
  }

  Future<void> stopRecordingAndSearch() async {
    _tLog('⏹️  [VS] Step 2: Stopping recording...');

    final path = await _recorder.stop();
    _isRecording = false;

    if (path == null || path.isEmpty) {
      _setError('Recording failed — no audio file saved');
      _tLog('❌ [VS] No file saved after stop');
      return;
    }

    _lastRecordingPath = path;
    final file = File(path);
    final fileSize = await file.length();

    _tLog('✅ [VS] Recording saved: ${(fileSize / 1024).toStringAsFixed(1)} KB');

    if (fileSize < 1024) {
      _setError('Recording too short. Please speak louder or longer.');
      _tLog('⚠️  [VS] File < 1 KB — likely silence or hardware issue');
      return;
    }

    _hasRecording = true;
    _statusMessage = 'Processing…';
    notifyListeners();

    // Immediately kick off the search pipeline
    await _sendToBackend();
  }

  // ── Send to Python backend ─────────────────────────────────────────────────

  Future<void> _sendToBackend() async {
    if (_lastRecordingPath == null || !_hasRecording) {
      _setError('No recording available to process');
      return;
    }

    _isProcessing = true;
    _errorMessage = '';
    notifyListeners();

    try {
      final file = File(_lastRecordingPath!);
      if (!await file.exists()) {
        _setError('Audio file missing from disk');
        _tLog('❌ [VS] File not found: $_lastRecordingPath');
        _isProcessing = false;
        notifyListeners();
        return;
      }

      final fileSizeKB = (await file.length() / 1024).toStringAsFixed(1);

      _tLog('');
      _tLog('📤 [VS] Step 3: Sending audio to Python backend');
      _tLog('   URL     : $_backendBaseUrl/api/voice-search/find-user');
      _tLog('   Size    : $fileSizeKB KB');
      _tLog('   Language: $_selectedLanguage');

      final uri = Uri.parse('$_backendBaseUrl/api/voice-search/find-user');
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
        'User-Agent': 'Flutter-VoiceSearch/1.0',
      });

      _tLog('🌐 [VS] Step 4: HTTP POST sent — waiting for pipeline result...');
      _tLog('   Pipeline: STT → Name Extract → MongoDB → TTS');

      final streamed = await request.send().timeout(
            const Duration(seconds: 90),
            onTimeout: () =>
                throw TimeoutException('Request timed out after 90s'),
          );
      final response = await http.Response.fromStream(streamed);

      _tLog('📨 [VS] Step 5: Response received | HTTP ${response.statusCode}');

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body) as Map<String, dynamic>;

        if (data['status'] == 'success') {
          await _handleSuccessResponse(data);
        } else {
          _setError(data['message'] ?? 'Unknown server error');
          _tLog('⚠️  [VS] Backend returned status=error: ${data['message']}');
        }
      } else {
        _setError('Server error: HTTP ${response.statusCode}');
        _tLog(
            '❌ [VS] HTTP ${response.statusCode}: ${response.body.substring(0, 200)}');
        try {
          final err = jsonDecode(response.body);
          if (err['message'] != null) _errorMessage = err['message'];
        } catch (_) {}
      }
    } on SocketException catch (e) {
      _setError(
        'Cannot reach Python server at $_backendBaseUrl.\n'
        'Make sure: python connect.py is running.',
      );
      _tLog('❌ [VS] SocketException: $e');
      _tLog('   ✅ Fix: run   python connect.py   in terminal');
    } on TimeoutException {
      _setError('Request timed out (90s). Is the Python server running?');
      _tLog('❌ [VS] Timeout after 90s');
    } catch (e) {
      _setError('Unexpected error: $e');
      _tLog('❌ [VS] Error: $e');
    }

    _isProcessing = false;
    notifyListeners();
  }

  // ── Handle successful pipeline response ────────────────────────────────────

  Future<void> _handleSuccessResponse(Map<String, dynamic> data) async {
    final transcript = data['transcript'] as String? ?? '';
    final extractedName = data['extracted_name'] as String?;
    final userFound = data['user_found'] as bool? ?? false;
    final user = data['user'] as Map<String, dynamic>?;
    final responseText = data['response_text'] as String? ?? '';
    final audioAvail = data['audio_available'] as bool? ?? false;
    final audioBase64 = data['audio_base64'] as String?;

    _tLog('');
    _tLog('✅ [VS] Step 6: Pipeline complete — parsing result');
    _tLog('   Transcript     : "$transcript"');
    _tLog('   Extracted name : "${extractedName ?? 'none'}"');
    _tLog('   User found     : $userFound');
    if (user != null) {
      _tLog('   Name           : ${user['full_name']}');
      _tLog('   Email          : ${user['email']}');
      _tLog('   Active         : ${user['is_active']}');
    }
    _tLog('   Response text  : "$responseText"');
    _tLog('   Audio available: $audioAvail');

    // Log debug info from backend
    if (data['debug'] != null) {
      _tLog('   ── Backend debug ──');
      (data['debug'] as Map).forEach((k, v) => _tLog('   $k: $v'));
    }

    _lastResult = VoiceSearchResult(
      transcript: transcript,
      extractedName: extractedName,
      userFound: userFound,
      user: user,
      responseText: responseText,
      audioAvailable: audioAvail,
    );

    _statusMessage = userFound
        ? 'User found ✓'
        : extractedName != null
            ? 'User not found'
            : 'Could not understand name';

    // ── Play TTS audio ────────────────────────────────────────────────────
    if (audioAvail && audioBase64 != null && audioBase64.isNotEmpty) {
      _tLog('');
      _tLog('🔊 [VS] Step 7: Playing TTS audio response');
      await _playBase64Audio(audioBase64);
    } else {
      _tLog('🔇 [VS] Step 7: No audio to play (text-only response)');
    }
  }

  // ── Audio playback ─────────────────────────────────────────────────────────

  Future<void> _playBase64Audio(String base64Audio) async {
    try {
      final bytes = base64Decode(base64Audio);
      final tempDir = await getTemporaryDirectory();
      final wavFile = File(
          '${tempDir.path}/vs_response_${DateTime.now().millisecondsSinceEpoch}.wav');
      await wavFile.writeAsBytes(bytes);

      _tLog('   WAV saved to temp: ${wavFile.path}');
      _tLog('   Size: ${(bytes.length / 1024).toStringAsFixed(1)} KB');

      await _player.setFilePath(wavFile.path);
      await _player.play();
      _isPlayingAudio = true;
      notifyListeners();

      _tLog('✅ [VS] TTS audio playback started');

      // Wait for playback to finish
      await _player.playerStateStream
          .firstWhere((s) => s.processingState == ProcessingState.completed);

      _isPlayingAudio = false;
      notifyListeners();
      _tLog('✅ [VS] TTS audio playback complete');
    } catch (e) {
      _isPlayingAudio = false;
      _tLog('⚠️  [VS] Audio playback error: $e');
      notifyListeners();
    }
  }

  Future<void> stopAudio() async {
    await _player.stop();
    _isPlayingAudio = false;
    notifyListeners();
  }

  // ── Helpers ────────────────────────────────────────────────────────────────

  void setLanguage(String code) {
    _selectedLanguage = code;
    _tLog('🔧 [VS] Language changed to: $code (${supportedLanguages[code]})');
    notifyListeners();
  }

  void clearAll() {
    _lastResult = null;
    _errorMessage = '';
    _statusMessage = 'Tap the mic and say  "find <name>"';
    _hasRecording = false;
    _terminalLog.clear();
    notifyListeners();
  }

  void _setError(String msg) {
    _errorMessage = msg;
    _statusMessage = 'Error — try again';
    notifyListeners();
  }

  void _tLog(String msg) {
    debugPrint(msg);
    _terminalLog.add(msg);
  }

  @override
  void dispose() {
    _recorder.dispose();
    _player.dispose();
    super.dispose();
  }
}
