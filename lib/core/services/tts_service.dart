import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_tts/flutter_tts.dart';

import '../constants/languages.dart';
import '../utils/logger.dart';

/// App-wide text-to-speech wrapper supporting Indian languages.
class TtsService {
  TtsService() {
    _tts.setStartHandler(() => _speaking = true);
    _tts.setCompletionHandler(() {
      _speaking = false;
      _completion?.complete();
      _onDone?.call();
    });
    _tts.setCancelHandler(() {
      _speaking = false;
      _completion?.complete();
    });
    _tts.setErrorHandler((msg) {
      _speaking = false;
      log.w('TTS error: $msg');
      _completion?.complete();
    });
    _tts.setProgressHandler((text, start, end, word) => _onProgress?.call(start, end));
    unawaited(_tts.awaitSpeakCompletion(false));
  }

  final FlutterTts _tts = FlutterTts();
  bool _speaking = false;
  Completer<void>? _completion;
  void Function(int start, int end)? _onProgress;
  void Function()? _onDone;

  bool get isSpeaking => _speaking;

  /// Word-progress callback for the current utterance (offsets are relative
  /// to the text passed to [speak]).
  set onProgress(void Function(int start, int end)? cb) => _onProgress = cb;
  set onDone(void Function()? cb) => _onDone = cb;

  Future<bool> isLanguageAvailable(String langCode) async {
    try {
      final r = await _tts.isLanguageAvailable(AppLanguages.byCode(langCode).ttsLocale);
      return r == true || r == 1;
    } catch (_) {
      return false;
    }
  }

  /// Speaks [text] and completes when finished (or stopped).
  Future<void> speak(
    String text, {
    String? langCode,
    double rate = 1.0,
    double pitch = 1.0,
  }) async {
    if (text.trim().isEmpty) return;
    await stop();
    final lang = langCode ?? AppLanguages.detect(text).code;
    try {
      final locale = AppLanguages.byCode(lang).ttsLocale;
      final ok = await _tts.setLanguage(locale);
      if (ok != 1 && ok != true) {
        await _tts.setLanguage(locale.split('-').first);
      }
      // flutter_tts on Android: 0.5 is normal speed.
      await _tts.setSpeechRate((rate * 0.5).clamp(0.1, 1.0));
      await _tts.setPitch(pitch.clamp(0.5, 2.0));
      await _tts.setVolume(1.0);
      _completion = Completer<void>();
      final result = await _tts.speak(text);
      if (result != 1 && result != true) {
        _completion?.complete();
      }
      await _completion?.future.timeout(
        Duration(seconds: 10 + text.length ~/ 6),
        onTimeout: () {},
      );
    } catch (e, st) {
      log.e('TTS speak failed', error: e, stackTrace: st);
    } finally {
      _speaking = false;
    }
  }

  Future<void> stop() async {
    try {
      await _tts.stop();
    } catch (_) {}
    _speaking = false;
    if (_completion != null && !_completion!.isCompleted) _completion!.complete();
  }
}

final ttsServiceProvider = Provider<TtsService>((ref) {
  final s = TtsService();
  ref.onDispose(s.stop);
  return s;
});
