import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'core/constants/app_constants.dart';
import 'core/router/app_router.dart';
import 'core/theme/app_theme.dart';
import 'features/settings/providers/settings_providers.dart';
import 'features/sound/widgets/sound_alert_overlay.dart';

/// Root widget of the Beyond Words application.
class BeyondWordsApp extends ConsumerWidget {
  const BeyondWordsApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settings = ref.watch(settingsProvider);
    final router = ref.watch(appRouterProvider);

    final mode = settings.themeMode;
    final isSystem = mode == AppThemeMode.system;
    final lightTheme = AppTheme.build(
      mode: isSystem ? AppThemeMode.light : mode,
      accent: settings.accent,
      useDyslexicFont: settings.useDyslexicFont,
    );
    final darkTheme = AppTheme.build(
      mode: AppThemeMode.dark,
      accent: settings.accent,
      useDyslexicFont: settings.useDyslexicFont,
    );

    return MaterialApp.router(
      title: AppConstants.appName,
      debugShowCheckedModeBanner: false,
      theme: lightTheme,
      darkTheme: darkTheme,
      themeMode: isSystem ? ThemeMode.system : ThemeMode.light,
      themeAnimationDuration: settings.reduceMotion
          ? Duration.zero
          : const Duration(milliseconds: 250),
      routerConfig: router,
      builder: (context, child) {
        final mq = MediaQuery.of(context);
        final systemScale = mq.textScaler.scale(1.0);
        return MediaQuery(
          data: mq.copyWith(
            textScaler: TextScaler.linear(
              (systemScale * settings.fontScale).clamp(0.8, 2.2),
            ),
            disableAnimations: settings.reduceMotion || mq.disableAnimations,
          ),
          child: SoundAlertOverlay(child: child ?? const SizedBox.shrink()),
        );
      },
    );
  }
}
