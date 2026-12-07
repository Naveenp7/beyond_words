// ignore_for_file: deprecated_member_use
import 'dart:async';

import 'package:drift/drift.dart' show Value;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:speech_to_text/speech_recognition_error.dart';
import 'package:speech_to_text/speech_recognition_result.dart';
import 'package:speech_to_text/speech_to_text.dart';
import 'package:wakelock_plus/wakelock_plus.dart';

import '../../../core/constants/languages.dart';
import '../../../core/database/app_database.dart';
import '../../../core/database/database_provider.dart';
import '../../../core/services/tts_service.dart';
import '../../../core/utils/logger.dart';
import '../../settings/providers/settings_providers.dart';
import '../../sound/services/sound_monitor.dart';
import 'translation_service.dart';

enum LiveStatus { idle, starting, listening, reconnecting, speaking, error }

/// One spoken line and its translation.
class CaptionSegment {
  const CaptionSegment({
    required this.id,
    required this.source,
    this.translation = '',
    this.isFinal = false,
    this.translating = false,
    this.failed = false,
    this.isReply = false,
    required this.time,
  });

  final int id;
  final String source;
  final String translation;
  final bool isFinal;
  final bool translating;
  final bool failed;

  /// A typed reply from the user (shown on the other side, spoken aloud).
  final bool isReply;
  final DateTime time;

  CaptionSegment copyWith({
    String? source,
    String? translation,
    bool? isFinal,
    bool? translating,
    bool? failed,
  }) =>
      CaptionSegment(
        id: id,
        source: source ?? this.source,
        translation: translation ?? this.translation,
        isFinal: isFinal ?? this.isFinal,
        translating: translating ?? this.translating,
        failed: failed ?? this.failed,
        isReply: isReply,
        time: time,
      );
}

class LiveCaptionState {
  const LiveCaptionState({
    this.status = LiveStatus.idle,
    this.segments = const [],
    this.level = 0,
    this.error,
    this.startedAt,
  });

  final LiveStatus status;
  final List<CaptionSegment> segments;

  /// Normalised microphone level 0..1.
  final double level;
  final String? error;
  final DateTime? startedAt;

  bool get isActive => status != LiveStatus.idle && status != LiveStatus.error;
  bool get hasContent => segments.isNotEmpty;

  LiveCaptionState copyWith({
    LiveStatus? status,
    List<CaptionSegment>? segments,
    double? level,
    String? error,
    bool clearError = false,
    DateTime? startedAt,
    bool clearStart = false,
  }) =>
      LiveCaptionState(
        status: status ?? this.status,
        segments: segments ?? this.segments,
        level: level ?? this.level,
        error: clearError ? null : (error ?? this.error),
        startedAt: clearStart ? null : (startedAt ?? this.startedAt),
      );
}

final liveCaptionProvider =
    NotifierProvider<LiveCaptionController, LiveCaptionState>(LiveCaptionController.new);

/// Continuous speech recognition with live, line-by-line translation.
///
/// Android's recogniser stops after every pause, so the controller restarts
/// it immediately (and a watchdog revives it if it silently dies) until the
/// user presses Stop. Each line is translated while it is still being spoken
/// (one request in flight per line, always for the newest text), then
/// re-translated once the line is final.
class LiveCaptionController extends Notifier<LiveCaptionState> {
  final SpeechToText _stt = SpeechToText();
  bool _initialized = false;
  bool _wantListening = false;
  bool _suspended = false;
  Timer? _restartTimer;
  Timer? _watchdog;
  DateTime _lastStart = DateTime.fromMillisecondsSinceEpoch(0);
  DateTime _lastResult = DateTime.now();
  int _nextId = 1;
  int? _currentId;
  String? _localeId;
  int _consecutiveErrors = 0;

  final Map<int, bool> _inflight = {};
  final Map<int, bool> _dirty = {};

  @override
  LiveCaptionState build() {
    ref.onDispose(() {
      _restartTimer?.cancel();
      _watchdog?.cancel();
      _stt.cancel();
    });
    // Language changes while listening: restart recogniser / retranslate.
    ref.listen<AppSettings>(settingsProvider, (prev, next) {
      if (prev == null) return;
      if (prev.speechSource != next.speechSource && _wantListening) {
        _localeId = null;
        _finalizeCurrent();
        unawaited(_stt.cancel());
        _scheduleRestart(const Duration(milliseconds: 200));
      }
      if (prev.speechTarget != next.speechTarget ||
          prev.speechSource != next.speechSource) {
        unawaited(retranslateAll());
      }
    });
    return const LiveCaptionState();
  }

  AppSettings get _settings => ref.read(settingsProvider);

  // ── Session control ──

  Future<void> start() async {
    if (_wantListening) return;
    state = state.copyWith(status: LiveStatus.starting, clearError: true);

    final mic = await Permission.microphone.request();
    if (!mic.isGranted) {
      state = state.copyWith(
        status: LiveStatus.error,
        error: 'Microphone permission is needed for live captions.',
      );
      return;
    }

    // Free the microphone from background sound monitoring.
    await ref.read(soundMonitorProvider.notifier).pauseForSpeech();

    if (!_initialized) {
      _initialized = await _stt.initialize(
        onStatus: _onStatus,
        onError: _onError,
        finalTimeout: const Duration(milliseconds: 1200),
      );
    }
    if (!_initialized) {
      await ref.read(soundMonitorProvider.notifier).resumeAfterSpeech();
      state = state.copyWith(
        status: LiveStatus.error,
        error: 'Speech recognition is not available. Install or update '
            '"Speech Recognition & Synthesis by Google" from the Play Store.',
      );
      return;
    }

    _localeId = null;
    _wantListening = true;
    _consecutiveErrors = 0;
    state = state.copyWith(startedAt: DateTime.now());
    if (_settings.keepScreenOn) unawaited(WakelockPlus.enable());
    unawaited(ref.read(translationServiceProvider).warmUp());

    _watchdog?.cancel();
    _watchdog = Timer.periodic(const Duration(seconds: 2), (_) => _checkAlive());
    await _listen();
  }

  Future<void> stop() async {
    _wantListening = false;
    _restartTimer?.cancel();
    _watchdog?.cancel();
    try {
      await _stt.stop();
    } catch (_) {}
    _finalizeCurrent();
    state = state.copyWith(status: LiveStatus.idle, level: 0);
    unawaited(WakelockPlus.disable());
    await ref.read(soundMonitorProvider.notifier).resumeAfterSpeech();
    if (_settings.autoSaveTranscripts) await saveTranscript(silent: true);
  }

  Future<void> toggle() => _wantListening ? stop() : start();

  void clear() {
    _currentId = null;
    _inflight.clear();
    _dirty.clear();
    state = state.copyWith(segments: []);
  }

  Future<String?> _resolveLocale() async {
    if (_localeId != null) return _localeId;
    final lang = AppLanguages.byCode(_settings.speechSource);
    String norm(String s) => s.toLowerCase().replaceAll('-', '_');
    final wanted = norm(lang.speechLocale);
    try {
      final locales = await _stt.locales();
      final ids = locales.map((l) => l.localeId).toList();
      _localeId = ids.firstWhere((id) => norm(id) == wanted, orElse: () => '');
      if (_localeId!.isEmpty) {
        _localeId = ids.firstWhere(
          (id) => norm(id).split('_').first == lang.code,
          orElse: () => lang.speechLocale,
        );
      }
    } catch (_) {
      _localeId = lang.speechLocale;
    }
    log.i('Speech locale: $_localeId');
    return _localeId;
  }

  Future<void> _listen() async {
    if (!_wantListening || _suspended) return;
    _lastStart = DateTime.now();
    try {
      final locale = await _resolveLocale();
      if (_stt.isListening) await _stt.cancel();
      await _stt.listen(
        onResult: _onResult,
        onSoundLevelChange: _onLevel,
        localeId: locale,
        listenFor: const Duration(minutes: 10),
        pauseFor: const Duration(seconds: 30),
        listenOptions: SpeechListenOptions(
          partialResults: true,
          listenMode: ListenMode.dictation,
          cancelOnError: false,
          onDevice: false,
          autoPunctuation: true,
        ),
      );
      if (state.status != LiveStatus.listening) {
        state = state.copyWith(status: LiveStatus.listening, clearError: true);
      }
    } catch (e) {
      log.w('listen() failed: $e');
      _scheduleRestart(const Duration(milliseconds: 600));
    }
  }

  void _scheduleRestart(Duration delay) {
    if (!_wantListening || _suspended) return;
    _restartTimer?.cancel();
    _restartTimer = Timer(delay, _listen);
  }

  void _checkAlive() {
    if (!_wantListening || _suspended) return;
    final sinceStart = DateTime.now().difference(_lastStart);
    if (!_stt.isListening &&
        !(_restartTimer?.isActive ?? false) &&
        sinceStart > const Duration(seconds: 3)) {
      log.i('Watchdog: recogniser idle, restarting');
      _scheduleRestart(Duration.zero);
    }
  }

  void _onStatus(String status) {
    log.d('STT status: $status');
    if (!_wantListening) return;
    if (status == SpeechToText.listeningStatus) {
      _consecutiveErrors = 0;
      state = state.copyWith(status: LiveStatus.listening, clearError: true);
    } else if (status == SpeechToText.doneStatus ||
        status == SpeechToText.notListeningStatus) {
      if (status == SpeechToText.doneStatus) _finalizeCurrent();
      _scheduleRestart(const Duration(milliseconds: 120));
    }
  }

  void _onError(SpeechRecognitionError error) {
    log.d('STT error: ${error.errorMsg} permanent=${error.permanent}');
    if (!_wantListening) return;
    final msg = error.errorMsg;
    // Silence / no-match are normal between sentences — restart quietly.
    if (msg == 'error_no_match' || msg == 'error_speech_timeout') {
      _finalizeCurrent();
      _scheduleRestart(const Duration(milliseconds: 100));
      return;
    }
    _consecutiveErrors++;
    final delay = switch (msg) {
      'error_busy' || 'error_recognizer_busy' => const Duration(milliseconds: 500),
      'error_network' || 'error_network_timeout' || 'error_server' =>
        Duration(milliseconds: 800 * _consecutiveErrors.clamp(1, 6)),
      'error_language_not_supported' || 'error_language_unavailable' => null,
      'error_permission' || 'error_insufficient_permissions' => null,
      _ => const Duration(milliseconds: 400),
    };
    if (delay == null) {
      _wantListening = false;
      _watchdog?.cancel();
      state = state.copyWith(
        status: LiveStatus.error,
        error: msg.contains('language')
            ? '${AppLanguages.nameOf(_settings.speechSource)} speech recognition is not '
                'available on this phone. Open Google app → Settings → Voice → '
                'Offline speech recognition / Languages to add it.'
            : 'Microphone permission was denied.',
      );
      unawaited(ref.read(soundMonitorProvider.notifier).resumeAfterSpeech());
      return;
    }
    if (_consecutiveErrors >= 3) {
      state = state.copyWith(
        status: LiveStatus.reconnecting,
        error: msg.contains('network') ? 'Network is slow — reconnecting…' : null,
      );
    }
    _finalizeCurrent();
    _scheduleRestart(delay);
  }

  void _onLevel(double level) {
    // Android reports roughly -2 … 10 dB.
    final norm = ((level + 2) / 12).clamp(0.0, 1.0);
    if ((norm - state.level).abs() > 0.04) {
      state = state.copyWith(level: norm);
    }
  }

  void _onResult(SpeechRecognitionResult result) {
    final words = result.recognizedWords.trim();
    if (words.isEmpty) return;
    _lastResult = DateTime.now();
    final segments = [...state.segments];

    var idx = _currentId == null ? -1 : segments.indexWhere((s) => s.id == _currentId);
    if (idx < 0) {
      // Android sometimes re-delivers the previous final result — skip it.
      if (result.finalResult &&
          segments.isNotEmpty &&
          segments.last.isFinal &&
          segments.last.source == words &&
          DateTime.now().difference(segments.last.time).inSeconds < 4) {
        return;
      }
      final seg = CaptionSegment(id: _nextId++, source: words, time: DateTime.now());
      segments.add(seg);
      _currentId = seg.id;
      idx = segments.length - 1;
    } else if (_isNewUtterance(segments[idx].source, words)) {
      // Some recognisers (MIUI, Samsung) start a new phrase inside the same
      // session without sending a final result. Keep the old line and open a
      // new one instead of overwriting it.
      segments[idx] = segments[idx].copyWith(isFinal: true);
      final oldId = segments[idx].id;
      final seg = CaptionSegment(id: _nextId++, source: words, time: DateTime.now());
      segments.add(seg);
      _currentId = seg.id;
      idx = segments.length - 1;
      state = state.copyWith(segments: segments);
      _requestTranslation(oldId);
    } else {
      segments[idx] = segments[idx].copyWith(source: words);
    }

    final id = segments[idx].id;
    if (result.finalResult) {
      segments[idx] = segments[idx].copyWith(isFinal: true);
      _currentId = null;
    }
    state = state.copyWith(segments: segments, status: LiveStatus.listening);

    if (result.finalResult || _settings.liveTranslation) _requestTranslation(id);
  }

  /// True when a partial result is clearly a fresh phrase rather than a
  /// revision of [previous]: revisions keep the opening words and rarely
  /// shrink much.
  static bool _isNewUtterance(String previous, String next) {
    String norm(String s) => s.toLowerCase().replaceAll(RegExp(r'[^\p{L}\p{N}\s]', unicode: true), '');
    final a = norm(previous).split(RegExp(r'\s+')).where((w) => w.isNotEmpty).toList();
    final b = norm(next).split(RegExp(r'\s+')).where((w) => w.isNotEmpty).toList();
    if (a.length < 3 || b.isEmpty) return false;
    final sharedStart = a.first == b.first || (a.length > 1 && b.length > 1 && a[1] == b[1]);
    if (sharedStart) return false;
    return b.length <= a.length * 0.7 || norm(next).length < norm(previous).length * 0.6;
  }

  void _finalizeCurrent() {
    final id = _currentId;
    if (id == null) return;
    _currentId = null;
    final segments = [...state.segments];
    final idx = segments.indexWhere((s) => s.id == id);
    if (idx < 0) return;
    segments[idx] = segments[idx].copyWith(isFinal: true);
    state = state.copyWith(segments: segments);
    _requestTranslation(id);
  }

  // ── Translation pipeline ──

  void _requestTranslation(int id) {
    if (_inflight[id] == true) {
      _dirty[id] = true;
      return;
    }
    unawaited(_translate(id));
  }

  Future<void> _translate(int id) async {
    final seg = _segment(id);
    if (seg == null) return;
    _inflight[id] = true;
    _dirty[id] = false;
    _update(id, (s) => s.copyWith(translating: true));

    final settings = _settings;
    final from = seg.isReply ? settings.speechTarget : settings.speechSource;
    final to = seg.isReply ? settings.speechSource : settings.speechTarget;
    final text = seg.source;
    final res = await ref.read(translationServiceProvider).translate(
          text: text,
          sourceLang: from,
          targetLang: to,
        );
    _inflight[id] = false;

    final latest = _segment(id);
    if (latest == null) return;
    res.when(
      success: (t) => _update(
        id,
        (s) => s.copyWith(translation: t, translating: false, failed: false),
      ),
      failure: (m, _) => _update(
        id,
        (s) => s.copyWith(translating: false, failed: s.translation.isEmpty),
      ),
    );
    // Newer words arrived while translating → translate the latest text.
    if (_dirty[id] == true || (latest.source != text && latest.isFinal)) {
      _dirty[id] = false;
      unawaited(_translate(id));
    } else {
      _inflight.remove(id);
      _dirty.remove(id);
    }
  }

  CaptionSegment? _segment(int id) {
    for (final s in state.segments) {
      if (s.id == id) return s;
    }
    return null;
  }

  void _update(int id, CaptionSegment Function(CaptionSegment) fn) {
    final segments = [...state.segments];
    final idx = segments.indexWhere((s) => s.id == id);
    if (idx < 0) return;
    segments[idx] = fn(segments[idx]);
    state = state.copyWith(segments: segments);
  }

  Future<void> retranslateAll() async {
    final ids = state.segments.reversed.take(30).map((s) => s.id).toList();
    for (final id in ids.reversed) {
      _update(id, (s) => s.copyWith(translation: '', failed: false));
      _requestTranslation(id);
    }
  }

  Future<void> retry(int id) async => _requestTranslation(id);

  /// Translates a typed reply into the speaker's language and reads it aloud.
  Future<void> sendReply(String text) async {
    final trimmed = text.trim();
    if (trimmed.isEmpty) return;
    _finalizeCurrent();
    final seg = CaptionSegment(
      id: _nextId++,
      source: trimmed,
      isFinal: true,
      isReply: true,
      time: DateTime.now(),
    );
    state = state.copyWith(segments: [...state.segments, seg]);
    await _translate(seg.id);
    final translated = _segment(seg.id)?.translation ?? '';
    if (_settings.speakTranslations && translated.isNotEmpty) {
      await speak(translated, _settings.speechSource);
    }
  }

  /// Speaks [text], pausing recognition so the app does not caption itself.
  Future<void> speak(String text, String langCode) async {
    final wasListening = _wantListening;
    if (wasListening) {
      _suspended = true;
      _restartTimer?.cancel();
      await _stt.cancel();
      state = state.copyWith(status: LiveStatus.speaking);
    }
    await ref.read(ttsServiceProvider).speak(text, langCode: langCode);
    if (wasListening) {
      _suspended = false;
      await Future<void>.delayed(const Duration(milliseconds: 250));
      if (_wantListening) {
        state = state.copyWith(status: LiveStatus.listening);
        await _listen();
      }
    }
  }

  /// Saves the current conversation to caption history.
  Future<bool> saveTranscript({bool silent = false}) async {
    final segs = state.segments.where((s) => s.source.trim().isNotEmpty).toList();
    if (segs.isEmpty) return false;
    final settings = _settings;
    final original = segs.map((s) => s.isReply ? '↩ ${s.source}' : s.source).join('\n');
    final translated = segs
        .map((s) => s.isReply ? '↩ ${s.translation}' : s.translation)
        .join('\n');
    final started = state.startedAt ?? segs.first.time;
    try {
      await ref.read(appDatabaseProvider).insertCaption(
            CaptionEntriesCompanion.insert(
              originalText: original,
              translatedText: Value(translated.trim().isEmpty ? null : translated),
              sourceLanguage: Value(settings.speechSource),
              targetLanguage: Value(settings.speechTarget),
              durationSeconds: Value(DateTime.now().difference(started).inSeconds),
            ),
          );
      return true;
    } catch (e) {
      log.e('Failed to save transcript', error: e);
      return false;
    }
  }

  /// Loads a saved conversation back onto the screen.
  void loadFromHistory(CaptionEntry entry) {
    final src = entry.originalText.split('\n');
    final tr = (entry.translatedText ?? '').split('\n');
    final segs = <CaptionSegment>[];
    for (var i = 0; i < src.length; i++) {
      final isReply = src[i].startsWith('↩ ');
      segs.add(
        CaptionSegment(
          id: _nextId++,
          source: isReply ? src[i].substring(2) : src[i],
          translation: i < tr.length
              ? (tr[i].startsWith('↩ ') ? tr[i].substring(2) : tr[i])
              : '',
          isFinal: true,
          isReply: isReply,
          time: entry.createdAt,
        ),
      );
    }
    _currentId = null;
    state = state.copyWith(segments: segs);
  }

  /// Seconds since the last recognised words (for the UI hint).
  int get secondsSinceSpeech => DateTime.now().difference(_lastResult).inSeconds;
}
