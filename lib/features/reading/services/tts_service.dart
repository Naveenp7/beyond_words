import 'package:flutter_tts/flutter_tts.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../../core/utils/logger.dart';

part 'tts_service.g.dart';

/// Service class wrapper for FlutterTts to speak text offline.
class TtsService {
  TtsService() {
    _initTts();
  }

  final FlutterTts _flutterTts = FlutterTts();
  
  Function(int start, int end, String word)? _onProgress;
  Function()? _onCompletion;

  void _initTts() {
    _flutterTts.setStartHandler(() {
      log.d('TTS started speaking');
    });

    _flutterTts.setCompletionHandler(() {
      log.d('TTS completed speaking');
      _onCompletion?.call();
    });

    _flutterTts.setProgressHandler((String text, int start, int end, String word) {
      _onProgress?.call(start, end, word);
    });

    _flutterTts.setErrorHandler((msg) {
      log.e('TTS engine error: $msg');
    });
  }

  /// Sets callbacks for speech progress and completion.
  void setCallbacks({
    required Function(int start, int end, String word) onProgress,
    required Function() onCompletion,
  }) {
    _onProgress = onProgress;
    _onCompletion = onCompletion;
  }

  /// Speaks the given [text] offline.
  Future<void> speak(String text, {double rate = 1.0, String langCode = 'en'}) async {
    try {
      log.i('TTS playing text (rate: $rate, lang: $langCode)');
      await _flutterTts.setLanguage(langCode);
      await _flutterTts.setSpeechRate(rate / 2.0); // flutter_tts standard speed scale
      await _flutterTts.setVolume(1.0);
      await _flutterTts.setPitch(1.0);
      await _flutterTts.speak(text);
    } catch (e, stack) {
      log.e('TTS speak failed', error: e, stackTrace: stack);
    }
  }

  /// Pauses speaking.
  Future<void> pause() async {
    try {
      log.d('TTS pausing speech');
      await _flutterTts.pause();
    } catch (e) {
      log.e('TTS pause failed', error: e);
    }
  }

  /// Stops speaking.
  Future<void> stop() async {
    try {
      log.d('TTS stopping speech');
      await _flutterTts.stop();
    } catch (e) {
      log.e('TTS stop failed', error: e);
    }
  }

  /// Closes TTS engine.
  void dispose() {
    _flutterTts.stop();
  }
}

@Riverpod(keepAlive: true)
TtsService ttsService(TtsServiceRef ref) {
  final service = TtsService();
  ref.onDispose(service.dispose);
  return service;
}
