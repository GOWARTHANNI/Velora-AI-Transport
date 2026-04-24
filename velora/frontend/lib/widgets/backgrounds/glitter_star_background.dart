// lib/widgets/backgrounds/glitter_star_background.dart
// Shared animated star background used by every screen in the app.
// Star positions, sizes, timings are generated once via seeded Random —
// no hardcoded arrays needed.

import 'dart:math';
import 'package:flutter/material.dart';

// ─── Data model ───────────────────────────────────────────────────────────────

class _Star {
  final double left; // fraction of screen width
  final double top; // fraction of screen height
  final double size;
  final Color color;
  final int durationMs;
  final int delayMs;

  const _Star({
    required this.left,
    required this.top,
    required this.size,
    required this.color,
    required this.durationMs,
    required this.delayMs,
  });
}

// ─── Constants ────────────────────────────────────────────────────────────────

const int _kStarCount = 40;

const List<Color> _kStarColors = [
  Color(0xFFec4899), // pink
  Color(0xFFa855f7), // violet
  Color(0xFF8b8b9a), // muted grey-blue
];

// Generated once, shared across every rebuild.
final List<_Star> _kStars = List.generate(_kStarCount, (i) {
  // Independent seeds per property so position ↔ timing don't correlate.
  final posRng = Random(i * 31 + 7);
  final sizeRng = Random(i * 53 + 11);
  final timeRng = Random(i * 17 + 3);

  return _Star(
    left: posRng.nextDouble(),
    top: posRng.nextDouble(),
    size: 5.0 + sizeRng.nextDouble() * 2.5, // 5 – 7.5 px
    color: _kStarColors[i % _kStarColors.length],
    durationMs: 1700 + timeRng.nextInt(900), // 1700 – 2600 ms
    delayMs: timeRng.nextInt(1000), // 0 – 999 ms
  );
});

// ─── Widget ───────────────────────────────────────────────────────────────────

/// Full-screen animated star background.
/// Wrap any [Scaffold] body with this widget to apply the shared VELORA look.
///
/// ```dart
/// body: GlitterStarBackground(child: MyPageContent()),
/// ```
class GlitterStarBackground extends StatefulWidget {
  final Widget child;

  const GlitterStarBackground({super.key, required this.child});

  @override
  State<GlitterStarBackground> createState() => _GlitterStarBackgroundState();
}

class _GlitterStarBackgroundState extends State<GlitterStarBackground>
    with TickerProviderStateMixin {
  late final List<AnimationController> _controllers;

  @override
  void initState() {
    super.initState();

    _controllers = List.generate(_kStarCount, (i) {
      final star = _kStars[i];
      // ✅ Stagger via initial value — zero OS timers created
      final initialValue = (star.delayMs / star.durationMs).clamp(0.0, 1.0);
      final ctrl = AnimationController(
        duration: Duration(milliseconds: star.durationMs),
        vsync: this,
        value:
            initialValue, // creates visual stagger without any Future.delayed
      );
      ctrl.repeat(reverse: true);
      return ctrl;
    });
  }

  @override
  void dispose() {
    for (final c in _controllers) {
      c.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      height: double.infinity,
      color: const Color(0xFF0d0010), // deep dark purple
      child: Stack(
        children: [
          ..._buildStars(context),
          widget.child,
        ],
      ),
    );
  }

  List<Widget> _buildStars(BuildContext context) {
    final sz = MediaQuery.of(context).size;

    return List.generate(_kStarCount, (i) {
      final star = _kStars[i];
      return Positioned(
        left: sz.width * star.left,
        top: sz.height * star.top,
        child: AnimatedBuilder(
          animation: _controllers[i],
          builder: (_, __) {
            final v = _controllers[i].value;
            return Transform.scale(
              scale: 0.4 + v * 0.6,
              child: Opacity(
                opacity: 0.2 + v * 0.8,
                child: Transform.rotate(
                  angle: v * 2 * pi,
                  child: CustomPaint(
                    size: Size.square(star.size),
                    painter: _StarPainter(color: star.color),
                  ),
                ),
              ),
            );
          },
        ),
      );
    });
  }
}

// ─── Painter ──────────────────────────────────────────────────────────────────

class _StarPainter extends CustomPainter {
  final Color color;
  const _StarPainter({required this.color});

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..color = color;
    final path = Path();
    final r = size.width / 2;
    final center = Offset(r, r);

    for (int i = 0; i < 5; i++) {
      final angle = (i * 4 * pi) / 5 - pi / 2;
      final pt = center + Offset(cos(angle), sin(angle)) * r;
      i == 0 ? path.moveTo(pt.dx, pt.dy) : path.lineTo(pt.dx, pt.dy);
    }
    path.close();
    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(_StarPainter old) => old.color != color;
}
