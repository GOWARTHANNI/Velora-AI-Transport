// lib/utils/navigation_service.dart
import 'package:flutter/material.dart';

/// Use instead of MaterialPageRoute everywhere to avoid red flash on transitions.
Route<T> veloraRoute<T>(Widget page) {
  return PageRouteBuilder<T>(
    pageBuilder: (_, __, ___) => page,
    transitionsBuilder: (_, animation, __, child) =>
        FadeTransition(opacity: animation, child: child),
    transitionDuration: const Duration(milliseconds: 300),
    barrierColor: Colors.transparent,
  );
}
