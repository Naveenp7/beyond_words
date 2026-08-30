// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'audio_recorder_provider.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

String _$audioRecorderHash() => r'00f7a6e0a0d34de525dff49f74c8a2a2614f57b5';

/// Provides a singleton instance of the AudioRecorder to avoid resource conflicts.
///
/// Copied from [audioRecorder].
@ProviderFor(audioRecorder)
final audioRecorderProvider = Provider<AudioRecorder>.internal(
  audioRecorder,
  name: r'audioRecorderProvider',
  debugGetCreateSourceHash: const bool.fromEnvironment('dart.vm.product')
      ? null
      : _$audioRecorderHash,
  dependencies: null,
  allTransitiveDependencies: null,
);

@Deprecated('Will be removed in 3.0. Use Ref instead')
// ignore: unused_element
typedef AudioRecorderRef = ProviderRef<AudioRecorder>;
// ignore_for_file: type=lint
// ignore_for_file: subtype_of_sealed_class, invalid_use_of_internal_member, invalid_use_of_visible_for_testing_member, deprecated_member_use_from_same_package
