import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'app_colors.dart';

class AppTheme {
  static ThemeData get light {
    return ThemeData(
      useMaterial3: true,
      colorScheme: ColorScheme.fromSeed(seedColor: AppColors.primary),
      scaffoldBackgroundColor: Colors.white,

      // Fonts from your design system: Mulish (headings), Instrument Sans (body)
      // Body font (Instrument Sans) for the whole app
      fontFamily: GoogleFonts.instrumentSans().fontFamily,

      // Heading styles (Mulish) from your design system
      textTheme: TextTheme(
        titleLarge: GoogleFonts.mulish(
            fontSize: 22, fontWeight: FontWeight.w800, color: AppColors.textDark),
        titleMedium: GoogleFonts.mulish(
            fontSize: 16, fontWeight: FontWeight.w700, color: AppColors.textDark),
      ),
      // Every ElevatedButton in the app gets this look automatically
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: AppColors.primary,
          foregroundColor: Colors.white,
          minimumSize: const Size.fromHeight(50),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        ),
      ),

      // Every TextField gets this look automatically
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: AppColors.surfaceLow,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: AppColors.outline),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: AppColors.primary, width: 1.6),
        ),
      ),
    );
  }
}
