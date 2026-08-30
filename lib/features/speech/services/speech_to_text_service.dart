import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:speech_to_text/speech_recognition_error.dart';
import 'package:speech_to_text/speech_to_text.dart';
import '../../../core/utils/logger.dart';

part 'speech_to_text_service.g.dart';

class SpeechToTextService {
  SpeechToTextService();

  final SpeechToText _speech = SpeechToText();
  bool _isInitialized = false;

  /// Initializes the speech recognition engine with status and error callbacks.
  Future<bool> initialize({
    Function(String status)? onStatus,
    Function(SpeechRecognitionError error)? onError,
    bool force = false,
  }) async {
    if (_isInitialized && !force) return true;
    try {
      _isInitialized = await _speech.initialize(
        onError: (errorNotification) {
          log.w('SpeechToText error: ${errorNotification.errorMsg} - permanent: ${errorNotification.permanent}');
          if (onError != null) onError(errorNotification);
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
      // Clean up previous native listening session if any
      if (_speech.isListening) {
        await _speech.cancel();
        await Future.delayed(const Duration(milliseconds: 100));
      }

      await _speech.listen(
        onResult: (result) {
          onResult(result.recognizedWords, result.finalResult);
        },
        onSoundLevelChange: onSoundLevelChange,
        listenOptions: SpeechListenOptions(
          listenMode: ListenMode.dictation,
          localeId: localeId,
          listenFor: const Duration(minutes: 60),
          pauseFor: const Duration(seconds: 15),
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
