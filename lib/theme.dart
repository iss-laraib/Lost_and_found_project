import 'package:flutter/material.dart';

class AppColors {
  static const navy = Color(0xFF10233F);
  static const navy2 = Color(0xFF172F50);
  static const blue = Color(0xFF315EFB);
  static const teal = Color(0xFF22B8A6);
  static const green = Color(0xFF138A63);
  static const amber = Color(0xFFA96808);
  static const red = Color(0xFFC43D4B);
  static const bgLight = Color(0xFFF3F6FB);
  static const bgDark = Color(0xFF0E1726);
  static const panelDark = Color(0xFF162338);
}

ThemeData buildTheme(Brightness brightness) {
  final dark = brightness == Brightness.dark;
  final scheme = ColorScheme.fromSeed(
    seedColor: AppColors.blue,
    brightness: brightness,
    primary: dark ? const Color(0xFF7C9BFF) : AppColors.blue,
  );
  final radius = BorderRadius.circular(10);
  return ThemeData(
    useMaterial3: true,
    colorScheme: scheme,
    scaffoldBackgroundColor: dark ? AppColors.bgDark : AppColors.bgLight,
    cardTheme: CardThemeData(
      elevation: 0,
      color: dark ? AppColors.panelDark : Colors.white,
      margin: EdgeInsets.zero,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: dark ? const Color(0xFF24344F) : const Color(0xFFE7EBF1)),
      ),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: dark ? const Color(0xFF1B2A42) : const Color(0xFFF8FAFD),
      isDense: true,
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
      border: OutlineInputBorder(borderRadius: radius),
      enabledBorder: OutlineInputBorder(
        borderRadius: radius,
        borderSide: BorderSide(color: dark ? const Color(0xFF2B3D5C) : const Color(0xFFDDE3EC)),
      ),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
        shape: RoundedRectangleBorder(borderRadius: radius),
        textStyle: const TextStyle(fontWeight: FontWeight.w700),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
        shape: RoundedRectangleBorder(borderRadius: radius),
        textStyle: const TextStyle(fontWeight: FontWeight.w600),
      ),
    ),
    snackBarTheme: const SnackBarThemeData(behavior: SnackBarBehavior.floating),
  );
}
