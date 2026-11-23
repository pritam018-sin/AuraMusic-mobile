// Copyright (C) 2026 AuraStudio Corporation • Pritam
// AuraMusic Desktop - Visual Theme & Glassmorphic Styling

import 'package:flutter/material.dart';

class AppTheme {
  static const Color bgDark = Color(0xFF090A0F);
  static const Color bgSurface = Color(0xFF13151F);
  static const Color bgElevated = Color(0xFF1B1E2D);

  static const Color cyanAccent = Color(0xFF00F2FE);
  static const Color blueAccent = Color(0xFF4FACFE);
  static const Color purpleAccent = Color(0xFF9B51E0);
  static const Color pinkAccent = Color(0xFFFF416C);

  static const Color textPrimary = Color(0xFFF0F3F8);
  static const Color textSecondary = Color(0xFF8F98A8);
  static const Color textMuted = Color(0xFF555D6E);

  static const LinearGradient auraGradient = LinearGradient(
    colors: [cyanAccent, blueAccent],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static const LinearGradient purpleGradient = LinearGradient(
    colors: [purpleAccent, blueAccent],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static const LinearGradient fireGradient = LinearGradient(
    colors: [Color(0xFFFF416C), Color(0xFFFF4B2B)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static ThemeData darkTheme = ThemeData(
    brightness: Brightness.dark,
    scaffoldBackgroundColor: bgDark,
    primaryColor: cyanAccent,
    colorScheme: const ColorScheme.dark(
      primary: cyanAccent,
      secondary: blueAccent,
      surface: bgSurface,
    ),
    fontFamily: 'Segoe UI',
    sliderTheme: const SliderThemeData(
      activeTrackColor: cyanAccent,
      inactiveTrackColor: Color(0x33FFFFFF),
      thumbColor: Colors.white,
      thumbShape: RoundSliderThumbShape(enabledThumbRadius: 6),
      trackHeight: 3.5,
      overlayShape: RoundSliderOverlayShape(overlayRadius: 12),
    ),
  );
}
