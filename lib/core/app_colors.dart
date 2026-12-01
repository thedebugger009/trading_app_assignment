import 'package:flutter/material.dart';

/// Meridian design tokens: a deep ink-navy base with a gold brand accent,
/// mint/coral market colours and a distinct hue for every stock.
abstract final class AppColors {
  // Surfaces
  static const ink = Color(0xFF080C14);
  static const surface = Color(0xFF0F1524);
  static const surfaceHigh = Color(0xFF172036);
  static const border = Color(0xFF222C47);

  // Text
  static const textPrimary = Color(0xFFEAF0FF);
  static const textMuted = Color(0xFF8391B2);

  // Brand + semantic
  static const gold = Color(0xFFF4B942);
  static const cyan = Color(0xFF38D0EE);
  static const indigo = Color(0xFF3B3FD8);
  static const gain = Color(0xFF1FD6A4);
  static const loss = Color(0xFFFF5C7C);

  /// Hero cards (wallet, portfolio summary).
  static const heroGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFF2B2FA6), Color(0xFF14527F), Color(0xFF0E6B77)],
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
