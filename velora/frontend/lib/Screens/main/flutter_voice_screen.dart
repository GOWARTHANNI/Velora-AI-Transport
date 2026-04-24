//flutter_voice_screen.dart
import 'package:flutter/material.dart';
import '../../services/speech_controller.dart';
import '../../widgets/backgrounds/glitter_star_background.dart';

class FlutterVoiceScreen extends StatefulWidget {
  const FlutterVoiceScreen({super.key});

  @override
  State<FlutterVoiceScreen> createState() => _FlutterVoiceScreenState();
}

class _FlutterVoiceScreenState extends State<FlutterVoiceScreen>
    with SingleTickerProviderStateMixin {
  late final SpeechController _speechController;
  late final AnimationController _pulseController;
  bool _isInitializing = true;

  @override
  void initState() {
    super.initState();
    _speechController = SpeechController();
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1200),
    );
    _speechController.addListener(_onControllerUpdate);
    _initializeAll();
  }

  Future<void> _initializeAll() async {
    setState(() => _isInitializing = true);
    await _speechController.requestMicrophonePermission();
    await _speechController.initializeSpeech();
    if (mounted) setState(() => _isInitializing = false);
  }

  void _onControllerUpdate() {
    if (!mounted) return;
    setState(() {});
    if (_speechController.isListening) {
      if (!_pulseController.isAnimating) _pulseController.repeat();
    } else {
      _pulseController
        ..stop()
        ..reset();
    }
  }

  void _toggleListening() {
    _speechController.isListening
        ? _speechController.stopListening()
        : _speechController.startListening();
  }

  @override
  void dispose() {
    _speechController.removeListener(_onControllerUpdate);
    _speechController.dispose();
    _pulseController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: GlitterStarBackground(
        child: SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 24),
            child: Column(
              children: [
                const SizedBox(height: 12),

                // ── Back button ────────────────────────────────────────────
                Align(
                  alignment: Alignment.topLeft,
                  child: IconButton(
                    onPressed: () => Navigator.pop(context),
                    icon: const Icon(Icons.arrow_back_ios_new,
                        color: Colors.white70),
                    tooltip: 'Back to Home',
                    iconSize: 22,
                  ),
                ),

                const SizedBox(height: 8),

                // ── Instruction card ───────────────────────────────────────
                Container(
                  width: double.infinity,
                  padding:
                      const EdgeInsets.symmetric(vertical: 16, horizontal: 20),
                  decoration: BoxDecoration(
                    color: const Color(0xFFE040FB).withValues(alpha: 0.15),
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(
                        color: const Color(0xFFE040FB).withValues(alpha: 0.3)),
                  ),
                  child: Column(
                    children: [
                      const Text(
                        'Tap the mic and speak clearly.',
                        style: TextStyle(
                            fontSize: 16,
                            color: Colors.white,
                            fontWeight: FontWeight.w500),
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: 6),
                      Text(
                        'Language: ${_speechController.currentLocale}',
                        style: const TextStyle(
                          fontSize: 14,
                          color: Color(0xFFFFAB00),
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 40),

                // ── Loading / mic ──────────────────────────────────────────
                if (_isInitializing)
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: 40),
                    child: Column(
                      children: [
                        CircularProgressIndicator(color: Color(0xFFE040FB)),
                        SizedBox(height: 16),
                        Text(
                          'Initializing speech engine...',
                          style: TextStyle(color: Colors.white54, fontSize: 13),
                        ),
                      ],
                    ),
                  )
                else ...[
                  // Pulsing mic button
                  GestureDetector(
                    onTap: _speechController.isInitialized
                        ? _toggleListening
                        : null,
                    child: AnimatedBuilder(
                      animation: _pulseController,
                      builder: (_, __) {
                        final scale = _speechController.isListening
                            ? 1.0 + _pulseController.value * 0.15
                            : 1.0;
                        return Transform.scale(
                          scale: scale,
                          child: Container(
                            width: 140,
                            height: 140,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              gradient: RadialGradient(
                                colors: [
                                  const Color(0xFFE040FB)
                                      .withValues(alpha: 0.3),
                                  const Color(0xFFE040FB)
                                      .withValues(alpha: 0.1),
                                  Colors.transparent,
                                ],
                                stops: const [0.4, 0.7, 1.0],
                              ),
                            ),
                            child: Center(
                              child: Container(
                                width: 90,
                                height: 90,
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  color: const Color(0xFFE040FB)
                                      .withValues(alpha: 0.25),
                                  border: Border.all(
                                      color: const Color(0xFFE040FB), width: 2),
                                  boxShadow: [
                                    BoxShadow(
                                      color: const Color(0xFFE040FB)
                                          .withValues(alpha: 0.4),
                                      blurRadius: 20,
                                      spreadRadius: 4,
                                    ),
                                  ],
                                ),
                                child: Icon(
                                  _speechController.isListening
                                      ? Icons.mic
                                      : Icons.mic_none,
                                  color: Colors.white,
                                  size: 40,
                                ),
                              ),
                            ),
                          ),
                        );
                      },
                    ),
                  ),

                  const SizedBox(height: 12),

                  Text(
                    _speechController.isListening
                        ? 'Listening...'
                        : 'Tap to speak (on-device)',
                    style: TextStyle(
                        fontSize: 13,
                        color: Colors.white.withValues(alpha: 0.5)),
                  ),

                  if (_speechController.errorMessage.isNotEmpty)
                    Padding(
                      padding: const EdgeInsets.only(top: 12),
                      child: Text(
                        _speechController.errorMessage,
                        style: const TextStyle(
                            fontSize: 12, color: Color(0xFFFF5252)),
                        textAlign: TextAlign.center,
                      ),
                    ),
                ],

                const SizedBox(height: 40),

                // ── Transcript box ─────────────────────────────────────────
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    color: Colors.black.withValues(alpha: 0.3),
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(
                      color: const Color(0xFFFFAB00).withValues(alpha: 0.5),
                      width: 1.5,
                    ),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Recognized Text (On-Device):',
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.bold,
                          color: Color(0xFFFFAB00),
                        ),
                      ),
                      const SizedBox(height: 12),
                      Text(
                        _speechController.recognizedText.isEmpty
                            ? 'Your speech will appear here...'
                            : _speechController.recognizedText,
                        style: TextStyle(
                          fontSize: 16,
                          color: _speechController.recognizedText.isEmpty
                              ? Colors.white.withValues(alpha: 0.3)
                              : Colors.white,
                          height: 1.5,
                        ),
                      ),
                      if (_speechController.recognizedText.isNotEmpty) ...[
                        const SizedBox(height: 12),
                        Align(
                          alignment: Alignment.centerRight,
                          child: GestureDetector(
                            onTap: _speechController.clearRecognizedText,
                            child: const Text(
                              'Clear',
                              style: TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.bold,
                                color: Color(0xFFFFAB00),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),

                const SizedBox(height: 30),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
