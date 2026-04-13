import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';

class AppTheme {
  static const Color _primaryColor = Color(0xFF2563EB);
  static const Color _secondaryColor = Color(0xFF0D9488);
  static const Color _surfaceColor = Color(0xFFF8FAFC);
  static const Color _errorColor = Color(0xFFEF4444);
  static const Color _darkText = Color(0xFF0F172A);
  static const Color _mediumText = Color(0xFF334155);
  static const Color _lightText = Color(0xFF64748B);

  static ThemeData get lightTheme {
    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.light,
      colorScheme: ColorScheme.light(
        primary: _primaryColor,
        onPrimary: Colors.white,
        secondary: _secondaryColor,
        onSecondary: Colors.white,
        error: _errorColor,
        surface: Colors.white,
        onSurface: _darkText,
        outline: const Color(0xFFE2E8F0),
      ),
      scaffoldBackgroundColor: _surfaceColor,
      appBarTheme: const AppBarTheme(
        elevation: 0,
        centerTitle: false,
        backgroundColor: Colors.white,
        surfaceTintColor: Colors.transparent,
        systemOverlayStyle: SystemUiOverlayStyle(
          statusBarColor: Colors.transparent,
          statusBarIconBrightness: Brightness.dark,
          statusBarBrightness: Brightness.light,
        ),
        iconTheme: IconThemeData(color: _darkText),
        titleTextStyle: TextStyle(
          color: _darkText,
          fontSize: 20,
          fontWeight: FontWeight.w700,
          letterSpacing: -0.5,
        ),
      ),
      cardTheme: CardThemeData(
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: const BorderSide(color: Color(0xFFE2E8F0), width: 1),
        ),
        color: Colors.white,
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: const Color(0xFFF1F5F9),
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide.none,
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide.none,
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: _primaryColor, width: 2),
        ),
        labelStyle: const TextStyle(color: _mediumText, fontSize: 14, fontWeight: FontWeight.w600),
        hintStyle: const TextStyle(color: _lightText, fontSize: 14),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          elevation: 0,
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          backgroundColor: _primaryColor,
          foregroundColor: Colors.white,
          textStyle: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
        ),
      ),
      textTheme: TextTheme(
        displayLarge: GoogleFonts.cairo(fontSize: 32, fontWeight: FontWeight.w800, color: _darkText),
        displayMedium: GoogleFonts.cairo(fontSize: 28, fontWeight: FontWeight.w800, color: _darkText),
        headlineMedium: GoogleFonts.cairo(fontSize: 20, fontWeight: FontWeight.w700, color: _darkText),
        titleLarge: GoogleFonts.tajawal(fontSize: 16, fontWeight: FontWeight.w700, color: _darkText),
        bodyLarge: GoogleFonts.tajawal(fontSize: 16, fontWeight: FontWeight.w500, color: _darkText),
        bodyMedium: GoogleFonts.tajawal(fontSize: 14, fontWeight: FontWeight.w500, color: _mediumText),
        bodySmall: GoogleFonts.tajawal(fontSize: 12, fontWeight: FontWeight.w500, color: _lightText),
      ),
    );
  }

  static ThemeData get darkTheme {
    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      colorScheme: ColorScheme.dark(
        primary: _primaryColor,
        surface: const Color(0xFF0F172A),
        onSurface: Colors.white,
      ),
      scaffoldBackgroundColor: const Color(0xFF020617),
    );
  }
}
