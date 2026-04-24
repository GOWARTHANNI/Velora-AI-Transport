// lib/screens/main/sarvam_voice_screen.dart

import 'package:flutter/material.dart';
import '../../services/sarvam_stt/sarvam_stt_controller.dart';
import '../../widgets/backgrounds/glitter_star_background.dart';
import '../voice_search/voice_search_screen.dart';

class SarvamVoiceScreen extends StatefulWidget {
  const SarvamVoiceScreen({super.key});

  @override
  State<SarvamVoiceScreen> createState() => _SarvamVoiceScreenState();
}

class _SarvamVoiceScreenState extends State<SarvamVoiceScreen> {
  late final SarvamSttController _sarvamController;
  bool _isInitializing = true;
  @override
  void initState() {
    super.initState();
    _sarvamController = SarvamSttController();
    _sarvamController.addListener(_onUpdate);
    _initController();
  }

  Future<void> _initController() async {
    setState(() => _isInitializing = true);
    await _sarvamController.initialize();
    if (mounted) setState(() => _isInitializing = false);
  }

  void _onUpdate() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    _sarvamController.removeListener(_onUpdate);
    _sarvamController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: GlitterStarBackground(
        child: SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const SizedBox(height: 12),

                // ── Top bar ────────────────────────────────────────────────
                Row(
                  children: [
                    IconButton(
                      // 👇 ADD THIS KEY FOR TESTING
                      key: const Key('back_button'),

                      onPressed: () => Navigator.pop(context),
                      icon: const Icon(Icons.arrow_back_ios_new,
                          color: Colors.white70),
                      tooltip: 'Back to Home',
                      iconSize: 22,
                    ),
                    const SizedBox(width: 4),
                    const Text('☁️', style: TextStyle(fontSize: 22)),
                    const SizedBox(width: 8),
                    const Expanded(
                      child: Text(
                        'Sarvam AI Speech-to-Text',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                          color: Colors.white,
                        ),
                      ),
                    ),
                  ],
                ),

                Padding(
                  padding: const EdgeInsets.only(left: 16, top: 4),
                  child: Text(
                    'Record audio → Save locally → Send to Sarvam AI via Python backend',
                    style: TextStyle(
                        fontSize: 12,
                        color: Colors.white.withValues(alpha: 0.5)),
                  ),
                ),

                const SizedBox(height: 28),

                // ── Language picker ────────────────────────────────────────
                Row(
                  children: [
                    Text(
                      'Language:',
                      style: TextStyle(
                          fontSize: 14,
                          color: Colors.white.withValues(alpha: 0.7)),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 14, vertical: 4),
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.08),
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(
                            color:
                                const Color(0xFF00E676).withValues(alpha: 0.3),
                          ),
                        ),
                        child: DropdownButtonHideUnderline(
                          child: DropdownButton<String>(
                            value: _sarvamController.selectedLanguage,
                            dropdownColor: const Color(0xFF1a1a2e),
                            isExpanded: true,
                            icon: const Icon(Icons.arrow_drop_down,
                                color: Color(0xFF00E676)),
                            style: const TextStyle(
                                color: Colors.white, fontSize: 14),
                            items: SarvamSttController
                                .supportedLanguages.entries
                                .map((e) => DropdownMenuItem(
                                    value: e.key, child: Text(e.value)))
                                .toList(),
                            onChanged: (v) {
                              if (v != null) _sarvamController.setLanguage(v);
                            },
                          ),
                        ),
                      ),
                    ),
                  ],
                ),

                const SizedBox(height: 32),

                // ── Record / Transcribe buttons ────────────────────────────
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    _ActionButton(
                      label: _sarvamController.isRecording ? 'Stop' : 'Record',
                      icon: _sarvamController.isRecording
                          ? Icons.stop
                          : Icons.fiber_manual_record,
                      color: _sarvamController.isRecording
                          ? const Color(0xFFFF5252)
                          : const Color(0xFF00E676),
                      isActive: _sarvamController.isRecording,
                      onTap: () async {
                        _sarvamController.isRecording
                            ? await _sarvamController.stopRecording()
                            : await _sarvamController.startRecording();
                      },
                    ),
                    const SizedBox(width: 40),
                    _ActionButton(
                      label: 'Transcribe',
                      icon: Icons.cloud_upload,
                      color: const Color(0xFFFFAB00),
                      isActive: _sarvamController.isTranscribing,
                      isEnabled: _sarvamController.hasRecording &&
                          !_sarvamController.isRecording &&
                          !_sarvamController.isTranscribing,
                      onTap: () async => _sarvamController.sendToSarvamApi(),
                    ),
                  ],
                ),

                // ── Transcribing indicator ─────────────────────────────────
                if (_sarvamController.isTranscribing)
                  const Padding(
                    padding: EdgeInsets.only(top: 16),
                    child: Center(
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          SizedBox(
                            width: 16,
                            height: 16,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Color(0xFFFFAB00),
                            ),
                          ),
                          SizedBox(width: 10),
                          Text(
                            'Sending to Sarvam AI...',
                            style: TextStyle(
                                color: Color(0xFFFFAB00), fontSize: 13),
                          ),
                        ],
                      ),
                    ),
                  ),

                const SizedBox(height: 28),

                // ── Error banner ───────────────────────────────────────────
                if (_sarvamController.errorMessage.isNotEmpty)
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(12),
                    margin: const EdgeInsets.only(bottom: 16),
                    decoration: BoxDecoration(
                      color: const Color(0xFFFF5252).withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(
                          color:
                              const Color(0xFFFF5252).withValues(alpha: 0.4)),
                    ),
                    child: Text(
                      _sarvamController.errorMessage,
                      style: const TextStyle(
                          color: Color(0xFFFF5252), fontSize: 12),
                    ),
                  ),

                // ── Workflow log ───────────────────────────────────────────
                if (_sarvamController.workflowSteps.isNotEmpty) ...[
                  const Text(
                    'Workflow Log:',
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.bold,
                      color: Color(0xFF00E676),
                    ),
                  ),
                  const SizedBox(height: 8),
                  Container(
                    width: double.infinity,
                    height: 160,
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: Colors.black.withValues(alpha: 0.4),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                          color: Colors.white.withValues(alpha: 0.1)),
                    ),
                    child: SingleChildScrollView(
                      reverse: true,
                      child: Text(
                        _sarvamController.workflowSteps.join('\n'),
                        style: TextStyle(
                          fontSize: 11,
                          fontFamily: 'monospace',
                          color: Colors.white.withValues(alpha: 0.7),
                          height: 1.5,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 20),
                ],

                // ── Transcription result ───────────────────────────────────
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    color: Colors.black.withValues(alpha: 0.3),
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(
                      color: const Color(0xFF00E676).withValues(alpha: 0.4),
                      width: 1.5,
                    ),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Sarvam AI Transcription:',
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.bold,
                          color: Color(0xFF00E676),
                        ),
                      ),
                      const SizedBox(height: 12),
                      Text(
                        _sarvamController.transcribedText.isEmpty
                            ? 'Transcription will appear here...'
                            : _sarvamController.transcribedText,
                        style: TextStyle(
                          fontSize: 18,
                          color: _sarvamController.transcribedText.isEmpty
                              ? Colors.white.withValues(alpha: 0.3)
                              : Colors.white,
                          height: 1.5,
                        ),
                      ),
                      if (_sarvamController.transcribedText.isNotEmpty) ...[
                        const SizedBox(height: 12),
                        Align(
                          alignment: Alignment.centerRight,
                          child: GestureDetector(
                            onTap: _sarvamController.clearAll,
                            child: const Text(
                              'Clear',
                              style: TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.bold,
                                color: Color(0xFF00E676),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),

                const SizedBox(height: 24),

                // ── Voice User Search ──────────────────────────────────────
                GestureDetector(
                  onTap: () {
                    Navigator.of(context).push(
                      MaterialPageRoute(
                          builder: (_) => const VoiceSearchScreen()),
                    );
                  },
                  child: Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(
                        vertical: 14, horizontal: 18),
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                        colors: [Color(0xFF7C6EF8), Color(0xFF9B59B6)],
                        begin: Alignment.centerLeft,
                        end: Alignment.centerRight,
                      ),
                      borderRadius: BorderRadius.circular(14),
                      boxShadow: [
                        BoxShadow(
                          color:
                              const Color(0xFF7C6EF8).withValues(alpha: 0.35),
                          blurRadius: 14,
                          offset: const Offset(0, 5),
                        ),
                      ],
                    ),
                    child: const Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.manage_search,
                            color: Colors.white, size: 20),
                        SizedBox(width: 10),
                        // 👇 Make text shrinkable
                        Flexible(
                          child: Text(
                            'Voice User Search',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 15,
                              fontWeight: FontWeight.w600,
                              letterSpacing: 0.3,
                            ),
                            overflow: TextOverflow
                                .ellipsis, // 👈 Handle overflow gracefully
                          ),
                        ),
                        SizedBox(width: 6),
                        Text('→',
                            style:
                                TextStyle(color: Colors.white70, fontSize: 15)),
                      ],
                    ),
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

// ─────────────────────────────────────────────────────────────────────────────
//  Circular action button (Record / Transcribe)
// ─────────────────────────────────────────────────────────────────────────────

class _ActionButton extends StatelessWidget {
  final String label;
  final IconData icon;
  final Color color;
  final bool isActive;
  final bool isEnabled;
  final VoidCallback onTap;

  const _ActionButton({
    required this.label,
    required this.icon,
    required this.color,
    required this.onTap,
    this.isActive = false,
    this.isEnabled = true,
  });

  @override
  Widget build(BuildContext context) {
    final effectiveColor = isEnabled ? color : color.withValues(alpha: 0.3);

    return GestureDetector(
      onTap: isEnabled || isActive ? onTap : null,
      child: Column(
        children: [
          Container(
            width: 64,
            height: 64,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: effectiveColor.withValues(alpha: isActive ? 0.3 : 0.15),
              border: Border.all(color: effectiveColor, width: 2.5),
              boxShadow: isActive
                  ? [
                      BoxShadow(
                        color: effectiveColor.withValues(alpha: 0.4),
                        blurRadius: 16,
                        spreadRadius: 2,
                      ),
                    ]
                  : [],
            ),
            child: Icon(icon, color: effectiveColor, size: 28),
          ),
          const SizedBox(height: 8),
          Text(
            label,
            style: TextStyle(
              fontSize: 12,
              color: effectiveColor,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}
