import 'package:flutter/material.dart';

class AppTheme {
  static const String fontFamily = 'Outfit';

  // Referanslardaki derin OLED siyah ve katmanlı koyu yüzeyler
  static const Color bgBlack = Color(0xFF070709);
  static const Color surface = Color(0xFF131317);
  static const Color surfaceElevated = Color(0xFF1C1C22);
  static const Color borderSubtle = Color(0x14FFFFFF);

  // Temiz, göz yormayan modern vurgular
  static const Color accentBlue = Color(0xFF3B82F6);
  static const Color accentGreen = Color(0xFF22C55E);
  static const Color accentAmber = Color(0xFFF59E0B);
  static const Color accentRed = Color(0xFFEF4444);

  static const Color textPrimary = Color(0xFFF5F5F7);
  static const Color textSecondary = Color(0xFF8E8E93);
  static const Color textMuted = Color(0xFF5A5A62);

  static Color scoreColor(int score) {
    if (score >= 75) return accentGreen;
    if (score >= 50) return accentAmber;
    return accentRed;
  }

  static ThemeData get darkTheme {
    final base = ThemeData(
      brightness: Brightness.dark,
      fontFamily: fontFamily,
      scaffoldBackgroundColor: bgBlack,
      primaryColor: Colors.white,
      colorScheme: const ColorScheme.dark(
        primary: Colors.white,
        secondary: accentBlue,
        error: accentRed,
        surface: surface,
      ),
      appBarTheme: const AppBarTheme(
        backgroundColor: bgBlack,
        elevation: 0,
        centerTitle: false,
      ),
      useMaterial3: true,
    );

    return base.copyWith(
      textTheme: base.textTheme.apply(fontFamily: fontFamily),
      primaryTextTheme: base.primaryTextTheme.apply(fontFamily: fontFamily),
    );
  }
}