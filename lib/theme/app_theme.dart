import 'package:flutter/material.dart';

/// One colour palette for every screen (2.1 "Design consistency").
class AppColors {
  // Editorial palette: cream page, brown text, burnt-orange accent.
  // Category colours live in category_style.dart.
  static const primary = Color(0xFFD9572B);
  static const primaryLight = Color(0xFFFDE1D3);
  static const background = Color(0xFFFBF4EE);
  static const surface = Colors.white;
  static const textPrimary = Color(0xFF3B2418);
  static const textSecondary = Color(0xFF8A6553);
  static const border = Color(0xFFEBD9CF);
  static const placeholder = Color(0xFFE8D5CB);
  static const error = Color(0xFFD64545);
}

/// Font families bundled in assets/fonts (see pubspec.yaml).
class AppFonts {
  /// Magazine-style serif for titles and headings.
  static const display = 'PlayfairDisplay';

  /// Clean sans-serif for everything else.
  static const body = 'DMSans';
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
      primary: const Color(0xFFFF9A6B),
      error: const Color(0xFFF08C8C),
      surface: const Color(0xFF241A16),
    ).copyWith(
      onSurface: const Color(0xFFF5E9E1),
      onSurfaceVariant: const Color(0xFFC4A898),
      outlineVariant: const Color(0xFF4A3830),
      primaryContainer: const Color(0xFF4A2618),
    ),
    background: const Color(0xFF17110E),
  );

  static ThemeData _build(ColorScheme scheme, {required Color background}) {
    const pill = StadiumBorder();
    OutlineInputBorder outline(Color c) => OutlineInputBorder(
      borderRadius: BorderRadius.circular(16),
      borderSide: BorderSide(color: c),
    );

    // Body text in DM Sans; titles and headings in bold Playfair Display.
    final base = ThemeData(
      brightness: scheme.brightness,
      fontFamily: AppFonts.body,
    ).textTheme;
    TextStyle? display(TextStyle? s) => s?.copyWith(
      fontFamily: AppFonts.display,
      fontWeight: FontWeight.w700,
      color: scheme.onSurface,
    );
    final textTheme = base
        .copyWith(
          displayLarge: display(base.displayLarge),
          displayMedium: display(base.displayMedium),
          displaySmall: display(base.displaySmall),
          headlineLarge: display(base.headlineLarge),
          headlineMedium: display(base.headlineMedium),
          headlineSmall: display(base.headlineSmall),
          titleLarge: display(base.titleLarge),
          titleMedium: display(base.titleMedium),
        )
        .apply(bodyColor: scheme.onSurface, displayColor: scheme.onSurface);

    return ThemeData(
      colorScheme: scheme,
      scaffoldBackgroundColor: background,
      fontFamily: AppFonts.body,
      textTheme: textTheme,
      appBarTheme: AppBarTheme(
        backgroundColor: background,
        foregroundColor: scheme.onSurface,
        elevation: 0,
        scrolledUnderElevation: 0,
        titleTextStyle: textTheme.titleLarge?.copyWith(
          fontStyle: FontStyle.italic,
        ),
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
          minimumSize: const Size.fromHeight(50),
          shape: pill,
          textStyle: const TextStyle(
            fontFamily: AppFonts.body,
            fontWeight: FontWeight.w700,
            fontSize: 15,
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          minimumSize: const Size.fromHeight(50),
          shape: pill,
          side: BorderSide(color: scheme.primary, width: 1.5),
          textStyle: const TextStyle(
            fontFamily: AppFonts.body,
            fontWeight: FontWeight.w700,
            fontSize: 15,
          ),
        ),
      ),
      chipTheme: const ChipThemeData(shape: StadiumBorder()),
      cardTheme: CardThemeData(
        color: scheme.surface,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(24),
          side: BorderSide(color: scheme.outlineVariant),
        ),
      ),
    );
  }
}
