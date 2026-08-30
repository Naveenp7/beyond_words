import 'package:flutter/material.dart';

import 'app_colors.dart';

/// Material 3 ColorScheme definitions for all theme modes.
///
/// Each scheme is hand-tuned for the target visual environment:
/// - Light: Clean, professional, high readability
/// - Dark: Low eye strain, OLED-friendly backgrounds
/// - Sepia: Warm tones for comfortable extended reading
/// - High Contrast: Maximum legibility for visually impaired users
class AppColorSchemes {
  const AppColorSchemes._();

  /// Light theme color scheme.
  static const ColorScheme light = ColorScheme(
    brightness: Brightness.light,
    primary: AppColors.primary,
    onPrimary: AppColors.onPrimary,
    primaryContainer: Color(0xFFDADEFF),
    onPrimaryContainer: Color(0xFF0C1866),
    secondary: AppColors.secondary,
    onSecondary: AppColors.onSecondary,
    secondaryContainer: Color(0xFFCCF2F2),
    onSecondaryContainer: Color(0xFF0A4040),
    tertiary: AppColors.tertiary,
    onTertiary: AppColors.onTertiary,
    tertiaryContainer: Color(0xFFFFDAD4),
    onTertiaryContainer: Color(0xFF3B0907),
    error: AppColors.error,
    onError: Colors.white,
    errorContainer: AppColors.errorLight,
    onErrorContainer: Color(0xFF410002),
    surface: AppColors.surfaceLight,
    onSurface: AppColors.textPrimaryLight,
    surfaceContainerHighest: Color(0xFFE8E9F0),
    onSurfaceVariant: AppColors.textSecondaryLight,
    outline: Color(0xFFC0C3D4),
    outlineVariant: AppColors.dividerLight,
    shadow: Colors.black26,
    scrim: Colors.black54,
    inverseSurface: AppColors.surfaceDark,
    onInverseSurface: AppColors.textPrimaryDark,
    inversePrimary: AppColors.primaryLight,
  );

  /// Dark theme color scheme.
  static const ColorScheme dark = ColorScheme(
    brightness: Brightness.dark,
    primary: AppColors.primaryLight,
    onPrimary: Color(0xFF0C1866),
    primaryContainer: AppColors.primaryDark,
    onPrimaryContainer: Color(0xFFDADEFF),
    secondary: AppColors.secondaryLight,
    onSecondary: Color(0xFF0A4040),
    secondaryContainer: AppColors.secondaryDark,
    onSecondaryContainer: Color(0xFFCCF2F2),
    tertiary: AppColors.tertiaryLight,
    onTertiary: Color(0xFF3B0907),
    tertiaryContainer: AppColors.tertiaryDark,
    onTertiaryContainer: Color(0xFFFFDAD4),
    error: Color(0xFFFFB4AB),
    onError: Color(0xFF690005),
    errorContainer: Color(0xFF93000A),
    onErrorContainer: Color(0xFFFFDAD6),
    surface: AppColors.surfaceDark,
    onSurface: AppColors.textPrimaryDark,
    surfaceContainerHighest: AppColors.surfaceDarkElevated,
    onSurfaceVariant: AppColors.textSecondaryDark,
    outline: Color(0xFF5A5D72),
    outlineVariant: AppColors.dividerDark,
    shadow: Colors.black54,
    scrim: Colors.black87,
    inverseSurface: AppColors.surfaceLight,
    onInverseSurface: AppColors.textPrimaryLight,
    inversePrimary: AppColors.primary,
  );

  /// Sepia theme for comfortable reading sessions.
  static const ColorScheme sepia = ColorScheme(
    brightness: Brightness.light,
    primary: Color(0xFF8B6914),
    onPrimary: Colors.white,
    primaryContainer: Color(0xFFFFDEA1),
    onPrimaryContainer: Color(0xFF2A1F00),
    secondary: Color(0xFF6E5D3A),
    onSecondary: Colors.white,
    secondaryContainer: Color(0xFFF8E1B5),
    onSecondaryContainer: Color(0xFF261A00),
    tertiary: Color(0xFF4E6542),
    onTertiary: Colors.white,
    tertiaryContainer: Color(0xFFD0EBBE),
    onTertiaryContainer: Color(0xFF0C2005),
    error: AppColors.error,
    onError: Colors.white,
    errorContainer: AppColors.errorLight,
    onErrorContainer: Color(0xFF410002),
    surface: AppColors.sepiaSurface,
    onSurface: AppColors.sepiaText,
    surfaceContainerHighest: Color(0xFFEDE3D0),
    onSurfaceVariant: Color(0xFF4E4539),
    outline: Color(0xFF807567),
    outlineVariant: Color(0xFFD2C6B2),
    shadow: Colors.black26,
    scrim: Colors.black54,
    inverseSurface: Color(0xFF342F27),
    onInverseSurface: Color(0xFFF8F0E3),
    inversePrimary: Color(0xFFE5C36C),
  );

  /// High contrast theme for visually impaired users.
  static const ColorScheme highContrast = ColorScheme(
    brightness: Brightness.dark,
    primary: AppColors.highContrastAccent,
    onPrimary: Colors.black,
    primaryContainer: AppColors.highContrastAccent,
    onPrimaryContainer: Colors.black,
    secondary: Color(0xFF00FFFF),
    onSecondary: Colors.black,
    secondaryContainer: Color(0xFF00FFFF),
    onSecondaryContainer: Colors.black,
    tertiary: Color(0xFFFF6600),
    onTertiary: Colors.black,
    tertiaryContainer: Color(0xFFFF6600),
    onTertiaryContainer: Colors.black,
    error: Color(0xFFFF0000),
    onError: Colors.white,
    errorContainer: Color(0xFFFF0000),
    onErrorContainer: Colors.white,
    surface: AppColors.highContrastSurface,
    onSurface: AppColors.highContrastText,
    surfaceContainerHighest: Color(0xFF2A2A2A),
    onSurfaceVariant: Color(0xFFE0E0E0),
    outline: AppColors.highContrastText,
    outlineVariant: Color(0xFF808080),
    shadow: Colors.black,
    scrim: Colors.black,
    inverseSurface: Colors.white,
    onInverseSurface: Colors.black,
    inversePrimary: Color(0xFF333300),
  );
}
