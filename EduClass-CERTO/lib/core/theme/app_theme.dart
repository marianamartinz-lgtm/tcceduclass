import 'package:flutter/material.dart';

class AppTheme {
  static const seed = Color(0xFF2166B2);
  static const ink = Color(0xFF173A63);
  static const background = Color(0xFFF3F7FC);
  static ThemeData light() => ThemeData(
    useMaterial3: true,
    colorScheme: ColorScheme.fromSeed(seedColor: seed, brightness: Brightness.light).copyWith(surface: Colors.white, primary: seed, secondary: const Color(0xFF21A6A1)),
    scaffoldBackgroundColor: background,
    textTheme: const TextTheme(
      headlineMedium: TextStyle(color: ink, letterSpacing: -0.5),
      headlineSmall: TextStyle(color: ink, letterSpacing: -0.35),
      titleLarge: TextStyle(color: ink, letterSpacing: -0.2),
      titleMedium: TextStyle(color: ink),
      bodyLarge: TextStyle(height: 1.4),
      bodyMedium: TextStyle(height: 1.4),
    ),
    appBarTheme: const AppBarTheme(centerTitle: false, elevation: 0, backgroundColor: background, foregroundColor: ink),
    inputDecorationTheme: InputDecorationTheme(
      filled: true, fillColor: Colors.white,
      contentPadding: const EdgeInsets.symmetric(horizontal: 15, vertical: 14),
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide.none),
      enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: const BorderSide(color: Color(0xFFDCE5E8))),
      focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: const BorderSide(color: seed, width: 1.5)),
    ),
    cardTheme: CardThemeData(elevation: 0, color: Colors.white, margin: EdgeInsets.zero, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18), side: const BorderSide(color: Color(0xFFE0E8EA)))),
    filledButtonTheme: FilledButtonThemeData(style: FilledButton.styleFrom(shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(13)), padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 13))),
  );
  static ThemeData dark() => ThemeData(
    useMaterial3: true,
    brightness: Brightness.dark,
    colorScheme: ColorScheme.fromSeed(
      seedColor: seed,
      brightness: Brightness.dark,
    ).copyWith(
      primary: const Color(0xFF8DBBFF),
      secondary: const Color(0xFF70D5CC),
      surface: const Color(0xFF19262D),
    ),
    scaffoldBackgroundColor: const Color(0xFF10191F),
    textTheme: ThemeData.dark().textTheme.apply(
      bodyColor: const Color(0xFFE8EEF4),
      displayColor: const Color(0xFFF4F7FA),
    ),
    appBarTheme: const AppBarTheme(
      centerTitle: false,
      elevation: 0,
      backgroundColor: Color(0xFF10191F),
      foregroundColor: Color(0xFFF4F7FA),
    ),
    dividerColor: const Color(0xFF344650),
    iconTheme: const IconThemeData(color: Color(0xFFD7E2EA)),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: const Color(0xFF1D2B33),
      labelStyle: const TextStyle(color: Color(0xFFB8C7D2)),
      hintStyle: const TextStyle(color: Color(0xFF8496A3)),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: Color(0xFF344650)),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: Color(0xFF344650)),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: Color(0xFF8DBBFF), width: 1.5),
      ),
    ),
    cardTheme: CardThemeData(
      elevation: 0,
      color: const Color(0xFF19262D),
      margin: EdgeInsets.zero,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
        side: const BorderSide(color: Color(0xFF2B3C45)),
      ),
    ),
    dialogTheme: const DialogThemeData(
      backgroundColor: Color(0xFF19262D),
      surfaceTintColor: Colors.transparent,
    ),
    snackBarTheme: const SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
      backgroundColor: Color(0xFF263943),
      contentTextStyle: TextStyle(color: Color(0xFFF4F7FA)),
    ),
  );
}
