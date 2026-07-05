import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';

class AppColors {
  AppColors._();
  static const Color maroon      = Color(0xFF3D0027);
  static const Color pink        = Color(0xFFFF4C93);
  static const Color pinkGlow    = Color(0x99FF4C93);
  static const Color background  = Color(0xFFFFF0F5);
  static const Color surface     = Color(0xFFFFFFFF);
  static const Color mutedText   = Color(0xFF9E7B8A);
  static const Color received    = maroon;
  static const Color sent        = pink;
}

List<BoxShadow> glowShadow({double blur = 18, double spread = 1}) => [
  BoxShadow(
    color: AppColors.pink.withValues(alpha: 0.38),
    blurRadius: blur,
    spreadRadius: spread,
    offset: const Offset(0, 6),
  ),
];

// Soft card shadow (no glow)
List<BoxShadow> softShadow() => [
  BoxShadow(
    color: Colors.black.withValues(alpha: 0.08),
    blurRadius: 20,
    spreadRadius: 0,
    offset: const Offset(0, 4),
  ),
];

class AppTheme {
  AppTheme._();

  static void applySystemUI() {
    SystemChrome.setSystemUIOverlayStyle(const SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: Brightness.dark,
    ));
  }

  static ThemeData get theme {
    final base = ThemeData.light(useMaterial3: false);
    final text = GoogleFonts.poppinsTextTheme(base.textTheme);
    return base.copyWith(
      scaffoldBackgroundColor: AppColors.background,
      primaryColor: AppColors.maroon,
      colorScheme: base.colorScheme.copyWith(
        primary: AppColors.maroon,
        secondary: AppColors.pink,
        surface: AppColors.surface,
      ),
      textTheme: text,
      appBarTheme: AppBarTheme(
        backgroundColor: AppColors.maroon,
        foregroundColor: Colors.white,
        elevation: 0,
        centerTitle: true,
        systemOverlayStyle: const SystemUiOverlayStyle(
          statusBarColor: Colors.transparent,
          statusBarIconBrightness: Brightness.light,
        ),
        titleTextStyle: GoogleFonts.poppins(
          color: Colors.white,
          fontSize: 18,
          fontWeight: FontWeight.w600,
          letterSpacing: 0.3,
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: AppColors.maroon,
          foregroundColor: Colors.white,
          padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 16),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(30)),
          elevation: 0,
          textStyle: GoogleFonts.poppins(fontWeight: FontWeight.w600, fontSize: 15),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: Colors.white,
        contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: const BorderSide(color: Color(0xFFEDD5E0)),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: const BorderSide(color: Color(0xFFEDD5E0)),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: const BorderSide(color: AppColors.pink, width: 1.8),
        ),
        prefixIconColor: AppColors.pink,
        labelStyle: const TextStyle(color: AppColors.mutedText),
        hintStyle: const TextStyle(color: AppColors.mutedText),
      ),
      bottomNavigationBarTheme: const BottomNavigationBarThemeData(
        backgroundColor: AppColors.maroon,
        selectedItemColor: AppColors.pink,
        unselectedItemColor: Colors.white54,
        showUnselectedLabels: true,
        type: BottomNavigationBarType.fixed,
        elevation: 0,
      ),
      floatingActionButtonTheme: const FloatingActionButtonThemeData(
        backgroundColor: AppColors.pink,
        foregroundColor: Colors.white,
      ),
      dividerColor: const Color(0xFFEDD5E0),
      cardColor: Colors.white,
    );
  }
}
