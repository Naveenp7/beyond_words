import 'package:flutter/material.dart';

import 'app_colors.dart';

/// Accent colour options offered in Settings → Appearance.
class AccentColor {
  const AccentColor(this.name, this.color);
  final String name;
  final Color color;
}

/// Material 3 colour schemes for every theme mode.
class AppColorSchemes {
  const AppColorSchemes._();

  /// Index of the black-and-white accent (the default).
  static const int monoIndex = 0;

  static const List<AccentColor> accents = [
    AccentColor('Monochrome', Color(0xFF111111)),
    AccentColor('Indigo', Color(0xFF4F6BF0)),
    AccentColor('Ocean', Color(0xFF0277BD)),
    AccentColor('Teal', Color(0xFF00897B)),
    AccentColor('Emerald', Color(0xFF2E7D32)),
    AccentColor('Violet', Color(0xFF7E57C2)),
    AccentColor('Rose', Color(0xFFD81B60)),
    AccentColor('Sunset', Color(0xFFEF6C00)),
    AccentColor('Slate', Color(0xFF546E7A)),
  ];

  static Color accentColor(int index) => accents[index.clamp(0, accents.length - 1)].color;

  static bool isMono(int accent) => accent.clamp(0, accents.length - 1) == monoIndex;

  /// Black on white. Red is kept only for errors and urgent alerts.
  static const ColorScheme monoLight = ColorScheme(
    brightness: Brightness.light,
    primary: Color(0xFF111111),
    onPrimary: Colors.white,
    primaryContainer: Color(0xFFE4E4E4),
    onPrimaryContainer: Color(0xFF111111),
    secondary: Color(0xFF3A3A3A),
    onSecondary: Colors.white,
    secondaryContainer: Color(0xFFE0E0E0),
    onSecondaryContainer: Color(0xFF111111),
    tertiary: Color(0xFF555555),
    onTertiary: Colors.white,
    tertiaryContainer: Color(0xFFDADADA),
    onTertiaryContainer: Color(0xFF111111),
    error: Color(0xFFC62828),
    onError: Colors.white,
    errorContainer: Color(0xFFFDE3E3),
    onErrorContainer: Color(0xFF5F0D0D),
    surface: Color(0xFFFAFAFA),
    onSurface: Color(0xFF111111),
    surfaceContainerLowest: Colors.white,
    surfaceContainerLow: Color(0xFFF4F4F4),
    surfaceContainer: Color(0xFFEEEEEE),
    surfaceContainerHigh: Color(0xFFE8E8E8),
    surfaceContainerHighest: Color(0xFFE1E1E1),
    onSurfaceVariant: Color(0xFF4E4E4E),
    outline: Color(0xFF8A8A8A),
    outlineVariant: Color(0xFFD2D2D2),
    shadow: Colors.black,
    scrim: Colors.black,
    inverseSurface: Color(0xFF1C1C1C),
    onInverseSurface: Color(0xFFF2F2F2),
    inversePrimary: Color(0xFFE0E0E0),
  );

  /// The opposite: white on black.
  static const ColorScheme monoDark = ColorScheme(
    brightness: Brightness.dark,
    primary: Color(0xFFF2F2F2),
    onPrimary: Colors.black,
    primaryContainer: Color(0xFF2C2C2C),
    onPrimaryContainer: Color(0xFFF2F2F2),
    secondary: Color(0xFFCFCFCF),
    onSecondary: Colors.black,
    secondaryContainer: Color(0xFF303030),
    onSecondaryContainer: Color(0xFFF2F2F2),
    tertiary: Color(0xFFB0B0B0),
    onTertiary: Colors.black,
    tertiaryContainer: Color(0xFF363636),
    onTertiaryContainer: Color(0xFFF2F2F2),
    error: Color(0xFFFF6B6B),
    onError: Colors.black,
    errorContainer: Color(0xFF4A1212),
    onErrorContainer: Color(0xFFFFDAD6),
    surface: Color(0xFF0B0B0B),
    onSurface: Color(0xFFF2F2F2),
    surfaceContainerLowest: Colors.black,
    surfaceContainerLow: Color(0xFF131313),
    surfaceContainer: Color(0xFF181818),
    surfaceContainerHigh: Color(0xFF202020),
    surfaceContainerHighest: Color(0xFF2A2A2A),
    onSurfaceVariant: Color(0xFFB8B8B8),
    outline: Color(0xFF7A7A7A),
    outlineVariant: Color(0xFF3A3A3A),
    shadow: Colors.black,
    scrim: Colors.black,
    inverseSurface: Color(0xFFF2F2F2),
    onInverseSurface: Color(0xFF111111),
    inversePrimary: Color(0xFF2C2C2C),
  );

  static ColorScheme light(Color seed) => ColorScheme.fromSeed(
    seedColor: seed,
    brightness: Brightness.light,
    surface: const Color(0xFFF8F9FD),
  );

  static ColorScheme dark(Color seed) => ColorScheme.fromSeed(
    seedColor: seed,
    brightness: Brightness.dark,
    surface: const Color(0xFF12141C),
    surfaceContainerLowest: const Color(0xFF0D0F15),
    surfaceContainerLow: const Color(0xFF181B24),
    surfaceContainer: const Color(0xFF1C1F29),
    surfaceContainerHigh: const Color(0xFF232733),
    surfaceContainerHighest: const Color(0xFF2B2F3C),
  );

  /// True-black theme for OLED screens (saves battery during long captioning).
  static ColorScheme amoled(Color seed) => ColorScheme.fromSeed(
    seedColor: seed,
    brightness: Brightness.dark,
    surface: Colors.black,
    surfaceContainerLowest: Colors.black,
    surfaceContainerLow: const Color(0xFF0A0A0A),
    surfaceContainer: const Color(0xFF111111),
    surfaceContainerHigh: const Color(0xFF181818),
    surfaceContainerHighest: const Color(0xFF222222),
  );

  /// Warm paper tones for long reading sessions.
  static ColorScheme sepia(Color seed) => ColorScheme.fromSeed(
    seedColor: const Color(0xFF8B6914),
    brightness: Brightness.light,
    surface: AppColors.sepiaSurface,
    onSurface: AppColors.sepiaText,
    surfaceContainerLowest: const Color(0xFFFFF9EE),
    surfaceContainerLow: const Color(0xFFF7EEDD),
    surfaceContainer: const Color(0xFFF1E7D3),
    surfaceContainerHigh: const Color(0xFFEBE0CA),
    surfaceContainerHighest: const Color(0xFFE4D8C0),
  );

  /// Maximum legibility for low-vision users.
  static const ColorScheme highContrast = ColorScheme(
    brightness: Brightness.dark,
    primary: AppColors.highContrastAccent,
    onPrimary: Colors.black,
    primaryContainer: Color(0xFF3D3D00),
    onPrimaryContainer: AppColors.highContrastAccent,
    secondary: Color(0xFF00FFFF),
    onSecondary: Colors.black,
    secondaryContainer: Color(0xFF003D3D),
    onSecondaryContainer: Color(0xFF00FFFF),
    tertiary: Color(0xFFFF9E40),
    onTertiary: Colors.black,
    tertiaryContainer: Color(0xFF4A2600),
    onTertiaryContainer: Color(0xFFFF9E40),
    error: Color(0xFFFF5252),
    onError: Colors.black,
    errorContainer: Color(0xFF5C0000),
    onErrorContainer: Color(0xFFFFDAD6),
    surface: Colors.black,
    onSurface: Colors.white,
    surfaceContainerLowest: Colors.black,
    surfaceContainerLow: Color(0xFF0F0F0F),
    surfaceContainer: Color(0xFF161616),
    surfaceContainerHigh: Color(0xFF1E1E1E),
    surfaceContainerHighest: Color(0xFF262626),
    onSurfaceVariant: Color(0xFFF0F0F0),
    outline: Colors.white,
    outlineVariant: Color(0xFFBDBDBD),
    shadow: Colors.black,
    scrim: Colors.black,
    inverseSurface: Colors.white,
    onInverseSurface: Colors.black,
    inversePrimary: Color(0xFF5C5C00),
  );
}
