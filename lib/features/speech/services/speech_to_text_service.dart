import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:speech_to_text/speech_to_text.dart';
import '../../../core/utils/logger.dart';

part 'speech_to_text_service.g.dart';

class SpeechToTextService {
  SpeechToTextService();

  final SpeechToText _speech = SpeechToText();
  bool _isInitialized = false;

  /// Initializes the speech recognition engine.
  Future<bool> initialize({Function(String status)? onStatus, bool force = false}) async {
    if (_isInitialized && !force) return true;
    try {
      _isInitialized = await _speech.initialize(
        onError: (errorNotification) {
          log.e('SpeechToText error: ${errorNotification.errorMsg} - permanent: ${errorNotification.permanent}');
        },
        onStatus: (status) {
          log.i('SpeechToText status: $status');
          if (onStatus != null) onStatus(status);
        },
      );
      return _isInitialized;
    } catch (e, stack) {
      log.e('Failed to initialize SpeechToText', error: e, stackTrace: stack);
      return false;
    }
  }

  /// Start listening and streaming word-by-word text.
  Future<bool> startListening({
    required Function(String recognizedWords, bool isFinal) onResult,
    required Function(double level) onSoundLevelChange,
    String? localeId,
  }) async {
    if (!_isInitialized) {
      final available = await initialize();
      if (!available) {
        log.e('SpeechToText not available or failed to initialize.');
        return false;
      }
    }

    try {
      await _speech.listen(
        localeId: localeId,
        onResult: (result) {
          onResult(result.recognizedWords, result.finalResult);
        },
        onSoundLevelChange: onSoundLevelChange,
        listenOptions: SpeechListenOptions(
          listenMode: ListenMode.dictation,
          partialResults: true,
          cancelOnError: false,
          listenFor: const Duration(minutes: 60),
          pauseFor: const Duration(seconds: 30),
        ),
      );
      return true;
    } catch (e, stack) {
      log.e('Failed to start SpeechToText listening', error: e, stackTrace: stack);
      return false;
    }
  }

  /// Stop listening and finalise input.
  Future<void> stopListening() async {
    try {
      await _speech.stop();
    } catch (e, stack) {
      log.e('Error stopping SpeechToText', error: e, stackTrace: stack);
    }
  }

  /// Cancel listening immediately.
  Future<void> cancelListening() async {
    try {
      await _speech.cancel();
    } catch (e, stack) {
      log.e('Error cancelling SpeechToText', error: e, stackTrace: stack);
    }
  }

  /// Check if speech recognizer is currently listening.
  bool get isListening => _speech.isListening;

  /// Retrieve the list of supported locales on the device.
  Future<List<LocaleName>> getSupportedLocales() async {
    try {
      final available = await initialize();
      if (!available) return [];
      return await _speech.locales();
    } catch (e, stack) {
      log.e('Error getting speech locales', error: e, stackTrace: stack);
      return [];
    }
  }
}

@Riverpod(keepAlive: true)
SpeechToTextService speechToTextService(SpeechToTextServiceRef ref) {
  return SpeechToTextService();
}
