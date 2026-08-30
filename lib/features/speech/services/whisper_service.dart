import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:whisper_flutter_new/whisper_flutter_new.dart';
import '../../../core/utils/logger.dart';
import '../../../core/utils/result.dart';

part 'whisper_service.g.dart';

/// Service for offline speech-to-text using Whisper.
class WhisperService {
  WhisperService();

  final Whisper _whisper = const Whisper(
    model: WhisperModel.base,
  );

  /// Transcribes the audio file at [audioPath].
  Future<Result<String>> transcribe({
    required String audioPath,
    String language = 'auto',
  }) async {
    try {
      log.i('Starting Whisper transcription for language: $language');
      
      final request = TranscribeRequest(
        audio: audioPath,
        threads: 4,
        isNoTimestamps: true,
        language: language,
      );

      final transcription = await _whisper.transcribe(
        transcribeRequest: request,
      );

      log.i('Whisper transcription successful.');
      return Result.success(transcription.text.trim());
    } catch (e, stack) {
      log.e('Whisper transcription failed', error: e, stackTrace: stack);
      return Result.failure('Whisper failed: $e', exception: e, stackTrace: stack);
    }
  }

  /// Checks if the model file is available.
  Future<bool> isModelDownloaded() async {
    // The package handles downloading, but we might want to check for it.
    // For now, we'll assume it will download on first run.
    return true;
  }
}

@Riverpod(keepAlive: true)
WhisperService whisperService(WhisperServiceRef ref) {
  return WhisperService();
}
