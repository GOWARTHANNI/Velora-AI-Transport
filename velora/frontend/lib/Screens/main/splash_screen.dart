// lib/screens/main/splash_screen.dart

import 'package:flutter/material.dart';
import 'dart:math';
import 'dart:async';
import '../../utils/navigation_service.dart';
import '../../widgets/backgrounds/logo_design_page.dart';

class SplashScreen extends StatefulWidget {
  final VoidCallback? onNavigate;
  const SplashScreen({super.key, this.onNavigate});
  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen>
    with TickerProviderStateMixin {
  late List<AnimationController> _particleControllers;
  late List<Offset> _particlePositions;
  Timer? _navigationTimer;

  @override
  void initState() {
    super.initState();

    // ✅ FIX 1: Initialize particles FIRST — if this throws,
    // dispose() won't crash on an uninitialised `late` field.
    _particlePositions = List.generate(6, (index) {
      final random = Random(index);
      return Offset(
        random.nextDouble() * 0.8 + 0.1,
        random.nextDouble() * 0.8 + 0.1,
      );
    });

    _particleControllers = List.generate(6, (index) {
      return AnimationController(
        duration: Duration(milliseconds: 2000 + (index * 200)),
        vsync: this,
      )..repeat(reverse: true);
    });

    // ✅ Timer starts AFTER everything else is ready
    _navigationTimer = Timer(const Duration(seconds: 2), () {
      if (!mounted) return;
      if (widget.onNavigate != null) {
        widget.onNavigate!();
      } else {
        Navigator.of(context).pushReplacement(
          veloraRoute(const LogoDesignPage()),
        );
      }
    });
  }

  @override
  void dispose() {
    // ✅ FIX 2: Null the reference after cancel — prevents
    // any stale reference to a cancelled timer lingering in memory.
    _navigationTimer?.cancel();
    _navigationTimer = null;

    for (final controller in _particleControllers) {
      controller.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final screenWidth = MediaQuery.of(context).size.width;
    final screenHeight = MediaQuery.of(context).size.height;

    return Scaffold(
      backgroundColor: const Color(0xFF0d0010),
      body: Stack(
        children: [
          // ✅ FIX 3: Removed pointless SizedBox.shrink() — it was
          // a no-op child in Stack doing absolutely nothing.
          ..._particleControllers.asMap().entries.map((entry) {
            final index = entry.key;
            final controller = entry.value;
            final baseX = _particlePositions[index].dx * screenWidth;
            final baseY = _particlePositions[index].dy * screenHeight;

            return AnimatedBuilder(
              animation: controller,
              builder: (context, child) {
                final value = controller.value;
                final offsetX = sin(value * 2 * pi) * 30;
                final offsetY = cos(value * 2 * pi) * 30;

                return Positioned(
                  left: baseX + offsetX,
                  top: baseY + offsetY,
                  child: Container(
                    width: 4,
                    height: 4,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: const Color(0xFFda70d6)
                          .withValues(alpha: 0.6 + (value * 0.4)),
                      boxShadow: [
                        BoxShadow(
                          color: const Color(0xFFda70d6).withValues(alpha: 0.3),
                          blurRadius: 8,
                          spreadRadius: 2,
                        ),
                      ],
                    ),
                  ),
                );
              },
            );
          }),
        ],
      ),
    );
  }
}
