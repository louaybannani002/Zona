import 'package:flutter/material.dart';

/// Zona visual theme. Warm, trustworthy palette to match a safety-first app.
class ZonaTheme {
  static const Color primary = Color(0xFF6C4DF6); // violet
  static const Color accent = Color(0xFFFF6584); // coral

  static ThemeData get light => ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(
          seedColor: primary,
          primary: primary,
          secondary: accent,
        ),
        appBarTheme: const AppBarTheme(centerTitle: true),
        filledButtonTheme: FilledButtonThemeData(
          style: FilledButton.styleFrom(
            minimumSize: const Size.fromHeight(52),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(14),
            ),
          ),
        ),
      );
}
