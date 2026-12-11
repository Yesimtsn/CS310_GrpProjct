import 'package:flutter/material.dart';

/// One colour palette for every screen (2.1 "Design consistency").
class AppColors {
  static const primary = Color(0xFF0B5FA5);
  static const primaryLight = Color(0xFFE3EEF8);
  static const background = Color(0xFFF5F6F8);
  static const surface = Colors.white;
  static const textPrimary = Color(0xFF1F2933);
  static const textSecondary = Color(0xFF6B7280);
  static const border = Color(0xFFE5E7EB);
  static const placeholder = Color(0xFFD1D5DB);
  static const error = Color(0xFFD32F2F);
}

class AppTheme {
  static ThemeData get light => _build(
    ColorScheme.fromSeed(
      seedColor: AppColors.primary,
      primary: AppColors.primary,
      error: AppColors.error,
      surface: AppColors.surface,
    ).copyWith(
      onSurface: AppColors.textPrimary,
      onSurfaceVariant: AppColors.textSecondary,
      outlineVariant: AppColors.border,
      primaryContainer: AppColors.primaryLight,
    ),
    background: AppColors.background,
  );

  static ThemeData get dark => _build(
    ColorScheme.fromSeed(
      seedColor: AppColors.primary,
      brightness: Brightness.dark,
      primary: const Color(0xFF7DB7EA),
      error: const Color(0xFFEF9A9A),
      surface: const Color(0xFF1B1F24),
    ).copyWith(
      onSurface: const Color(0xFFE5E7EB),
      onSurfaceVariant: const Color(0xFF9CA3AF),
      outlineVariant: const Color(0xFF374151),
      primaryContainer: const Color(0xFF1E3A56),
    ),
    background: const Color(0xFF111418),
  );

  static ThemeData _build(ColorScheme scheme, {required Color background}) {
    final rounded = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(12),
    );
    OutlineInputBorder outline(Color c) => OutlineInputBorder(
      borderRadius: BorderRadius.circular(12),
      borderSide: BorderSide(color: c),
    );

    return ThemeData(
      colorScheme: scheme,
      scaffoldBackgroundColor: background,
      fontFamily: 'Poppins',
      appBarTheme: AppBarTheme(
        backgroundColor: scheme.surface,
        foregroundColor: scheme.onSurface,
        elevation: 0,
        scrolledUnderElevation: 0,
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: scheme.surface,
        border: outline(scheme.outlineVariant),
        enabledBorder: outline(scheme.outlineVariant),
        focusedBorder: outline(scheme.primary),
        errorBorder: outline(scheme.error),
        focusedErrorBorder: outline(scheme.error),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          minimumSize: const Size.fromHeight(48),
          shape: rounded,
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          minimumSize: const Size.fromHeight(48),
          shape: rounded,
          side: BorderSide(color: scheme.primary),
        ),
      ),
      cardTheme: CardThemeData(
        color: scheme.surface,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
          side: BorderSide(color: scheme.outlineVariant),
        ),
      ),
    );
  }
}
