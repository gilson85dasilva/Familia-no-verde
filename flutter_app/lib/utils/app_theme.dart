import 'package:flutter/material.dart';

class AppTheme {
  static const Color color1 = Color(0xFFF5F2E7);
  static const Color color2 = Color(0xFF13474D);
  static const Color color3 = Color(0xFF2F7B81);
  static const Color color4 = Color(0xFF9CC9C2);
  static const Color color5 = Color(0xFFEAD9B2);
  
  static const Color textMain = Color(0xFF18353A);
  static const Color textSoft = Color(0xFF60797B);
  static const Color textFaint = Color(0xFF829799);
  
  static const Color primary = Color(0xFF2F7B81);
  static const Color primaryStrong = Color(0xFF13474D);
  static const Color accent = Color(0xFF9CC9C2);
  static const Color accentStrong = Color(0xFFD8EEE8);
  static const Color danger = Color(0xFFBB6767);

  static ThemeData get lightTheme {
    return ThemeData(
      useMaterial3: true,
      colorScheme: ColorScheme.light(
        primary: primary,
        secondary: accent,
        error: danger,
        surface: color1,
        onPrimary: Colors.white,
        onSecondary: textMain,
        onError: Colors.white,
        onSurface: textMain,
      ),
      scaffoldBackgroundColor: color1,
      appBarTheme: const AppBarTheme(
        backgroundColor: Colors.transparent,
        elevation: 0,
        iconTheme: IconThemeData(color: textMain),
        titleTextStyle: TextStyle(
          color: textMain,
          fontSize: 20,
          fontWeight: FontWeight.bold,
        ),
      ),
      cardTheme: CardThemeData(
        elevation: 4,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(24),
        ),
        color: Color(0xE6FFFFFF),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: primary,
          foregroundColor: Colors.white,
          elevation: 4,
          padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 16),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: const Color(0xF2FFFFFF),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: const BorderSide(color: Color(0x1C13474D)),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: const BorderSide(color: Color(0x1C13474D)),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: const BorderSide(color: primary, width: 2),
        ),
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
      ),
      textTheme: const TextTheme(
        displayLarge: TextStyle(
          fontSize: 32,
          fontWeight: FontWeight.bold,
          color: textMain,
        ),
        displayMedium: TextStyle(
          fontSize: 28,
          fontWeight: FontWeight.bold,
          color: textMain,
        ),
        displaySmall: TextStyle(
          fontSize: 24,
          fontWeight: FontWeight.bold,
          color: textMain,
        ),
        headlineMedium: TextStyle(
          fontSize: 20,
          fontWeight: FontWeight.bold,
          color: textMain,
        ),
        bodyLarge: TextStyle(
          fontSize: 16,
          color: textMain,
        ),
        bodyMedium: TextStyle(
          fontSize: 14,
          color: textSoft,
        ),
      ),
    );
  }
}
