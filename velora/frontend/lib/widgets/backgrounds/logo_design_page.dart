// lib/screens/main/logo_design_page.dart
// VELORA animated logo intro — background provided by GlitterStarBackground.
// The star system that was copy-pasted here has been removed; only the
// bounce animation unique to this screen remains.

import 'dart:async';
import 'dart:math';
import 'package:flutter/material.dart';
import 'glitter_star_background.dart';
import '../../screens/auth/login_page.dart';

class LogoDesignPage extends StatefulWidget {
  const LogoDesignPage({super.key});

  @override
  State<LogoDesignPage> createState() => _LogoDesignPageState();
}

class _LogoDesignPageState extends State<LogoDesignPage>
    with SingleTickerProviderStateMixin {
  // Only the bounce animation belongs to this screen.
  // Stars are handled entirely by GlitterStarBackground.
  late final AnimationController _bounceController;

  @override
  void initState() {
    super.initState();

    _bounceController = AnimationController(
      duration: const Duration(milliseconds: 2000),
      vsync: this,
    )..repeat(reverse: true);

    Timer(const Duration(seconds: 2), () {
      if (mounted) {
        Navigator.of(context).pushReplacement(
          MaterialPageRoute(builder: (_) => const LoginPage()),
        );
      }
    });
  }

  @override
  void dispose() {
    _bounceController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: GlitterStarBackground(
        child: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              _BouncingVeloraText(controller: _bounceController),
              const SizedBox(height: 30),
              const Text(
                'Innovation & Elegance',
                style: TextStyle(
                  color: Color(0xFFfbbf24),
                  fontSize: 14,
                  letterSpacing: 2,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ─── Extracted sub-widget ─────────────────────────────────────────────────────

// Add this OUTSIDE and ABOVE the class
const List<String> _veloraLetters = ['V', 'E', 'L', 'O', 'R', 'A'];

class _BouncingVeloraText extends StatelessWidget {
  static const _gradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFFe6b8ff), Color(0xFFda70d6), Color(0xFF3a1f47)],
    stops: [0.0, 0.5, 1.0],
  );

  final AnimationController controller;
  const _BouncingVeloraText({required this.controller});

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: controller,
      builder: (_, __) {
        final bounce = sin(controller.value * 2 * pi);
        return Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: List.generate(_veloraLetters.length, (i) {
            return Transform.translate(
              offset: Offset(0, bounce * 8),
              child: Transform.scale(
                scale: 1.0 + bounce.abs() * 0.08,
                child: ShaderMask(
                  shaderCallback: (b) => _gradient.createShader(b),
                  child: Text(
                    _veloraLetters[i],
                    style: const TextStyle(
                      fontSize: 60,
                      fontWeight: FontWeight.w900,
                      fontStyle: FontStyle.italic,
                      color: Colors.white,
                      letterSpacing: 2,
                    ),
                  ),
                ),
              ),
            );
          }),
        );
      },
    );
  }
}
