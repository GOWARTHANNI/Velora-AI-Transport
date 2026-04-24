// lib/theme/app_colors.dart
// VELORA App Color Palette

import 'package:flutter/material.dart';

class AppColors {
  // Primary brand colors
  static const Color primary = Color(0xFFda70d6); // Orchid
  static const Color primaryLight = Color(0xFFe6b8ff); // Light purple
  static const Color primaryDark = Color(0xFF3a1f47); // Deep purple

  // Background colors
  static const Color backgroundDark = Color(0xFF0d0010); // Deep dark purple
  static const Color backgroundLight = Color(0xFF1a0a20); // Slightly lighter dark

  // Input field colors
  static const Color inputBackground = Color(0xFF1e1226);
  static const Color inputBackgroundTransparent = Color(0x40FFFFFF);
  static const Color borderEnabled = Color(0xFF3a2545);
  static const Color borderFocused = Color(0xFFda70d6);

  // Text colors
  static const Color primaryText = Color(0xFFFFFFFF);
  static const Color secondaryText = Color(0xFFB8B8B8);
  static const Color hintText = Color(0xFF888888);

  // Status colors
  static const Color success = Color(0xFF22C55E);
  static const Color error = Color(0xFFEF4444);
  static const Color warning = Color(0xFFF59E0B);
  static const Color info = Color(0xFF3B82F6);

  // Gradient colors for buttons and effects
  static const List<Color> primaryGradient = [
    Color(0xFFe6b8ff),
    Color(0xFFda70d6),
  ];

  static const List<Color> shimmerGradient = [
    Color(0xFFec4899),
    Color(0xFFda70d6),
    Color(0xFFa855f7),
  ];

  // Particle/star colors for backgrounds
  static const List<Color> particleColors = [
    Color(0xFFec4899),
    Color(0xFFda70d6),
    Color(0xFFe6b8ff),
    Color(0xFFa855f7),
    Color(0xFF3a1f47),
  ];
}
