import 'package:flutter/material.dart';

import '../constants/ui_constants.dart';
import 'app_typography.dart';
import 'color_schemes.dart';

/// Represents the available theme modes in the app.
///
/// Extends beyond standard light/dark to include
/// accessibility-focused options.
enum AppThemeMode {
  light,
  dark,
  sepia,
  highContrast,
}

/// Material 3 theme configuration for Beyond Words.
///
/// Design principles:
/// - Large touch targets (min 48dp) for motor accessibility
/// - Rounded corners (12-16dp) for modern, friendly aesthetic
/// - Consistent spacing and sizing via [UIConstants]
/// - Dynamic font scaling support
/// - All components styled for accessibility compliance
class AppTheme {
  const AppTheme._();

  /// Builds a [ThemeData] for the given [mode] and preferences.
  static ThemeData build({
    AppThemeMode mode = AppThemeMode.light,
    bool useDyslexicFont = false,
    double fontScale = 1.0,
  }) {
    final ColorScheme colorScheme = _colorSchemeForMode(mode);
    final TextTheme textTheme = AppTypography.textTheme(
      useDyslexicFont: useDyslexicFont,
      fontScale: fontScale,
    );

    final Brightness brightness =
        mode == AppThemeMode.light || mode == AppThemeMode.sepia
            ? Brightness.light
            : Brightness.dark;

    return ThemeData(
      useMaterial3: true,
      colorScheme: colorScheme,
      brightness: brightness,
      textTheme: textTheme,

      // ── Scaffold ──
      scaffoldBackgroundColor: colorScheme.surface,

      // ── AppBar ──
      appBarTheme: AppBarTheme(
        backgroundColor: colorScheme.surface,
        foregroundColor: colorScheme.onSurface,
        elevation: UIConstants.elevationNone,
        scrolledUnderElevation: UIConstants.elevationSm,
        centerTitle: false,
        titleTextStyle: textTheme.titleLarge?.copyWith(
          color: colorScheme.onSurface,
          fontWeight: FontWeight.w600,
        ),
      ),

      // ── Cards ──
      cardTheme: CardThemeData(
        elevation: UIConstants.elevationSm,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(UIConstants.radiusLg),
        ),
        color: colorScheme.surface,
        surfaceTintColor: colorScheme.primary.withValues(alpha: 0.05),
        margin: const EdgeInsets.symmetric(
          horizontal: UIConstants.spacingLg,
          vertical: UIConstants.spacingSm,
        ),
      ),

      // ── Elevated Buttons ──
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          minimumSize: const Size(
            UIConstants.minTouchTarget,
            UIConstants.minTouchTarget,
          ),
          padding: const EdgeInsets.symmetric(
            horizontal: UIConstants.spacingXl,
            vertical: UIConstants.spacingMd,
          ),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(UIConstants.radiusMd),
          ),
          textStyle: textTheme.labelLarge,
          elevation: UIConstants.elevationSm,
        ),
      ),

      // ── Filled Buttons ──
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          minimumSize: const Size(
            UIConstants.minTouchTarget,
            UIConstants.minTouchTarget,
          ),
          padding: const EdgeInsets.symmetric(
            horizontal: UIConstants.spacingXl,
            vertical: UIConstants.spacingMd,
          ),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(UIConstants.radiusMd),
          ),
          textStyle: textTheme.labelLarge,
        ),
      ),

      // ── Outlined Buttons ──
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          minimumSize: const Size(
            UIConstants.minTouchTarget,
            UIConstants.minTouchTarget,
          ),
          padding: const EdgeInsets.symmetric(
            horizontal: UIConstants.spacingXl,
            vertical: UIConstants.spacingMd,
          ),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(UIConstants.radiusMd),
          ),
          textStyle: textTheme.labelLarge,
        ),
      ),

      // ── Text Buttons ──
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          minimumSize: const Size(
            UIConstants.minTouchTarget,
            UIConstants.minTouchTarget,
          ),
          padding: const EdgeInsets.symmetric(
            horizontal: UIConstants.spacingLg,
            vertical: UIConstants.spacingSm,
          ),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(UIConstants.radiusSm),
          ),
          textStyle: textTheme.labelLarge,
        ),
      ),

      // ── FAB ──
      floatingActionButtonTheme: FloatingActionButtonThemeData(
        backgroundColor: colorScheme.primary,
        foregroundColor: colorScheme.onPrimary,
        elevation: UIConstants.elevationMd,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(UIConstants.radiusLg),
        ),
      ),

      // ── Icon Buttons ──
      iconButtonTheme: IconButtonThemeData(
        style: IconButton.styleFrom(
          minimumSize: const Size(
            UIConstants.iconButtonSize,
            UIConstants.iconButtonSize,
          ),
        ),
      ),

      // ── Bottom Navigation ──
      navigationBarTheme: NavigationBarThemeData(
        height: UIConstants.bottomNavHeight,
        elevation: UIConstants.elevationMd,
        backgroundColor: colorScheme.surface,
        indicatorColor: colorScheme.primaryContainer,
        labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
        labelTextStyle: WidgetStatePropertyAll(
          textTheme.labelMedium?.copyWith(fontWeight: FontWeight.w500),
        ),
      ),

      // ── Input Decoration ──
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: colorScheme.surfaceContainerHighest.withValues(alpha: 0.5),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(UIConstants.radiusMd),
          borderSide: BorderSide.none,
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(UIConstants.radiusMd),
          borderSide: BorderSide(color: colorScheme.outlineVariant),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(UIConstants.radiusMd),
          borderSide: BorderSide(color: colorScheme.primary, width: 2),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(UIConstants.radiusMd),
          borderSide: BorderSide(color: colorScheme.error),
        ),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: UIConstants.spacingLg,
          vertical: UIConstants.spacingMd,
        ),
        hintStyle: textTheme.bodyMedium?.copyWith(
          color: colorScheme.onSurfaceVariant,
        ),
      ),

      // ── Chips ──
      chipTheme: ChipThemeData(
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(UIConstants.radiusSm),
        ),
        padding: const EdgeInsets.symmetric(
          horizontal: UIConstants.spacingMd,
          vertical: UIConstants.spacingXs,
        ),
      ),

      // ── Snackbar ──
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(UIConstants.radiusMd),
        ),
      ),

      // ── Bottom Sheet ──
      bottomSheetTheme: BottomSheetThemeData(
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(
            top: Radius.circular(UIConstants.radiusXl),
          ),
        ),
        backgroundColor: colorScheme.surface,
        showDragHandle: true,
      ),

      // ── Dialog ──
      dialogTheme: DialogThemeData(
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(UIConstants.radiusXl),
        ),
      ),

      // ── Divider ──
      dividerTheme: DividerThemeData(
        color: colorScheme.outlineVariant,
        thickness: 1,
        space: UIConstants.spacingLg,
      ),

      // ── Switch ──
      switchTheme: SwitchThemeData(
        thumbColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) {
            return colorScheme.onPrimary;
          }
          return colorScheme.onSurfaceVariant;
        }),
        trackColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) {
            return colorScheme.primary;
          }
          return colorScheme.surfaceContainerHighest;
        }),
      ),

      // ── Slider ──
      sliderTheme: SliderThemeData(
        activeTrackColor: colorScheme.primary,
        inactiveTrackColor: colorScheme.surfaceContainerHighest,
        thumbColor: colorScheme.primary,
        overlayColor: colorScheme.primary.withValues(alpha: 0.12),
      ),

      // ── Page transitions ──
      pageTransitionsTheme: const PageTransitionsTheme(
        builders: {
          TargetPlatform.android: ZoomPageTransitionsBuilder(),
        },
      ),
    );
  }

  /// Returns the [ColorScheme] for a given [AppThemeMode].
  static ColorScheme _colorSchemeForMode(AppThemeMode mode) {
    return switch (mode) {
      AppThemeMode.light => AppColorSchemes.light,
      AppThemeMode.dark => AppColorSchemes.dark,
      AppThemeMode.sepia => AppColorSchemes.sepia,
      AppThemeMode.highContrast => AppColorSchemes.highContrast,
    };
  }
}
