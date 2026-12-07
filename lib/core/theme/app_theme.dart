import 'package:flutter/material.dart';

import '../constants/ui_constants.dart';
import 'app_typography.dart';
import 'color_schemes.dart';

/// Available app themes.
enum AppThemeMode {
  light('Light', Icons.light_mode_rounded),
  dark('Dark', Icons.dark_mode_rounded),
  amoled('AMOLED Black', Icons.contrast_rounded),
  sepia('Sepia', Icons.menu_book_rounded),
  highContrast('High Contrast', Icons.visibility_rounded),
  system('Follow System', Icons.brightness_auto_rounded);

  const AppThemeMode(this.label, this.icon);
  final String label;
  final IconData icon;
}

/// Material 3 theme configuration for Beyond Words.
class AppTheme {
  const AppTheme._();

  /// Resolves [mode] (including `system`) to a concrete theme mode.
  static AppThemeMode resolve(AppThemeMode mode, Brightness platform) {
    if (mode != AppThemeMode.system) return mode;
    return platform == Brightness.dark ? AppThemeMode.dark : AppThemeMode.light;
  }

  static ColorScheme schemeFor(AppThemeMode mode, int accent) {
    final seed = AppColorSchemes.accentColor(accent);
    final mono = AppColorSchemes.isMono(accent);
    return switch (mode) {
      AppThemeMode.light ||
      AppThemeMode.system => mono ? AppColorSchemes.monoLight : AppColorSchemes.light(seed),
      AppThemeMode.dark => mono ? AppColorSchemes.monoDark : AppColorSchemes.dark(seed),
      AppThemeMode.amoled =>
        mono
            ? AppColorSchemes.monoDark.copyWith(
              surface: Colors.black,
              surfaceContainerLow: const Color(0xFF0A0A0A),
              surfaceContainer: const Color(0xFF111111),
              surfaceContainerHigh: const Color(0xFF181818),
              surfaceContainerHighest: const Color(0xFF222222),
            )
            : AppColorSchemes.amoled(seed),
      AppThemeMode.sepia => AppColorSchemes.sepia(seed),
      AppThemeMode.highContrast => AppColorSchemes.highContrast,
    };
  }

  static ThemeData build({
    AppThemeMode mode = AppThemeMode.light,
    int accent = 0,
    bool useDyslexicFont = false,
  }) {
    final colorScheme = schemeFor(mode, accent);
    final isHighContrast = mode == AppThemeMode.highContrast;
    final baseText = AppTypography.textTheme(useDyslexicFont: useDyslexicFont);
    final textTheme = baseText.apply(
      bodyColor: colorScheme.onSurface,
      displayColor: colorScheme.onSurface,
    );
    final radius = BorderRadius.circular(UIConstants.radiusLg);
    final borderSide = BorderSide(
      color:
          isHighContrast ? colorScheme.outline : colorScheme.outlineVariant.withValues(alpha: 0.6),
      width: isHighContrast ? 1.5 : 1,
    );

    return ThemeData(
      useMaterial3: true,
      colorScheme: colorScheme,
      brightness: colorScheme.brightness,
      textTheme: textTheme,
      scaffoldBackgroundColor: colorScheme.surface,
      splashFactory: InkSparkle.splashFactory,
      visualDensity: VisualDensity.standard,

      appBarTheme: AppBarTheme(
        backgroundColor: colorScheme.surface,
        foregroundColor: colorScheme.onSurface,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0.5,
        centerTitle: false,
        titleTextStyle: textTheme.titleLarge?.copyWith(
          fontWeight: FontWeight.w700,
          letterSpacing: -0.2,
        ),
      ),

      cardTheme: CardThemeData(
        elevation: 0,
        margin: EdgeInsets.zero,
        color: colorScheme.surfaceContainerLow,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(borderRadius: radius, side: borderSide),
        clipBehavior: Clip.antiAlias,
      ),

      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          minimumSize: const Size(UIConstants.minTouchTarget, 52),
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(UIConstants.radiusMd + 2),
          ),
          textStyle: textTheme.labelLarge?.copyWith(fontWeight: FontWeight.w600),
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          minimumSize: const Size(UIConstants.minTouchTarget, 52),
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(UIConstants.radiusMd + 2),
          ),
          textStyle: textTheme.labelLarge?.copyWith(fontWeight: FontWeight.w600),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          minimumSize: const Size(UIConstants.minTouchTarget, 52),
          side: borderSide,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(UIConstants.radiusMd + 2),
          ),
          textStyle: textTheme.labelLarge?.copyWith(fontWeight: FontWeight.w600),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          minimumSize: const Size(UIConstants.minTouchTarget, 44),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(UIConstants.radiusSm)),
          textStyle: textTheme.labelLarge?.copyWith(fontWeight: FontWeight.w600),
        ),
      ),
      floatingActionButtonTheme: FloatingActionButtonThemeData(
        backgroundColor: colorScheme.primary,
        foregroundColor: colorScheme.onPrimary,
        elevation: 2,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(UIConstants.radiusLg + 4),
        ),
      ),

      navigationBarTheme: NavigationBarThemeData(
        height: 72,
        elevation: 0,
        backgroundColor: colorScheme.surfaceContainer,
        surfaceTintColor: Colors.transparent,
        indicatorColor: colorScheme.primaryContainer,
        labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
        iconTheme: WidgetStateProperty.resolveWith(
          (s) => IconThemeData(
            size: 24,
            color:
                s.contains(WidgetState.selected)
                    ? colorScheme.onPrimaryContainer
                    : colorScheme.onSurfaceVariant,
          ),
        ),
        labelTextStyle: WidgetStateProperty.resolveWith(
          (s) => textTheme.labelMedium?.copyWith(
            fontWeight: s.contains(WidgetState.selected) ? FontWeight.w700 : FontWeight.w500,
            color:
                s.contains(WidgetState.selected)
                    ? colorScheme.onSurface
                    : colorScheme.onSurfaceVariant,
          ),
        ),
      ),

      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: colorScheme.surfaceContainerHigh,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(UIConstants.radiusLg),
          borderSide: BorderSide.none,
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(UIConstants.radiusLg),
          borderSide: isHighContrast ? borderSide : BorderSide.none,
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(UIConstants.radiusLg),
          borderSide: BorderSide(color: colorScheme.primary, width: 2),
        ),
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        hintStyle: textTheme.bodyMedium?.copyWith(color: colorScheme.onSurfaceVariant),
      ),

      chipTheme: ChipThemeData(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(UIConstants.radiusFull)),
        side: borderSide,
        labelStyle: textTheme.labelLarge,
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      ),

      listTileTheme: ListTileThemeData(
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 2),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(UIConstants.radiusMd)),
        iconColor: colorScheme.onSurfaceVariant,
        titleTextStyle: textTheme.bodyLarge?.copyWith(fontWeight: FontWeight.w600, fontSize: 16),
        subtitleTextStyle: textTheme.bodySmall?.copyWith(color: colorScheme.onSurfaceVariant),
      ),

      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        insetPadding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(UIConstants.radiusMd)),
      ),

      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: colorScheme.surfaceContainerLow,
        surfaceTintColor: Colors.transparent,
        showDragHandle: true,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(UIConstants.radiusXl + 4)),
        ),
      ),

      dialogTheme: DialogThemeData(
        backgroundColor: colorScheme.surfaceContainerHigh,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(UIConstants.radiusXl + 4),
        ),
      ),

      dividerTheme: DividerThemeData(
        color: colorScheme.outlineVariant.withValues(alpha: 0.5),
        thickness: 1,
        space: 1,
      ),

      switchTheme: SwitchThemeData(
        thumbIcon: WidgetStateProperty.resolveWith(
          (s) =>
              s.contains(WidgetState.selected) ? const Icon(Icons.check_rounded, size: 16) : null,
        ),
      ),

      sliderTheme: SliderThemeData(
        trackHeight: 6,
        inactiveTrackColor: colorScheme.surfaceContainerHighest,
        overlayColor: colorScheme.primary.withValues(alpha: 0.12),
      ),

      segmentedButtonTheme: SegmentedButtonThemeData(
        style: SegmentedButton.styleFrom(side: borderSide, textStyle: textTheme.labelLarge),
      ),

      progressIndicatorTheme: ProgressIndicatorThemeData(
        color: colorScheme.primary,
        linearTrackColor: colorScheme.surfaceContainerHighest,
      ),

      pageTransitionsTheme: const PageTransitionsTheme(
        builders: {TargetPlatform.android: FadeForwardsPageTransitionsBuilder()},
      ),
    );
  }
}
