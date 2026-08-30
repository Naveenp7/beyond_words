import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'core/constants/app_constants.dart';
import 'core/router/app_router.dart';
import 'core/theme/app_theme.dart';
import 'features/settings/providers/settings_providers.dart';

/// Root widget of the Beyond Words application.
///
/// Handles:
/// - Theme selection (light/dark/sepia/high-contrast)
/// - Font customization (dyslexic font, font scale)
/// - GoRouter integration
/// - Global accessibility settings
class BeyondWordsApp extends ConsumerWidget {
  const BeyondWordsApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // Watch settings providers for reactive theme updates.
    final themeMode = ref.watch(themeModeProvider);
    final useDyslexicFont = ref.watch(useDyslexicFontProvider);
    final fontScale = ref.watch(fontScaleProvider);
    final isHighContrast = ref.watch(highContrastProvider);
    final router = ref.watch(appRouterProvider);

    // If high contrast is toggled on, override the theme mode.
    final effectiveThemeMode =
        isHighContrast ? AppThemeMode.highContrast : themeMode;

    return MaterialApp.router(
      // ── App Identity ──
      title: AppConstants.appName,
      debugShowCheckedModeBanner: false,

      // ── Theme ──
      theme: AppTheme.build(
        mode: effectiveThemeMode,
        useDyslexicFont: useDyslexicFont,
        fontScale: fontScale,
      ),

      // ── Router ──
      routerConfig: router,

      // ── Accessibility ──
      builder: (context, child) {
        return MediaQuery(
          // Respect system font scaling while applying our own scale.
          data: MediaQuery.of(context).copyWith(
            textScaler: TextScaler.linear(
              MediaQuery.of(context).textScaler.scale(1.0) * fontScale,
            ),
          ),
          child: child ?? const SizedBox.shrink(),
        );
      },
    );
  }
}
