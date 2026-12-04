import 'package:flutter/material.dart';

@immutable
class DevMatchTokens extends ThemeExtension<DevMatchTokens> {
  final Color desk;
  final Color page;
  final Color ink;
  final Color mutedInk;
  final Color hairline;
  final Color verified;
  final Color partial;
  final Color notFound;
  final Color unverifiable;

  const DevMatchTokens({
    required this.desk,
    required this.page,
    required this.ink,
    required this.mutedInk,
    required this.hairline,
    required this.verified,
    required this.partial,
    required this.notFound,
    required this.unverifiable,
  });

  static const light = DevMatchTokens(
    desk: Color(0xFFE9ECEF),
    page: Color(0xFFFFFFFF),
    ink: Color(0xFF12161C),
    mutedInk: Color(0xFF5A6472),
    hairline: Color(0xFFD9DDE3),
    verified: Color(0xFF17794F),
    partial: Color(0xFF9A5F00),
    notFound: Color(0xFFB3372B),
    unverifiable: Color(0xFF6B7280),
  );

  static const dark = DevMatchTokens(
    desk: Color(0xFF101722),
    page: Color(0xFF171F2D),
    ink: Color(0xFFE8EAEE),
    mutedInk: Color(0xFF98A2B3),
    hairline: Color(0xFF263041),
    verified: Color(0xFF4CC38A),
    partial: Color(0xFFE3A93B),
    notFound: Color(0xFFF0705F),
    unverifiable: Color(0xFF8B94A5),
  );

  @override
  DevMatchTokens copyWith({
    Color? desk,
    Color? page,
    Color? ink,
    Color? mutedInk,
    Color? hairline,
    Color? verified,
    Color? partial,
    Color? notFound,
    Color? unverifiable,
  }) {
    return DevMatchTokens(
      desk: desk ?? this.desk,
      page: page ?? this.page,
      ink: ink ?? this.ink,
      mutedInk: mutedInk ?? this.mutedInk,
      hairline: hairline ?? this.hairline,
      verified: verified ?? this.verified,
      partial: partial ?? this.partial,
      notFound: notFound ?? this.notFound,
      unverifiable: unverifiable ?? this.unverifiable,
    );
  }

  @override
  DevMatchTokens lerp(ThemeExtension<DevMatchTokens>? other, double t) {
    if (other is! DevMatchTokens) return this;
    return DevMatchTokens(
      desk: Color.lerp(desk, other.desk, t)!,
      page: Color.lerp(page, other.page, t)!,
      ink: Color.lerp(ink, other.ink, t)!,
      mutedInk: Color.lerp(mutedInk, other.mutedInk, t)!,
      hairline: Color.lerp(hairline, other.hairline, t)!,
      verified: Color.lerp(verified, other.verified, t)!,
      partial: Color.lerp(partial, other.partial, t)!,
      notFound: Color.lerp(notFound, other.notFound, t)!,
      unverifiable: Color.lerp(unverifiable, other.unverifiable, t)!,
    );
  }
}

class DevMatchRadius {
  static const double none = 0;
  static const double control = 10;
  static const double sheet = 24;
}

class DevMatchTheme {
  static const String serifFont = 'Newsreader';
  static const String monoFont = 'IBMPlexMono';

  static ThemeData build(Brightness brightness) {
    final tokens = brightness == Brightness.light
        ? DevMatchTokens.light
        : DevMatchTokens.dark;

    final textTheme = TextTheme(
      headlineLarge: TextStyle(
        fontFamily: serifFont,
        fontSize: 30,
        height: 34 / 30,
        fontWeight: FontWeight.w500,
        letterSpacing: -0.4,
        color: tokens.ink,
      ),
      titleLarge: TextStyle(
        fontFamily: serifFont,
        fontSize: 20,
        height: 26 / 20,
        fontWeight: FontWeight.w500,
        letterSpacing: -0.2,
        color: tokens.ink,
      ),
      bodyLarge: TextStyle(
        fontFamily: serifFont,
        fontSize: 17,
        height: 24 / 17,
        fontWeight: FontWeight.w400,
        color: tokens.ink,
      ),
      labelLarge: TextStyle(
        fontFamily: serifFont,
        fontSize: 15,
        height: 20 / 15,
        fontWeight: FontWeight.w600,
        color: tokens.ink,
      ),
      bodyMedium: TextStyle(
        fontFamily: serifFont,
        fontSize: 14,
        height: 20 / 14,
        fontWeight: FontWeight.w400,
        color: tokens.mutedInk,
      ),
      bodySmall: TextStyle(
        fontFamily: monoFont,
        fontSize: 12.5,
        height: 18 / 12.5,
        fontWeight: FontWeight.w400,
        fontFeatures: const [FontFeature.tabularFigures()],
        color: tokens.mutedInk,
      ),
      labelMedium: TextStyle(
        fontFamily: monoFont,
        fontSize: 12.5,
        height: 18 / 12.5,
        fontWeight: FontWeight.w500,
        fontFeatures: const [FontFeature.tabularFigures()],
        color: tokens.ink,
      ),
    );

    return ThemeData(
      useMaterial3: true,
      brightness: brightness,
      scaffoldBackgroundColor: tokens.desk,
      splashFactory: NoSplash.splashFactory,
      highlightColor: const Color(0x00000000),
      dividerColor: tokens.hairline,
      textTheme: textTheme,
      extensions: [tokens],
      colorScheme: ColorScheme(
        brightness: brightness,
        primary: tokens.ink,
        onPrimary: tokens.page,
        secondary: tokens.mutedInk,
        onSecondary: tokens.page,
        error: tokens.notFound,
        onError: tokens.page,
        surface: tokens.page,
        onSurface: tokens.ink,
        outline: tokens.hairline,
      ),
      dividerTheme: DividerThemeData(
        color: tokens.hairline,
        thickness: 1,
        space: 1,
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: tokens.page,
        elevation: 0,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(
            top: Radius.circular(DevMatchRadius.sheet),
          ),
        ),
      ),
    );
  }
}

extension DevMatchContextX on BuildContext {
  DevMatchTokens get tokens => Theme.of(this).extension<DevMatchTokens>()!;
  TextTheme get type => Theme.of(this).textTheme;
}