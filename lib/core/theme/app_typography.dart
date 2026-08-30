import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

/// Typography system for Beyond Words.
///
/// Design decisions:
/// - Inter is the primary font: excellent readability, great for accessibility
/// - OpenDyslexic is available as an accessibility option
/// - Minimum body text size is 16sp (WCAG recommendation)
/// - All sizes support dynamic type scaling
class AppTypography {
  const AppTypography._();

  /// Standard font family name.
  static const String primaryFontFamily = 'Inter';

  /// Accessibility font for dyslexia support.
  static const String dyslexiaFontFamily = 'OpenDyslexic';

  /// Creates a [TextTheme] using Inter (Google Fonts).
  ///
  /// If [useDyslexicFont] is true, switches to OpenDyslexic
  /// for users who benefit from it.
  static TextTheme textTheme({
    bool useDyslexicFont = false,
    double fontScale = 1.0,
  }) {
    final TextTheme base = useDyslexicFont
        ? _dyslexicTextTheme()
        : GoogleFonts.interTextTheme();

    return base.copyWith(
      // Display
      displayLarge: base.displayLarge?.copyWith(
        fontSize: 57.0 * fontScale,
        fontWeight: FontWeight.w400,
        letterSpacing: -0.25,
        height: 1.12,
      ),
      displayMedium: base.displayMedium?.copyWith(
        fontSize: 45.0 * fontScale,
        fontWeight: FontWeight.w400,
        height: 1.16,
      ),
      displaySmall: base.displaySmall?.copyWith(
        fontSize: 36.0 * fontScale,
        fontWeight: FontWeight.w400,
        height: 1.22,
      ),

      // Headline
      headlineLarge: base.headlineLarge?.copyWith(
        fontSize: 32.0 * fontScale,
        fontWeight: FontWeight.w600,
        height: 1.25,
      ),
      headlineMedium: base.headlineMedium?.copyWith(
        fontSize: 28.0 * fontScale,
        fontWeight: FontWeight.w600,
        height: 1.29,
      ),
      headlineSmall: base.headlineSmall?.copyWith(
        fontSize: 24.0 * fontScale,
        fontWeight: FontWeight.w600,
        height: 1.33,
      ),

      // Title
      titleLarge: base.titleLarge?.copyWith(
        fontSize: 22.0 * fontScale,
        fontWeight: FontWeight.w600,
        height: 1.27,
      ),
      titleMedium: base.titleMedium?.copyWith(
        fontSize: 18.0 * fontScale,
        fontWeight: FontWeight.w500,
        letterSpacing: 0.15,
        height: 1.33,
      ),
      titleSmall: base.titleSmall?.copyWith(
        fontSize: 16.0 * fontScale,
        fontWeight: FontWeight.w500,
        letterSpacing: 0.1,
        height: 1.38,
      ),

      // Body (minimum 16sp for accessibility)
      bodyLarge: base.bodyLarge?.copyWith(
        fontSize: 18.0 * fontScale,
        fontWeight: FontWeight.w400,
        letterSpacing: 0.15,
        height: 1.5,
      ),
      bodyMedium: base.bodyMedium?.copyWith(
        fontSize: 16.0 * fontScale,
        fontWeight: FontWeight.w400,
        letterSpacing: 0.25,
        height: 1.5,
      ),
      bodySmall: base.bodySmall?.copyWith(
        fontSize: 14.0 * fontScale,
        fontWeight: FontWeight.w400,
        letterSpacing: 0.4,
        height: 1.43,
      ),

      // Label
      labelLarge: base.labelLarge?.copyWith(
        fontSize: 16.0 * fontScale,
        fontWeight: FontWeight.w500,
        letterSpacing: 0.1,
        height: 1.38,
      ),
      labelMedium: base.labelMedium?.copyWith(
        fontSize: 14.0 * fontScale,
        fontWeight: FontWeight.w500,
        letterSpacing: 0.5,
        height: 1.33,
      ),
      labelSmall: base.labelSmall?.copyWith(
        fontSize: 12.0 * fontScale,
        fontWeight: FontWeight.w500,
        letterSpacing: 0.5,
        height: 1.45,
      ),
    );
  }

  /// Creates a TextTheme using the OpenDyslexic font.
  static TextTheme _dyslexicTextTheme() {
    return const TextTheme(
      displayLarge: TextStyle(fontFamily: dyslexiaFontFamily),
      displayMedium: TextStyle(fontFamily: dyslexiaFontFamily),
      displaySmall: TextStyle(fontFamily: dyslexiaFontFamily),
      headlineLarge: TextStyle(fontFamily: dyslexiaFontFamily),
      headlineMedium: TextStyle(fontFamily: dyslexiaFontFamily),
      headlineSmall: TextStyle(fontFamily: dyslexiaFontFamily),
      titleLarge: TextStyle(fontFamily: dyslexiaFontFamily),
      titleMedium: TextStyle(fontFamily: dyslexiaFontFamily),
      titleSmall: TextStyle(fontFamily: dyslexiaFontFamily),
      bodyLarge: TextStyle(fontFamily: dyslexiaFontFamily),
      bodyMedium: TextStyle(fontFamily: dyslexiaFontFamily),
      bodySmall: TextStyle(fontFamily: dyslexiaFontFamily),
      labelLarge: TextStyle(fontFamily: dyslexiaFontFamily),
      labelMedium: TextStyle(fontFamily: dyslexiaFontFamily),
      labelSmall: TextStyle(fontFamily: dyslexiaFontFamily),
    );
  }
}
