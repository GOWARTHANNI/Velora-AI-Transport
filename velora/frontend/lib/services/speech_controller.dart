// lib/services/speech_controller.dart

import 'package:flutter/material.dart';
import 'package:speech_to_text/speech_to_text.dart' as stt;
import 'package:speech_to_text/speech_recognition_result.dart';
import 'package:speech_to_text/speech_recognition_error.dart';
import 'speech_permissions_handler.dart';
import 'dart:ui' as ui;
import 'package:speech_to_text/speech_to_text.dart';

class SpeechController extends ChangeNotifier {
  late stt.SpeechToText _speechToText;

  String _recognizedText = '';
  String _partialText = '';
  bool _isListening = false;
  bool _isInitialized = false;
  String _statusMessage = 'Ready';
  String _errorMessage = '';
  bool _hasPermission = false;
  bool _lastErrorWasPermanent =
      false; // ✅ Prevents restart loops on fatal errors

  // Default to Indian English
  String _currentLocaleId = 'en-IN';
  List<stt.LocaleName> _availableLocales = [];

  // Indian locales priority list
  final List<String> _indianLocales = [
    'en-IN',
    'hi-IN',
    'ta-IN',
    'te-IN',
    'bn-IN',
    'mr-IN',
    'gu-IN',
    'kn-IN',
    'ml-IN',
    'pa-IN',
    'or-IN',
    'as-IN',
  ];

  // Tuned for continuous Indian language speech
  final Duration _listenDuration = const Duration(minutes: 10);
  final Duration _pauseDuration =
      const Duration(seconds: 8); // Longer pause = less premature stop

  bool _shouldBeListening = false;
  String? _lastFinalizedText;
  int _restartCount = 0;
  static const int _maxRestarts = 0;

  SpeechController() {
    _speechToText = stt.SpeechToText();
  }

  String _normalizeLocale(String locale) => locale.replaceAll('_', '-');

  String _getDeviceLocale() {
    try {
      final deviceLocale = ui.PlatformDispatcher.instance.locale;
      final lang = deviceLocale.languageCode;
      final country = deviceLocale.countryCode;
      final locale =
          (country != null && country.isNotEmpty) ? '${lang}_$country' : lang;
      return _normalizeLocale(locale);
    } catch (e) {
      return 'en-IN';
    }
  }

  Future<bool> requestMicrophonePermission() async {
    try {
      _hasPermission =
          await SpeechPermissionsHandler().requestMicrophonePermission();
      notifyListeners();
      return _hasPermission;
    } catch (e) {
      _errorMessage = 'Permission failed: $e';
      notifyListeners();
      return false;
    }
  }

  Future<bool> initializeSpeech() async {
    try {
      if (!_hasPermission) {
        _errorMessage = 'Microphone permission required';
        notifyListeners();
        return false;
      }

      debugPrint('🎤 Initializing speech for Indian languages...');
      bool available = await _speechToText.initialize(
        onError: _onSpeechError,
        onStatus: _onSpeechStatus,
      );

      debugPrint('🔍 Speech available: $available');

      if (available) {
        _isInitialized = true;
        await Future.delayed(const Duration(milliseconds: 300));
        _availableLocales = await _speechToText.locales();

        debugPrint('📋 Found ${_availableLocales.length} locales');
        for (var l in _availableLocales) {
          debugPrint('🌍 Available: ${l.localeId} - ${l.name}');
        }

        _currentLocaleId = _findBestIndianLocale();
        debugPrint('✅ Active Indian locale: $_currentLocaleId');
        _statusMessage = 'Ready';
        _errorMessage = '';
      } else {
        _isInitialized = false;
        _errorMessage = 'Speech recognition unavailable';
      }

      notifyListeners();
      return _isInitialized;
    } catch (e, stack) {
      _isInitialized = false;
      _errorMessage = 'Init error: $e';
      debugPrint('❌ Init error: $e\n$stack');
      notifyListeners();
      return false;
    }
  }

  String _findBestIndianLocale() {
    if (_availableLocales.isEmpty) return 'en-IN';
    final deviceLocale = _getDeviceLocale();

    // 1. Exact device match if Indian
    if (_indianLocales.contains(deviceLocale)) {
      try {
        return _availableLocales
            .firstWhere(
              (l) => l.localeId.toLowerCase() == deviceLocale.toLowerCase(),
            )
            .localeId;
      } catch (_) {}
    }

    // 2. Priority Indian locales
    for (String loc in _indianLocales) {
      try {
        return _availableLocales
            .firstWhere(
              (l) => l.localeId.toLowerCase() == loc.toLowerCase(),
            )
            .localeId;
      } catch (_) {}
    }

    // 3. Language-only match
    for (String loc in _indianLocales) {
      final lang = loc.split('-').first.toLowerCase();
      try {
        return _availableLocales
            .firstWhere(
              (l) => l.localeId.toLowerCase().startsWith(lang),
            )
            .localeId;
      } catch (_) {}
    }

    return _availableLocales.first.localeId;
  }

  void startListening() {
    if (!_isInitialized) {
      _errorMessage = 'Not initialized';
      notifyListeners();
      return;
    }

    debugPrint('🎤 Start listening: $_currentLocaleId');
    _shouldBeListening = true;
    _recognizedText = '';
    _partialText = '';
    _lastFinalizedText = null;
    _restartCount = 0;
    _lastErrorWasPermanent = false;
    _errorMessage = '';
    _statusMessage = 'Listening...';
    notifyListeners();
    _beginListenSession();
  }

  void _beginListenSession() {
    if (!_shouldBeListening) return;
    _isListening = true;
    _restartCount++;
    debugPrint('🎙️ Session #$_restartCount started');
    notifyListeners();

    _speechToText.listen(
      onResult: _onSpeechResult,
      listenFor: _listenDuration,
      pauseFor: _pauseDuration,
      localeId: _currentLocaleId,
      listenOptions: SpeechListenOptions(
        partialResults: true,
        listenMode: stt.ListenMode.dictation,
        cancelOnError: false,
      ),
    );
  }

  void stopListening() {
    debugPrint('⏹️ Stop (user)');
    _shouldBeListening = false;
    if (_speechToText.isListening) _speechToText.stop();
    _isListening = false;
    _statusMessage = 'Done';
    notifyListeners();
  }

  void cancelListening() {
    debugPrint('⏹️ Cancel');
    _shouldBeListening = false;
    if (_speechToText.isListening) _speechToText.cancel();
    _isListening = false;
    _recognizedText = '';
    _partialText = '';
    _lastFinalizedText = null;
    _statusMessage = 'Cancelled';
  }

  void _onSpeechResult(SpeechRecognitionResult result) {
    final words = result.recognizedWords.trim();

    if (result.finalResult) {
      if (words.isNotEmpty) {
        if (_lastFinalizedText == null) {
          _recognizedText = words;
        } else if (words.length > _lastFinalizedText!.length) {
          final newText = words.substring(_lastFinalizedText!.length).trim();
          if (newText.isNotEmpty) {
            _recognizedText = '${_recognizedText.trim()} $newText';
          }
        } else if (!_recognizedText
            .toLowerCase()
            .contains(words.toLowerCase())) {
          _recognizedText = '${_recognizedText.trim()} $words';
        }
        debugPrint('✅ Final: "$_recognizedText"');
      }
      _lastFinalizedText = words;
      _partialText = '';
    } else {
      _partialText = words;
      if (words.isNotEmpty) debugPrint('⏳ Partial: "$words"');
    }
    notifyListeners();
  }

  void _onSpeechError(SpeechRecognitionError error) {
    _lastErrorWasPermanent =
        error.permanent; // ✅ CRITICAL FIX: Track fatal errors
    debugPrint('⚠️ Error: ${error.errorMsg} (permanent: ${error.permanent})');
    _isListening = false;

    if (error.errorMsg == 'error_client') {
      _errorMessage = 'Speech service error - Use Real Device';
    } else if (error.errorMsg == 'error_speech_timeout') {
      _errorMessage = 'No speech detected';
    } else if (error.errorMsg == 'error_no_match') {
      _errorMessage = 'Speech not recognized';
    } else if (error.errorMsg == 'error_language_not_supported') {
      _errorMessage = 'Locale not supported';
    } else {
      _errorMessage = error.errorMsg;
    }
    _statusMessage = 'Error';
    notifyListeners();
  }

  void _onSpeechStatus(String status) {
    debugPrint(
        '📢 Status: "$status" | isListening: ${_speechToText.isListening}');

    if (status == 'done') {
      _isListening = false;

      if (_shouldBeListening) {
        // ✅ Prevent restart if last error was permanent (e.g., error_client)
        if (_restartCount < _maxRestarts && !_lastErrorWasPermanent) {
          debugPrint('🔄 Auto-restart ($_restartCount/$_maxRestarts)');
          _statusMessage = 'Restarting...';
          notifyListeners();
          Future.delayed(const Duration(milliseconds: 500), () {
            if (_shouldBeListening && _isInitialized) _beginListenSession();
          });
          return;
        }
        _shouldBeListening = false;
        _statusMessage = _lastErrorWasPermanent
            ? 'Service Error (Try Real Device)'
            : 'Stopped';
      } else {
        _statusMessage = 'Done';
      }
      notifyListeners();
    } else if (status == 'notListening' && !_shouldBeListening) {
      _isListening = false;
      notifyListeners();
    }
  }

  // Public helpers
  List<stt.LocaleName> getAvailableIndianLocales() {
    return _availableLocales
        .where((l) => _indianLocales.contains(l.localeId))
        .toList();
  }

  void setIndianLocale(String localeId) {
    final norm = _normalizeLocale(localeId);
    if (_availableLocales
        .any((l) => l.localeId.toLowerCase() == norm.toLowerCase())) {
      _currentLocaleId = norm;
      debugPrint('🔧 Locale set: $_currentLocaleId');
      notifyListeners();
    } else {
      _errorMessage = 'Locale not available';
      notifyListeners();
    }
  }

  Future<void> refreshLocales() async {
    try {
      await Future.delayed(const Duration(milliseconds: 200));
      _availableLocales = await _speechToText.locales();
      if (_isInitialized) _currentLocaleId = _findBestIndianLocale();
      notifyListeners();
    } catch (e) {
      debugPrint('❌ Refresh failed: $e');
    }
  }

  void clearRecognizedText() {
    _recognizedText = '';
    _partialText = '';
    _lastFinalizedText = null;
    notifyListeners();
  }

  // Getters (fully compatible with your UI)
  String get recognizedText {
    if (_partialText.isNotEmpty) {
      return _recognizedText.isEmpty
          ? _partialText
          : '${_recognizedText.trim()} $_partialText';
    }
    return _recognizedText;
  }

  bool get isListening => _isListening;
  bool get isInitialized => _isInitialized;
  String get statusMessage => _statusMessage;
  String get errorMessage => _errorMessage;
  bool get hasPermission => _hasPermission;
  String get currentLocale => _currentLocaleId;
  List<stt.LocaleName> get availableLocales => _availableLocales;

  Future<bool> reinitialize() async {
    _isInitialized = false;
    _availableLocales = [];
    return await initializeSpeech();
  }

  @override
  void dispose() {
    _shouldBeListening = false;
    if (_speechToText.isListening) _speechToText.cancel();
    super.dispose();
  }
}
