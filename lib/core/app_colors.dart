import 'package:flutter/material.dart';

/// Meridian design tokens: crisp neutral surfaces with an indigo brand accent,
/// teal/coral market colours and a distinct hue for every stock.
abstract final class AppColors {
  // Surfaces
  static const ink = Color(0xFF14213D);
  static const canvas = Color(0xFFF6F8FC);
  static const surface = Color(0xFFFFFFFF);
  static const surfaceHigh = Color(0xFFF0F4FA);
  static const border = Color(0xFFDDE5F1);

  // Text
  static const textPrimary = Color(0xFF17233F);
  static const textMuted = Color(0xFF6E7C96);

  // Brand + semantic
  static const gold = Color(0xFF147C78);
  static const cyan = Color(0xFF129B8B);
  static const indigo = Color(0xFF6854D9);
  static const gain = Color(0xFF0CA678);
  static const loss = Color(0xFFE54865);

  /// Hero cards (wallet, portfolio summary).
  static const heroGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFF5146E5), Color(0xFF2379D9), Color(0xFF17A2A4)],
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
