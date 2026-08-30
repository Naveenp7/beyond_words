// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'reading_providers.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

String _$appDatabaseHash() => r'4c20f914a3c547001c20f44f1138a1d70037da2d';

/// See also [appDatabase].
@ProviderFor(appDatabase)
final appDatabaseProvider = AutoDisposeProvider<AppDatabase>.internal(
  appDatabase,
  name: r'appDatabaseProvider',
  debugGetCreateSourceHash: const bool.fromEnvironment('dart.vm.product')
      ? null
      : _$appDatabaseHash,
  dependencies: null,
  allTransitiveDependencies: null,
);

@Deprecated('Will be removed in 3.0. Use Ref instead')
// ignore: unused_element
typedef AppDatabaseRef = AutoDisposeProviderRef<AppDatabase>;
String _$readingPreferencesHash() =>
    r'86a3dba32d33b97b947e0e88c944acadd8583ae9';

/// See also [ReadingPreferences].
@ProviderFor(ReadingPreferences)
final readingPreferencesProvider =
    AutoDisposeNotifierProvider<
      ReadingPreferences,
      ReadingPreferencesState
    >.internal(
      ReadingPreferences.new,
      name: r'readingPreferencesProvider',
      debugGetCreateSourceHash: const bool.fromEnvironment('dart.vm.product')
          ? null
          : _$readingPreferencesHash,
      dependencies: null,
      allTransitiveDependencies: null,
    );

typedef _$ReadingPreferences = AutoDisposeNotifier<ReadingPreferencesState>;
// ignore_for_file: type=lint
// ignore_for_file: subtype_of_sealed_class, invalid_use_of_internal_member, invalid_use_of_visible_for_testing_member, deprecated_member_use_from_same_package
