import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'app_colors.dart';

export 'app_colors.dart';
export 'app_styles.dart';
export 'money.dart';

abstract final class AppTheme {
  static ThemeData light() => _build(false);
  static ThemeData dark() => _build(true);

  static ThemeData _build(bool dark) {
    final canvas = dark ? const Color(0xFF0B1220) : const Color(0xFFF6F8FC);
    final surface = dark ? const Color(0xFF121D31) : Colors.white;
    final surfaceHigh = dark ? const Color(0xFF1A2841) : const Color(0xFFF0F4FA);
    final border = dark ? const Color(0xFF2A3A55) : const Color(0xFFDDE5F1);
    final primaryText = dark ? const Color(0xFFEAF1FC) : const Color(0xFF17233F);
    final mutedText = dark ? const Color(0xFF9FB1CC) : const Color(0xFF6E7C96);
    final accent = dark ? const Color(0xFF31A99D) : const Color(0xFF147C78);
    final cyan = dark ? const Color(0xFF31C2B4) : const Color(0xFF129B8B);
    final loss = dark ? const Color(0xFFFB7185) : const Color(0xFFE54865);
    final scheme = ColorScheme(
      brightness: dark ? Brightness.dark : Brightness.light,
      primary: accent,
      onPrimary: Colors.white,
      secondary: cyan,
      onSecondary: primaryText,
      error: loss,
      onError: Colors.white,
      surface: surface,
      onSurface: primaryText,
      outline: border,
    );
    final base = GoogleFonts.poppinsTextTheme(
      ThemeData(brightness: scheme.brightness, useMaterial3: true).textTheme,
    ).apply(bodyColor: primaryText, displayColor: primaryText);
    OutlineInputBorder outline(Color color, [double width = 1]) =>
        OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: color, width: width),
        );

    return ThemeData(
      useMaterial3: true,
      brightness: scheme.brightness,
      colorScheme: scheme,
      scaffoldBackgroundColor: canvas,
      textTheme: base.copyWith(
        headlineSmall: base.headlineSmall?.copyWith(fontWeight: FontWeight.w800),
        titleLarge: base.titleLarge?.copyWith(
          fontWeight: FontWeight.w800,
          fontSize: 19,
          letterSpacing: -.2,
        ),
        titleMedium: base.titleMedium?.copyWith(fontWeight: FontWeight.w700),
        bodySmall: base.bodySmall?.copyWith(color: mutedText),
      ),
      appBarTheme: AppBarTheme(
        backgroundColor: canvas,
        foregroundColor: primaryText,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        titleTextStyle: TextStyle(
          fontSize: 18,
          fontWeight: FontWeight.w800,
          color: primaryText,
        ),
      ),
      dividerTheme: DividerThemeData(color: border, thickness: 1, space: 1),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: surface,
        elevation: 8,
        shadowColor: Colors.black.withValues(alpha: dark ? .24 : .08),
        surfaceTintColor: Colors.transparent,
        indicatorColor: accent.withValues(alpha: dark ? .25 : .16),
        height: 68,
        labelTextStyle: WidgetStateProperty.resolveWith(
          (states) => TextStyle(
            fontSize: 12,
            fontWeight: states.contains(WidgetState.selected)
                ? FontWeight.w700
                : FontWeight.w500,
            color: states.contains(WidgetState.selected) ? accent : mutedText,
          ),
        ),
        iconTheme: WidgetStateProperty.resolveWith(
          (states) => IconThemeData(
            color: states.contains(WidgetState.selected) ? accent : mutedText,
          ),
        ),
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: surface,
        surfaceTintColor: Colors.transparent,
        showDragHandle: true,
        dragHandleColor: border,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(26)),
        ),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: surface,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: dark ? const Color(0xFF243550) : AppColors.ink,
        contentTextStyle: const TextStyle(color: Colors.white),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: surfaceHigh,
        hintStyle: TextStyle(color: mutedText),
        border: outline(border),
        enabledBorder: outline(border),
        focusedBorder: outline(accent, 1.5),
        errorBorder: outline(loss),
        focusedErrorBorder: outline(loss, 1.5),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          minimumSize: const Size.fromHeight(52),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
          textStyle: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          minimumSize: const Size.fromHeight(48),
          foregroundColor: primaryText,
          side: BorderSide(color: border),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        ),
      ),
    );
  }
}
