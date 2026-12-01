import 'package:flutter/material.dart';
import 'app_colors.dart';

/// Reusable text styles. Numbers use tabular figures so digits do not jiggle
/// while prices tick.
abstract final class AppStyles {
  static const _tabular = [FontFeature.tabularFigures()];

  static const price = TextStyle(
    fontWeight: FontWeight.w700,
    fontSize: 16,
    color: AppColors.textPrimary,
    fontFeatures: _tabular,
  );
  static const symbol = TextStyle(
    fontWeight: FontWeight.w800,
    fontSize: 15,
    letterSpacing: .3,
    color: AppColors.textPrimary,
  );
  static const caption = TextStyle(
    fontSize: 11.5,
    color: AppColors.textMuted,
    fontFeatures: _tabular,
  );
  static const label = TextStyle(
    fontSize: 11,
    fontWeight: FontWeight.w700,
    letterSpacing: 1.4,
    color: AppColors.textMuted,
  );
  static const bigNumber = TextStyle(
    fontSize: 32,
    fontWeight: FontWeight.w800,
    letterSpacing: -.5,
    color: AppColors.textPrimary,
    fontFeatures: _tabular,
  );
  static const number = TextStyle(
    fontWeight: FontWeight.w700,
    color: AppColors.textPrimary,
    fontFeatures: _tabular,
  );
}
