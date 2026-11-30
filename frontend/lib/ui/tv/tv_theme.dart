import 'package:flutter/material.dart';

/// Joyn-inspirierte Leanback-Palette. Nur UI - keine Services/Logik.
abstract final class FlixamTvTheme {
  static const Color canvas = Color(0xFF0D0F14);
  static const Color surface = Color(0xFF161922);
  static const Color elevated = Color(0xFF1E222E);
  static const Color rail = Color(0xF212151E); // 92 % Opazitaet
  static const Color lime = Color(0xFFC8FF00);
  static const Color cyan = Color(0xFF00E5FF);
  static const Color wireguard = Color(0xFF00E676);
  static const Color textPrimary = Colors.white;
  static const Color textSecondary = Color(0xFF9BA1B0);
  static const Color badge = Color(0xFF252A38);
  static const Color badgeBorder = Color(0x1FFFFFFF);

  static ThemeData theme() => ThemeData(
        brightness: Brightness.dark,
        scaffoldBackgroundColor: canvas,
        canvasColor: canvas,
        cardColor: surface,
        dialogTheme: DialogThemeData(backgroundColor: elevated),
        colorScheme: const ColorScheme.dark(
          primary: lime,
          secondary: cyan,
          surface: surface,
          onSurface: textPrimary,
        ),
        textTheme: const TextTheme(
          headlineLarge: TextStyle(
              color: textPrimary, fontSize: 44, fontWeight: FontWeight.w800),
          titleLarge: TextStyle(
              color: textPrimary, fontSize: 24, fontWeight: FontWeight.w700),
          bodyMedium: TextStyle(color: textPrimary, fontSize: 14),
          bodySmall: TextStyle(color: textSecondary, fontSize: 12),
        ),
      );

  static BoxDecoration badgeBox() => BoxDecoration(
        color: badge,
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: badgeBorder, width: 1),
      );

  static BoxShadow limeGlow() => const BoxShadow(
        color: Color(0x59C8FF00),
        blurRadius: 24,
        spreadRadius: 0,
      );
}
