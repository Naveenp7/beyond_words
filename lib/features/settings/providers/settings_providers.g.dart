// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'settings_providers.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

String _$sharedPreferencesHash() => r'6c03b929f567eb6f97608f6208b95744ffee3bfd';

/// Provides the SharedPreferences instance.
///
/// Copied from [sharedPreferences].
@ProviderFor(sharedPreferences)
final sharedPreferencesProvider =
    AutoDisposeFutureProvider<SharedPreferences>.internal(
      sharedPreferences,
      name: r'sharedPreferencesProvider',
      debugGetCreateSourceHash: const bool.fromEnvironment('dart.vm.product')
          ? null
          : _$sharedPreferencesHash,
      dependencies: null,
      allTransitiveDependencies: null,
    );

@Deprecated('Will be removed in 3.0. Use Ref instead')
// ignore: unused_element
typedef SharedPreferencesRef = AutoDisposeFutureProviderRef<SharedPreferences>;
String _$themeModeHash() => r'ffe94231c3b843860136ee6f98c9b455f36f9133';

/// Manages the current theme mode.
///
/// Persists the user's theme preference to SharedPreferences
/// so it survives app restarts.
///
/// Copied from [ThemeMode].
@ProviderFor(ThemeMode)
final themeModeProvider =
    AutoDisposeNotifierProvider<ThemeMode, AppThemeMode>.internal(
      ThemeMode.new,
      name: r'themeModeProvider',
      debugGetCreateSourceHash: const bool.fromEnvironment('dart.vm.product')
          ? null
          : _$themeModeHash,
      dependencies: null,
      allTransitiveDependencies: null,
    );

typedef _$ThemeMode = AutoDisposeNotifier<AppThemeMode>;
String _$useDyslexicFontHash() => r'314d281ad39a7046dcd5d262bb13afa7d19b95e1';

/// Manages whether the dyslexic font is enabled.
///
/// Copied from [UseDyslexicFont].
@ProviderFor(UseDyslexicFont)
final useDyslexicFontProvider =
    AutoDisposeNotifierProvider<UseDyslexicFont, bool>.internal(
      UseDyslexicFont.new,
      name: r'useDyslexicFontProvider',
      debugGetCreateSourceHash: const bool.fromEnvironment('dart.vm.product')
          ? null
          : _$useDyslexicFontHash,
      dependencies: null,
      allTransitiveDependencies: null,
    );

typedef _$UseDyslexicFont = AutoDisposeNotifier<bool>;
String _$fontScaleHash() => r'58cb64b46e8e487771d0d95094d34a295824e056';

/// Manages the font scale factor.
///
/// Copied from [FontScale].
@ProviderFor(FontScale)
final fontScaleProvider =
    AutoDisposeNotifierProvider<FontScale, double>.internal(
      FontScale.new,
      name: r'fontScaleProvider',
      debugGetCreateSourceHash: const bool.fromEnvironment('dart.vm.product')
          ? null
          : _$fontScaleHash,
      dependencies: null,
      allTransitiveDependencies: null,
    );

typedef _$FontScale = AutoDisposeNotifier<double>;
String _$highContrastHash() => r'676b0abff38c4782b46c6b7dc9d16c7b2f4f0c39';

/// Manages the high contrast mode.
///
/// Copied from [HighContrast].
@ProviderFor(HighContrast)
final highContrastProvider =
    AutoDisposeNotifierProvider<HighContrast, bool>.internal(
      HighContrast.new,
      name: r'highContrastProvider',
      debugGetCreateSourceHash: const bool.fromEnvironment('dart.vm.product')
          ? null
          : _$highContrastHash,
      dependencies: null,
      allTransitiveDependencies: null,
    );

typedef _$HighContrast = AutoDisposeNotifier<bool>;
// ignore_for_file: type=lint
// ignore_for_file: subtype_of_sealed_class, invalid_use_of_internal_member, invalid_use_of_visible_for_testing_member, deprecated_member_use_from_same_package
