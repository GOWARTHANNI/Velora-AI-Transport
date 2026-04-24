// lib/screens/voice_search/voice_search_screen.dart
//
// Velora — Voice Search Screen
//
// Standalone UI that uses VoiceSearchController.
// Integrate into sarvam_voice_screen.dart using the provided
// NavigationButton snippet at the bottom of this file.

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../services/voice_search/voice_search_controller.dart';

class VoiceSearchScreen extends StatefulWidget {
  const VoiceSearchScreen({super.key});

  @override
  State<VoiceSearchScreen> createState() => _VoiceSearchScreenState();
}

class _VoiceSearchScreenState extends State<VoiceSearchScreen>
    with TickerProviderStateMixin {
  late AnimationController _pulseController;
  late Animation<double> _pulseAnimation;

  @override
  void initState() {
    super.initState();
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 900),
    )..repeat(reverse: true);

    _pulseAnimation = Tween<double>(begin: 1.0, end: 1.25).animate(
      CurvedAnimation(parent: _pulseController, curve: Curves.easeInOut),
    );

    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<VoiceSearchController>().initialize();
    });
  }

  @override
  void dispose() {
    _pulseController.dispose();
    super.dispose();
  }

  // ── Colours ────────────────────────────────────────────────────────────────
  static const _bgColor = Color(0xFF0F1117);
  static const _cardColor = Color(0xFF1C1F2E);
  static const _accent = Color(0xFF7C6EF8); // purple
  static const _accentGreen = Color(0xFF4CAF50);
  static const _accentRed = Color(0xFFEF5350);
  static const _accentOrange = Color(0xFFFF9800);
  static const _textPrimary = Color(0xFFE8E8F0);
  static const _textSecondary = Color(0xFF8A8A9A);

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(
      create: (_) => VoiceSearchController(),
      child: Consumer<VoiceSearchController>(
        builder: (context, ctrl, _) => Scaffold(
          backgroundColor: _bgColor,
          appBar: _buildAppBar(context, ctrl),
          body: _buildBody(context, ctrl),
        ),
      ),
    );
  }

  PreferredSizeWidget _buildAppBar(
      BuildContext ctx, VoiceSearchController ctrl) {
    return AppBar(
      backgroundColor: _cardColor,
      elevation: 0,
      leading: IconButton(
        icon: const Icon(Icons.arrow_back_ios, color: _textPrimary, size: 18),
        onPressed: () => Navigator.of(ctx).maybePop(),
      ),
      title: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(6),
            decoration: BoxDecoration(
              color: _accent.withValues(alpha: 0.15),
              borderRadius: BorderRadius.circular(8),
            ),
            child: const Icon(Icons.manage_search, color: _accent, size: 18),
          ),
          const SizedBox(width: 10),
          const Text(
            'Voice Search',
            style: TextStyle(
              color: _textPrimary,
              fontSize: 17,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
      actions: [
        // Language picker
        PopupMenuButton<String>(
          icon: Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
            decoration: BoxDecoration(
              color: _accent.withValues(alpha: 0.15),
              borderRadius: BorderRadius.circular(6),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.language, color: _accent, size: 14),
                const SizedBox(width: 4),
                Text(
                  ctrl.selectedLanguage.split('-').first.toUpperCase(),
                  style: const TextStyle(
                      color: _accent,
                      fontSize: 12,
                      fontWeight: FontWeight.w600),
                ),
              ],
            ),
          ),
          color: _cardColor,
          onSelected: ctrl.setLanguage,
          itemBuilder: (_) => VoiceSearchController.supportedLanguages.entries
              .map((e) => PopupMenuItem(
                    value: e.key,
                    child: Text(
                      '${e.key}  —  ${e.value}',
                      style: TextStyle(
                        color: e.key == ctrl.selectedLanguage
                            ? _accent
                            : _textPrimary,
                        fontSize: 13,
                      ),
                    ),
                  ))
              .toList(),
        ),
        const SizedBox(width: 6),
      ],
    );
  }

  Widget _buildBody(BuildContext ctx, VoiceSearchController ctrl) {
    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _buildHintCard(),
            const SizedBox(height: 20),
            _buildMicButton(ctrl),
            const SizedBox(height: 20),
            _buildStatusRow(ctrl),
            if (ctrl.errorMessage.isNotEmpty) ...[
              const SizedBox(height: 16),
              _buildErrorCard(ctrl),
            ],
            if (ctrl.lastResult != null) ...[
              const SizedBox(height: 20),
              _buildResultCard(ctrl.lastResult!, ctrl),
            ],
            if (ctrl.lastResult == null && ctrl.errorMessage.isEmpty)
              _buildPlaceholder(),
            const SizedBox(height: 24),
            _buildTerminalLog(ctrl),
          ],
        ),
      ),
    );
  }

  // ── Hint card ──────────────────────────────────────────────────────────────

  Widget _buildHintCard() {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: _accent.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: _accent.withValues(alpha: 0.25)),
      ),
      child: const Row(
        children: [
          Icon(Icons.lightbulb_outline, color: _accent, size: 18),
          SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'How to use',
                  style: TextStyle(
                      color: _accent,
                      fontSize: 12,
                      fontWeight: FontWeight.w700),
                ),
                SizedBox(height: 3),
                Text(
                  '"Find John Doe"  •  "Search for Priya"  •  "Is Rahul here?"',
                  style: TextStyle(color: _textSecondary, fontSize: 11.5),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ── Mic button ─────────────────────────────────────────────────────────────

  Widget _buildMicButton(VoiceSearchController ctrl) {
    final busy = ctrl.isProcessing || ctrl.isPlayingAudio;

    Color bgColor;
    Color iconColor;
    IconData icon;
    String label;

    if (ctrl.isRecording) {
      bgColor = _accentRed;
      iconColor = Colors.white;
      icon = Icons.stop_rounded;
      label = 'Tap to stop & search';
    } else if (ctrl.isProcessing) {
      bgColor = _accentOrange;
      iconColor = Colors.white;
      icon = Icons.hourglass_top_rounded;
      label = 'Processing pipeline…';
    } else if (ctrl.isPlayingAudio) {
      bgColor = _accentGreen;
      iconColor = Colors.white;
      icon = Icons.volume_up_rounded;
      label = 'Playing response…';
    } else {
      bgColor = _accent;
      iconColor = Colors.white;
      icon = Icons.mic_rounded;
      label = 'Tap to start recording';
    }

    return Column(
      children: [
        GestureDetector(
          onTap: busy
              ? null
              : ctrl.isRecording
                  ? ctrl.stopRecordingAndSearch
                  : ctrl.startRecording,
          child: AnimatedBuilder(
            animation: _pulseAnimation,
            builder: (_, child) {
              final scale = ctrl.isRecording ? _pulseAnimation.value : 1.0;
              return Transform.scale(
                scale: scale,
                child: Container(
                  width: 90,
                  height: 90,
                  decoration: BoxDecoration(
                    color: bgColor,
                    shape: BoxShape.circle,
                    boxShadow: [
                      BoxShadow(
                        color: bgColor.withValues(alpha: 0.45),
                        blurRadius: 22,
                        spreadRadius: 4,
                      ),
                    ],
                  ),
                  child: busy && !ctrl.isRecording
                      ? const Center(
                          child: SizedBox(
                            width: 28,
                            height: 28,
                            child: CircularProgressIndicator(
                              color: Colors.white,
                              strokeWidth: 2.5,
                            ),
                          ),
                        )
                      : Icon(icon, color: iconColor, size: 38),
                ),
              );
            },
          ),
        ),
        const SizedBox(height: 10),
        Text(
          label,
          style: const TextStyle(color: _textSecondary, fontSize: 12.5),
        ),
        if (ctrl.isPlayingAudio) ...[
          const SizedBox(height: 8),
          TextButton.icon(
            onPressed: ctrl.stopAudio,
            icon: const Icon(Icons.stop_circle_outlined,
                size: 16, color: _accentOrange),
            label: const Text('Stop audio',
                style: TextStyle(color: _accentOrange, fontSize: 12)),
          ),
        ],
      ],
    );
  }

  // ── Status row ─────────────────────────────────────────────────────────────

  Widget _buildStatusRow(VoiceSearchController ctrl) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: _cardColor,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Row(
        children: [
          Container(
            width: 8,
            height: 8,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: ctrl.isRecording
                  ? _accentRed
                  : ctrl.isProcessing
                      ? _accentOrange
                      : ctrl.isPlayingAudio
                          ? _accentGreen
                          : _textSecondary,
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              ctrl.statusMessage,
              style: const TextStyle(color: _textPrimary, fontSize: 13),
            ),
          ),
        ],
      ),
    );
  }

  // ── Error card ─────────────────────────────────────────────────────────────

  Widget _buildErrorCard(VoiceSearchController ctrl) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: _accentRed.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: _accentRed.withValues(alpha: 0.4)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(Icons.error_outline, color: _accentRed, size: 18),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              ctrl.errorMessage,
              style: const TextStyle(
                  color: _accentRed, fontSize: 12.5, height: 1.5),
            ),
          ),
          GestureDetector(
            onTap: ctrl.clearAll,
            child: const Icon(Icons.close, color: _accentRed, size: 16),
          ),
        ],
      ),
    );
  }

  // ── Result card ────────────────────────────────────────────────────────────

  Widget _buildResultCard(
      VoiceSearchResult result, VoiceSearchController ctrl) {
    final found = result.userFound;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: _cardColor,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: found
              ? _accentGreen.withValues(alpha: 0.4)
              : _accentRed.withValues(alpha: 0.3),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header
          Row(
            children: [
              Icon(
                found ? Icons.check_circle : Icons.cancel,
                color: found ? _accentGreen : _accentRed,
                size: 20,
              ),
              const SizedBox(width: 8),
              Text(
                found ? 'User Found' : 'User Not Found',
                style: TextStyle(
                  color: found ? _accentGreen : _accentRed,
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
          const Divider(color: Color(0xFF2A2D3E), height: 20),

          // Transcript
          _infoRow(Icons.record_voice_over, 'Heard', '"${result.transcript}"'),

          if (result.extractedName != null) ...[
            const SizedBox(height: 8),
            _infoRow(
                Icons.person_search, 'Name extracted', result.extractedName!),
          ],

          // User details if found
          if (found && result.user != null) ...[
            const SizedBox(height: 8),
            _infoRow(Icons.badge_outlined, 'Full name',
                result.user!['full_name'] ?? '—'),
            const SizedBox(height: 8),
            _infoRow(
                Icons.email_outlined, 'Email', result.user!['email'] ?? '—'),
            const SizedBox(height: 8),
            _infoRow(
              Icons.circle,
              'Status',
              result.user!['is_active'] == true ? 'Active ✓' : 'Inactive ✗',
              valueColor:
                  result.user!['is_active'] == true ? _accentGreen : _accentRed,
            ),
          ],

          const Divider(color: Color(0xFF2A2D3E), height: 20),

          // AI Response text
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Icon(Icons.smart_toy_outlined, color: _accent, size: 15),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  result.responseText,
                  style: const TextStyle(
                    color: _textPrimary,
                    fontSize: 13,
                    height: 1.5,
                    fontStyle: FontStyle.italic,
                  ),
                ),
              ),
            ],
          ),

          if (result.audioAvailable) ...[
            const SizedBox(height: 10),
            Row(
              children: [
                Icon(
                  ctrl.isPlayingAudio
                      ? Icons.volume_up
                      : Icons.volume_up_outlined,
                  color: _accentGreen,
                  size: 14,
                ),
                const SizedBox(width: 6),
                Text(
                  ctrl.isPlayingAudio
                      ? 'Playing audio response…'
                      : 'Audio response played',
                  style: const TextStyle(color: _accentGreen, fontSize: 11.5),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }

  Widget _infoRow(IconData icon, String label, String value,
      {Color? valueColor}) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, color: _textSecondary, size: 13),
        const SizedBox(width: 8),
        Text('$label: ',
            style: const TextStyle(color: _textSecondary, fontSize: 12)),
        Expanded(
          child: Text(
            value,
            style: TextStyle(
              color: valueColor ?? _textPrimary,
              fontSize: 12,
              fontWeight: FontWeight.w500,
            ),
          ),
        ),
      ],
    );
  }

  // ── Placeholder ────────────────────────────────────────────────────────────

  Widget _buildPlaceholder() {
    return const Padding(
      padding: EdgeInsets.symmetric(vertical: 32),
      child: Column(
        children: [
          Icon(Icons.search_off, color: Color(0xFF3A3D50), size: 52),
          SizedBox(height: 12),
          Text(
            'No search result yet',
            style: TextStyle(color: Color(0xFF4A4D60), fontSize: 14),
          ),
          SizedBox(height: 6),
          Text(
            'Record your voice to search for a user',
            style: TextStyle(color: Color(0xFF3A3D50), fontSize: 12),
          ),
        ],
      ),
    );
  }

  // ── Terminal log ───────────────────────────────────────────────────────────

  Widget _buildTerminalLog(VoiceSearchController ctrl) {
    if (ctrl.terminalLog.isEmpty) return const SizedBox.shrink();

    return Container(
      decoration: BoxDecoration(
        color: const Color(0xFF0A0C10),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFF2A2D3E)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Header
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
            decoration: const BoxDecoration(
              color: Color(0xFF13151E),
              borderRadius: BorderRadius.only(
                topLeft: Radius.circular(12),
                topRight: Radius.circular(12),
              ),
            ),
            child: Row(
              children: [
                const Icon(Icons.terminal, color: _accent, size: 14),
                const SizedBox(width: 8),
                const Text(
                  'Terminal Log',
                  style: TextStyle(
                      color: _accent,
                      fontSize: 12,
                      fontWeight: FontWeight.w600),
                ),
                const Spacer(),
                GestureDetector(
                  onTap: ctrl.clearAll,
                  child: const Text(
                    'Clear',
                    style: TextStyle(color: _textSecondary, fontSize: 11),
                  ),
                ),
              ],
            ),
          ),
          // Log entries
          ConstrainedBox(
            constraints: const BoxConstraints(maxHeight: 220),
            child: ListView.builder(
              padding: const EdgeInsets.all(12),
              reverse: true,
              itemCount: ctrl.terminalLog.length,
              itemBuilder: (_, i) {
                final line = ctrl.terminalLog[ctrl.terminalLog.length - 1 - i];
                return Text(
                  line,
                  style: const TextStyle(
                    color: Color(0xFF8FD88F),
                    fontSize: 10.5,
                    fontFamily: 'monospace',
                    height: 1.6,
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
