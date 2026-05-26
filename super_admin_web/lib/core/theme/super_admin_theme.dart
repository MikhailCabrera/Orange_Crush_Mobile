import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class SuperAdminTheme {
  static const Color primary = Color(0xFF6200EE); // Deep Purple
  static const Color accent = Color(0xFF03DAC6); // Teal
  static const Color darkBg = Color(0xFF0A0A0B);
  static const Color darkCard = Color(0xFF161618);
  static const Color line = Color(0xFF232325);
  static const Color text = Color(0xFFF1F1F1);
  static const Color muted = Color(0xFF9EA0A5);
  static const Color red = Color(0xFFFF4D4D);
  static const Color green = Color(0xFF00E676);

  static ThemeData darkTheme = ThemeData(
    brightness: Brightness.dark,
    primaryColor: primary,
    scaffoldBackgroundColor: darkBg,
    fontFamily: GoogleFonts.outfit().fontFamily,
    cardTheme: CardThemeData(
      color: darkCard,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: const BorderSide(color: line),
      ),
      elevation: 0,
    ),
    colorScheme: const ColorScheme.dark(
      primary: primary,
      secondary: accent,
      surface: darkCard,
      error: red,
    ),
    textTheme: TextTheme(
      headlineLarge: GoogleFonts.outfit(color: text, fontWeight: FontWeight.bold, fontSize: 32),
      headlineMedium: GoogleFonts.outfit(color: text, fontWeight: FontWeight.bold, fontSize: 24),
      titleLarge: GoogleFonts.outfit(color: text, fontWeight: FontWeight.w600, fontSize: 18),
      bodyMedium: GoogleFonts.outfit(color: muted, fontSize: 14),
      labelSmall: GoogleFonts.outfit(color: muted, fontSize: 10, fontWeight: FontWeight.bold, letterSpacing: 1),
    ),
  );
}
