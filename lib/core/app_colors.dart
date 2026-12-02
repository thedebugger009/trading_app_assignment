import 'package:flutter/material.dart';

/// Meridian design tokens: crisp neutral surfaces with an indigo brand accent,
/// teal/coral market colours and a distinct hue for every stock.
/// The active palette is changed by the application theme switcher.
abstract final class AppPalette {
  static bool isDark = false;
}

abstract final class AppColors {
  // Surfaces
  static Color get ink => AppPalette.isDark ? const Color(0xFF070D18) : const Color(0xFF14213D);
  static Color get canvas => AppPalette.isDark ? const Color(0xFF0B1220) : const Color(0xFFF6F8FC);
  static Color get surface => AppPalette.isDark ? const Color(0xFF121D31) : const Color(0xFFFFFFFF);
  static Color get surfaceHigh => AppPalette.isDark ? const Color(0xFF1A2841) : const Color(0xFFF0F4FA);
  static Color get border => AppPalette.isDark ? const Color(0xFF2A3A55) : const Color(0xFFDDE5F1);

  // Text
  static Color get textPrimary => AppPalette.isDark ? const Color(0xFFEAF1FC) : const Color(0xFF17233F);
  static Color get textMuted => AppPalette.isDark ? const Color(0xFF9FB1CC) : const Color(0xFF6E7C96);

  // Brand + semantic
  static Color get gold => AppPalette.isDark ? const Color(0xFF31A99D) : const Color(0xFF147C78);
  static Color get cyan => AppPalette.isDark ? const Color(0xFF31C2B4) : const Color(0xFF129B8B);
  static Color get indigo => AppPalette.isDark ? const Color(0xFFA69BFF) : const Color(0xFF6854D9);
  static Color get gain => AppPalette.isDark ? const Color(0xFF34D399) : const Color(0xFF0CA678);
  static Color get loss => AppPalette.isDark ? const Color(0xFFFB7185) : const Color(0xFFE54865);

  /// Hero cards (wallet, portfolio summary).
  static LinearGradient get heroGradient => LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: AppPalette.isDark
        ? const [Color(0xFF39327C), Color(0xFF145D7A), Color(0xFF126561)]
        : const [Color(0xFF5146E5), Color(0xFF2379D9), Color(0xFF17A2A4)],
  );

  static const _stockColors = <String, Color>{
    'RELIANCE': Color(0xFF5B9DFF),
    'TCS': Color(0xFFB57CFF),
    'INFY': Color(0xFF2EC4B6),
    'HDFCBANK': Color(0xFFFF8A5B),
    'ICICIBANK': Color(0xFFFFB020),
    'SBIN': Color(0xFF38BDF8),
    'ITC': Color(0xFF4ADE80),
    'LT': Color(0xFFF472B6),
    'BHARTIARTL': Color(0xFFFB7185),
    'AXISBANK': Color(0xFFC3E84A),
  };

  /// Every stock gets its own accent so dense lists are easy to scan.
  static Color stockColor(String symbol) => _stockColors[symbol] ?? cyan;
}
