import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/logger.dart';

part 'settings_providers.g.dart';

/// Provides the SharedPreferences instance.
@riverpod
Future<SharedPreferences> sharedPreferences(Ref ref) async {
  return SharedPreferences.getInstance();
}

/// Manages the current theme mode.
///
/// Persists the user's theme preference to SharedPreferences
/// so it survives app restarts.
@riverpod
class ThemeMode extends _$ThemeMode {
  @override
  AppThemeMode build() {
    _loadSavedTheme();
    return AppThemeMode.light;
  }

  Future<void> _loadSavedTheme() async {
    final prefs = await SharedPreferences.getInstance();
    final saved = prefs.getString(AppConstants.prefThemeMode);
    if (saved != null) {
      final mode = AppThemeMode.values.firstWhere(
        (m) => m.name == saved,
        orElse: () => AppThemeMode.light,
      );
      state = mode;
      log.d('Loaded theme mode: $mode');
    }
  }

  /// Sets the theme mode and persists it.
  Future<void> setThemeMode(AppThemeMode mode) async {
    state = mode;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(AppConstants.prefThemeMode, mode.name);
    log.i('Theme mode set to: $mode');
  }
}

/// Manages whether the dyslexic font is enabled.
@riverpod
class UseDyslexicFont extends _$UseDyslexicFont {
  @override
  bool build() {
    _loadSaved();
    return false;
  }

  Future<void> _loadSaved() async {
    final prefs = await SharedPreferences.getInstance();
    final saved = prefs.getString(AppConstants.prefFontFamily);
    if (saved == 'OpenDyslexic') {
      state = true;
    }
  }

  /// Toggles the dyslexic font and persists the setting.
  Future<void> toggle() async {
    state = !state;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      AppConstants.prefFontFamily,
      state ? 'OpenDyslexic' : 'Inter',
    );
    log.i('Dyslexic font ${state ? "enabled" : "disabled"}');
  }
}

/// Manages the font scale factor.
@riverpod
class FontScale extends _$FontScale {
  @override
  double build() {
    _loadSaved();
    return 1.0;
  }

  Future<void> _loadSaved() async {
    final prefs = await SharedPreferences.getInstance();
    final saved = prefs.getDouble(AppConstants.prefFontScale);
    if (saved != null) {
      state = saved;
    }
  }

  /// Sets the font scale and persists it.
  Future<void> setScale(double scale) async {
    state = scale.clamp(0.8, 2.0);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setDouble(AppConstants.prefFontScale, state);
    log.i('Font scale set to: $state');
  }
}

/// Manages the high contrast mode.
@riverpod
class HighContrast extends _$HighContrast {
  @override
  bool build() {
    _loadSaved();
    return false;
  }

  Future<void> _loadSaved() async {
    final prefs = await SharedPreferences.getInstance();
    final saved = prefs.getBool(AppConstants.prefHighContrast);
    if (saved != null) {
      state = saved;
    }
  }

  /// Toggles high contrast mode and persists the setting.
  Future<void> toggle() async {
    state = !state;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(AppConstants.prefHighContrast, state);
    log.i('High contrast ${state ? "enabled" : "disabled"}');
  }
}
