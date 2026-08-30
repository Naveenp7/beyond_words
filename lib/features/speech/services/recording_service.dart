import 'dart:io';
import 'package:path_provider/path_provider.dart';
import 'package:record/record.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../../core/utils/logger.dart';
import '../../../core/utils/result.dart';

part 'recording_service.g.dart';

/// Service managing device audio recording pipelines.
///
/// Sets up audio formatting to record mono 16kHz PCM WAV chunks
/// to feed directly into the Whisper engine.
class RecordingService {
  RecordingService();

  final AudioRecorder _recorder = AudioRecorder();

  /// Checks if microphone permissions are granted.
  Future<bool> hasPermission() async {
    return _recorder.hasPermission();
  }

  /// Starts recording to a temporary file.
  Future<Result<String>> startRecording() async {
    try {
      if (!await _recorder.hasPermission()) {
        return const Result.failure('Microphone permission not granted.');
      }

      final tempDir = await getTemporaryDirectory();
      final path = '${tempDir.path}/live_transcription_${DateTime.now().millisecondsSinceEpoch}.wav';

      log.i('Starting audio recorder. Target: $path');
      
      // Configure record settings for Whisper compatibility
      // 16kHz, 16-bit depth, mono channel, PCM WAV container
      await _recorder.start(
        const RecordConfig(
          encoder: AudioEncoder.wav,
          sampleRate: 16000,
          numChannels: 1,
        ),
        path: path,
      );

      return Result.success(path);
    } catch (e, stack) {
      log.e('Failed to start audio recorder', error: e, stackTrace: stack);
      return Result.failure('Recording start failed: $e', exception: e, stackTrace: stack);
    }
  }

  /// Stops recording and returns the path to the recorded audio chunk.
  Future<Result<String>> stopRecording() async {
    try {
      log.i('Stopping audio recorder...');
      final path = await _recorder.stop();

      if (path == null) {
        return const Result.failure('Recorder stopped, but no file path was returned.');
      }

      log.i('Recorder stopped. File size: ${File(path).lengthSync()} bytes');
      return Result.success(path);
    } catch (e, stack) {
      log.e('Failed to stop audio recorder', error: e, stackTrace: stack);
      return Result.failure('Recording stop failed: $e', exception: e, stackTrace: stack);
    }
  }

  /// Returns continuous decibels stream for UI sound wave animation.
  Stream<double> watchVolumeLevels() {
    return Stream.periodic(const Duration(milliseconds: 50)).asyncMap((_) async {
      try {
        if (!await _recorder.isRecording()) return -160.0;
        final amplitude = await _recorder.getAmplitude();
        return amplitude.current;
      } catch (_) {
        return -160.0;
      }
    });
  }

  /// Checks if currently recording.
  Future<bool> isRecording() async {
    return _recorder.isRecording();
  }

  /// Releases resources.
  void dispose() {
    _recorder.dispose();
  }
}

@Riverpod(keepAlive: true)
RecordingService recordingService(RecordingServiceRef ref) {
  final service = RecordingService();
  ref.onDispose(service.dispose);
  return service;
}
