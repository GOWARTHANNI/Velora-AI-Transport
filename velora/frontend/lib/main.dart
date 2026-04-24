// lib/main.dart
// VELORA App - Main Entry Point

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'Screens/main/splash_screen.dart';
import 'theme/app_colors.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();

  SystemChrome.setSystemUIOverlayStyle(
    const SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: Brightness.light,
      systemNavigationBarColor: AppColors.backgroundDark,
      systemNavigationBarIconBrightness: Brightness.light,
    ),
  );

  runApp(const VeloraApp());
}

class VeloraApp extends StatelessWidget {
  const VeloraApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'VELORA',
      debugShowCheckedModeBanner: false,

      // Fixes red background flash during page transitions
      color: AppColors.backgroundDark,

      theme: ThemeData(
        useMaterial3: true,
        fontFamily: 'Poppins',
        scaffoldBackgroundColor: AppColors.backgroundDark,

        colorScheme: ColorScheme.fromSeed(
          seedColor: AppColors.primary,
          brightness: Brightness.dark,
          // Override error red so it never bleeds into buttons/borders
          error: AppColors.primary,
          onError: Colors.white,
        ),

        // Global ripple → orchid purple, no red anywhere
        splashColor: const Color(0x33da70d6),
        highlightColor: Colors.transparent,
        splashFactory: InkRipple.splashFactory,

        // AppBar back arrow & action icons
        appBarTheme: const AppBarTheme(
          backgroundColor: Colors.transparent,
          elevation: 0,
          shadowColor: Colors.transparent,
          surfaceTintColor: Colors.transparent,
          iconTheme: IconThemeData(color: Colors.white),
          actionsIconTheme: IconThemeData(color: AppColors.primary),
        ),

        // IconButton — back buttons, logout, mic, eye icons, etc.
        iconButtonTheme: IconButtonThemeData(
          style: ButtonStyle(
            overlayColor: WidgetStateProperty.resolveWith((states) {
              if (states.contains(WidgetState.pressed)) {
                return const Color(0x33da70d6);
              }
              if (states.contains(WidgetState.hovered)) {
                return const Color(0x1Ada70d6);
              }
              return Colors.transparent;
            }),
            shadowColor: WidgetStateProperty.all(Colors.transparent),
          ),
        ),

        // ElevatedButton — login, signup, send buttons
        elevatedButtonTheme: ElevatedButtonThemeData(
          style: ButtonStyle(
            overlayColor: WidgetStateProperty.resolveWith((states) {
              if (states.contains(WidgetState.pressed)) {
                return const Color(0x33da70d6);
              }
              return Colors.transparent;
            }),
            shadowColor: WidgetStateProperty.all(Colors.transparent),
          ),
        ),

        // TextButton — Cancel in dialogs, etc.
        textButtonTheme: TextButtonThemeData(
          style: ButtonStyle(
            overlayColor: WidgetStateProperty.resolveWith((states) {
              if (states.contains(WidgetState.pressed)) {
                return const Color(0x33da70d6);
              }
              return Colors.transparent;
            }),
          ),
        ),
      ),
      home: const SplashScreen(),
    );
  }
}
