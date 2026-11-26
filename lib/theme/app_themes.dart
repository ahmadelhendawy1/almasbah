/// App Theme System
/// 6 beautiful themes matching the original web app
library;

import 'package:flutter/material.dart';

enum AppTheme { neon, tropical, corporate, islamic }

class AppThemeData {
  final Color bgPrimary;
  final Color bgGradient1;
  final Color bgGradient2;
  final Color glassBg;
  final Color glassBorder;
  final Color textPrimary;
  final Color textSecondary;
  final Color accentPrimary;
  final Color accentSecondary;
  final Color orbGradient1;
  final Color orbGradient2;
  final Color progressColor;
  final Color successColor;
  final Brightness brightness;

  const AppThemeData({
    required this.bgPrimary,
    required this.bgGradient1,
    required this.bgGradient2,
    required this.glassBg,
    required this.glassBorder,
    required this.textPrimary,
    required this.textSecondary,
    required this.accentPrimary,
    required this.accentSecondary,
    required this.orbGradient1,
    required this.orbGradient2,
    required this.progressColor,
    required this.successColor,
    required this.brightness,
  });
}

class AppThemes {
  static const Map<AppTheme, AppThemeData> _themeData = {
    AppTheme.neon: AppThemeData(
      bgPrimary: Color(0xFF0A0E1A),
      bgGradient1: Color(0x1400FFFF),
      bgGradient2: Color(0x14FF00FF),
      glassBg: Color(0xBF151B2D),
      glassBorder: Color(0x4D00FFFF),
      textPrimary: Color(0xFFE0E7FF),
      textSecondary: Color(0xFF8B9DC3),
      accentPrimary: Color(0xFF00FFFF),
      accentSecondary: Color(0xFFBD00FF),
      orbGradient1: Color(0xFF00FFFF),
      orbGradient2: Color(0xFF0066FF),
      progressColor: Color(0xFF00FFFF),
      successColor: Color(0xFF00FF88),
      brightness: Brightness.dark,
    ),
    AppTheme.tropical: AppThemeData(
      bgPrimary: Color(0xFFFFF9E6),
      bgGradient1: Color(0x26FF6B35),
      bgGradient2: Color(0x2600D9C0),
      glassBg: Color(0xEBFFFFFF),
      glassBorder: Color(0x4DFF6B35),
      textPrimary: Color(0xFF2D3748),
      textSecondary: Color(0xFF4A5568),
      accentPrimary: Color(0xFFFF6B35),
      accentSecondary: Color(0xFFFF1B6B),
      orbGradient1: Color(0xFFFF6B35),
      orbGradient2: Color(0xFFFF1B6B),
      progressColor: Color(0xFF00D9C0),
      successColor: Color(0xFFA6D608),
      brightness: Brightness.light,
    ),
    AppTheme.corporate: AppThemeData(
      bgPrimary: Color(0xFFF7FAFC),
      bgGradient1: Color(0x141E3A5F),
      bgGradient2: Color(0x14D4A574),
      glassBg: Color(0xF2FFFFFF),
      glassBorder: Color(0x80CBD5E0),
      textPrimary: Color(0xFF1E3A5F),
      textSecondary: Color(0xFF4A5568),
      accentPrimary: Color(0xFF1E3A5F),
      accentSecondary: Color(0xFF2C5282),
      orbGradient1: Color(0xFF1E3A5F),
      orbGradient2: Color(0xFF2C5282),
      progressColor: Color(0xFFD4A574),
      successColor: Color(0xFFD4A574),
      brightness: Brightness.light,
    ),
    AppTheme.islamic: AppThemeData(
      bgPrimary: Color(0xFF0D1B2A),
      bgGradient1: Color(0x1AD4AF37),
      bgGradient2: Color(0x1A8B7355),
      glassBg: Color(0xE61B263B),
      glassBorder: Color(0x4DD4AF37),
      textPrimary: Color(0xFFE0E1DD),
      textSecondary: Color(0xFF778DA9),
      accentPrimary: Color(0xFFD4AF37),
      accentSecondary: Color(0xFFC9A227),
      orbGradient1: Color(0xFFD4AF37),
      orbGradient2: Color(0xFF8B7355),
      progressColor: Color(0xFFD4AF37),
      successColor: Color(0xFF4ADE80),
      brightness: Brightness.dark,
    ),
  };

  static AppThemeData getThemeData(AppTheme theme) {
    return _themeData[theme]!;
  }

  static ThemeData getTheme(AppTheme theme) {
    final data = _themeData[theme]!;

    return ThemeData(
      useMaterial3: true,
      brightness: data.brightness,
      scaffoldBackgroundColor: data.bgPrimary,
      primaryColor: data.accentPrimary,
      colorScheme: ColorScheme(
        brightness: data.brightness,
        primary: data.accentPrimary,
        onPrimary: Colors.white,
        secondary: data.accentSecondary,
        onSecondary: Colors.white,
        error: Colors.red,
        onError: Colors.white,
        surface: data.glassBg,
        onSurface: data.textPrimary,
      ),
      textTheme: TextTheme(
        displayLarge: TextStyle(
          fontFamily: 'Amiri',
          fontSize: 32,
          fontWeight: FontWeight.bold,
          color: data.textPrimary,
        ),
        displayMedium: TextStyle(
          fontFamily: 'Amiri',
          fontSize: 28,
          fontWeight: FontWeight.bold,
          color: data.textPrimary,
        ),
        headlineLarge: TextStyle(
          fontFamily: 'Amiri',
          fontSize: 24,
          fontWeight: FontWeight.bold,
          color: data.textPrimary,
        ),
        headlineMedium: TextStyle(
          fontFamily: 'Amiri',
          fontSize: 20,
          fontWeight: FontWeight.w600,
          color: data.textPrimary,
        ),
        bodyLarge: TextStyle(fontSize: 16, color: data.textPrimary),
        bodyMedium: TextStyle(fontSize: 14, color: data.textSecondary),
        labelLarge: TextStyle(
          fontSize: 14,
          fontWeight: FontWeight.w600,
          color: data.textPrimary,
        ),
      ),
      appBarTheme: AppBarTheme(
        backgroundColor: Colors.transparent,
        elevation: 0,
        iconTheme: IconThemeData(color: data.textPrimary),
        titleTextStyle: TextStyle(
          fontFamily: 'Amiri',
          fontSize: 20,
          fontWeight: FontWeight.bold,
          color: data.accentPrimary,
        ),
      ),
      /* cardTheme: removed to prevent type mismatch */
      bottomNavigationBarTheme: BottomNavigationBarThemeData(
        backgroundColor: data.glassBg,
        selectedItemColor: data.accentPrimary,
        unselectedItemColor: data.textSecondary,
        type: BottomNavigationBarType.fixed,
      ),
      floatingActionButtonTheme: FloatingActionButtonThemeData(
        backgroundColor: data.accentPrimary,
        foregroundColor: Colors.white,
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: data.accentPrimary,
          foregroundColor: Colors.white,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: data.glassBg,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: data.glassBorder),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: data.glassBorder),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: data.accentPrimary, width: 2),
        ),
      ),
    );
  }

  static String getThemeName(AppTheme theme) {
    switch (theme) {
      case AppTheme.neon:
        return 'نيون';
      case AppTheme.tropical:
        return 'استوائي';
      case AppTheme.corporate:
        return 'رسمي';
      case AppTheme.islamic:
        return 'إسلامي';
    }
  }
}
