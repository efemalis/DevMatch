import 'package:flutter/material.dart';

class DmColors {
  // Yüzey Hiyerarşisi (OLED Dark SaaS)
  static const Color bgMain = Color(0xFF0B0D10);
  static const Color bgSecondary = Color(0xFF101318);
  static const Color surface = Color(0xFF171B22);
  static const Color surfaceElevated = Color(0xFF1E232D);
  static const Color glass = Color(0xFF242A33);

  // Rol Vurgu Renkleri
  static const Color devAccent = Color(0xFF22C55E);
  static const Color companyAccent = Color(0xFFFF4D6D);

  // Kanıt Matrisi Durum Renkleri
  static const Color verified = Color(0xFF22C55E);
  static const Color partial = Color(0xFFF59E0B);
  static const Color noEvidence = Color(0xFFEF4444);
  static const Color unverifiable = Color(0xFF6B7280);

  // Metin & Border
  static const Color textPrimary = Color(0xFFE5E7EB);
  static const Color textSecondary = Color(0xFF9CA3AF);
  static const Color textMuted = Color(0xFF6B7280);
  static Color borderSubtle = Colors.white.withValues(alpha: 0.08);
  static Color borderStrong = Colors.white.withValues(alpha: 0.16);

  static Color accentFor(bool isCompany) =>
      isCompany ? companyAccent : devAccent;
}

class DmRadius {
  static const double sm = 10;
  static const double md = 14;
  static const double lg = 18;
  static const double xl = 22;
  static const double pill = 999;
}

class DmSpacing {
  static const double xs = 6;
  static const double sm = 10;
  static const double md = 16;
  static const double lg = 22;
  static const double xl = 32;
}

class DmText {
  static const String fontFamily = 'Outfit';

  static const TextStyle h1 = TextStyle(
    fontFamily: fontFamily,
    fontSize: 28,
    fontWeight: FontWeight.w700,
    color: DmColors.textPrimary,
    letterSpacing: -0.6,
  );

  static const TextStyle h2 = TextStyle(
    fontFamily: fontFamily,
    fontSize: 20,
    fontWeight: FontWeight.w600,
    color: DmColors.textPrimary,
    letterSpacing: -0.3,
  );

  static const TextStyle h3 = TextStyle(
    fontFamily: fontFamily,
    fontSize: 16,
    fontWeight: FontWeight.w600,
    color: DmColors.textPrimary,
  );

  static const TextStyle body = TextStyle(
    fontFamily: fontFamily,
    fontSize: 14,
    fontWeight: FontWeight.w400,
    color: DmColors.textSecondary,
    height: 1.45,
  );

  static const TextStyle caption = TextStyle(
    fontFamily: fontFamily,
    fontSize: 12,
    fontWeight: FontWeight.w500,
    color: DmColors.textMuted,
  );

  static const TextStyle kpi = TextStyle(
    fontFamily: fontFamily,
    fontSize: 26,
    fontWeight: FontWeight.w700,
    color: DmColors.textPrimary,
    letterSpacing: -0.5,
  );
}