import 'package:flutter/material.dart';

/// Shared semantic palette. Widgets choose the palette from their current theme.
@immutable
class AppColors {
  const AppColors({
    required this.background,
    required this.surface,
    required this.surfaceLight,
    required this.cardBg,
    required this.primary,
    required this.primaryDark,
    required this.accent,
    required this.liveRed,
    required this.liveGlow,
    required this.completedGray,
    required this.upcomingAmber,
    required this.textPrimary,
    required this.textSecondary,
    required this.textMuted,
    required this.border,
    required this.chipUnselected,
    required this.chipSelected,
    required this.onPrimary,
    required this.onAccent,
    required this.onLive,
    required this.shadow,
  });

  final Color background;
  final Color surface;
  final Color surfaceLight;
  final Color cardBg;
  final Color primary;
  final Color primaryDark;
  final Color accent;
  final Color liveRed;
  final Color liveGlow;
  final Color completedGray;
  final Color upcomingAmber;
  final Color textPrimary;
  final Color textSecondary;
  final Color textMuted;
  final Color border;
  final Color chipUnselected;
  final Color chipSelected;
  final Color onPrimary;
  final Color onAccent;
  final Color onLive;
  final Color shadow;

  static const dark = AppColors(
    background: Color(0xFF0C1412),
    surface: Color(0xFF111D19),
    surfaceLight: Color(0xFF20302A),
    cardBg: Color(0xFF17241F),
    primary: Color(0xFF61E6A1),
    primaryDark: Color(0xFF00C853),
    accent: Color(0xFF38A4DF),
    liveRed: Color(0xFFFF4767),
    liveGlow: Color(0x66FF4767),
    completedGray: Color(0xFFA6B6AE),
    upcomingAmber: Color(0xFFFFB300),
    textPrimary: Color(0xFFFAFAFA),
    textSecondary: Color(0xFFA1A1AA),
    textMuted: Color(0xFF96A99F),
    border: Color(0xFF2D3D35),
    chipUnselected: Color(0xFF27272A),
    chipSelected: Color(0xFF38A4DF),
    onPrimary: Color(0xFF07130C),
    onAccent: Color(0xFF061B29),
    onLive: Color(0xFF24040A),
    shadow: Color(0x4D000000),
  );

  static const light = AppColors(
    background: Color(0xFFF2F6F3),
    surface: Color(0xFFFFFFFF),
    surfaceLight: Color(0xFFE7EFEB),
    cardBg: Color(0xFFFFFFFF),
    primary: Color(0xFF087A44),
    primaryDark: Color(0xFF075F37),
    accent: Color(0xFF0369A1),
    liveRed: Color(0xFFB91C3C),
    liveGlow: Color(0x33B91C3C),
    completedGray: Color(0xFF52525B),
    upcomingAmber: Color(0xFF925500),
    textPrimary: Color(0xFF17251E),
    textSecondary: Color(0xFF374A40),
    textMuted: Color(0xFF53635B),
    border: Color(0xFFD7E0DA),
    chipUnselected: Color(0xFFE7EFEB),
    chipSelected: Color(0xFF0369A1),
    onPrimary: Color(0xFFFFFFFF),
    onAccent: Color(0xFFFFFFFF),
    onLive: Color(0xFFFFFFFF),
    shadow: Color(0x14000000),
  );

  static AppColors of(BuildContext context) =>
      Theme.of(context).brightness == Brightness.dark ? dark : light;
}
