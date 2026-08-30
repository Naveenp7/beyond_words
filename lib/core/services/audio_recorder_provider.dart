import 'package:record/record.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'audio_recorder_provider.g.dart';

/// Provides a singleton instance of the AudioRecorder to avoid resource conflicts.
@Riverpod(keepAlive: true)
AudioRecorder audioRecorder(AudioRecorderRef ref) {
  final recorder = AudioRecorder();
  ref.onDispose(() => recorder.dispose());
  return recorder;
}
