import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/utils/logger.dart';

/// SharedPreferences keys. Sound keys are also read by the background
/// sound-monitoring isolate, so they must stay stable.
class SettingsKeys {
  const SettingsKeys._();

  static const themeMode = 'theme_mode';
  static const accent = 'accent_color';
  static const dyslexicFont = 'app_dyslexic_font';
  static const fontScale = 'app_font_scale';
  static const reduceMotion = 'reduce_motion';
  static const haptics = 'haptics';

  static const speechSource = 'speech_source_lang';
  static const speechTarget = 'speech_target_lang';
  static const captionSize = 'caption_font_size';
  static const keepScreenOn = 'keep_screen_on';
  static const autoSaveTranscripts = 'auto_save_transcripts';
  static const liveTranslation = 'live_partial_translation';
  static const speakTranslations = 'speak_translations';

  static const soundSensitivity = 'sound_sensitivity';
  static const soundDisabledCategories = 'sound_disabled_categories';
  static const soundVibrate = 'sound_alert_vibration';
  static const soundNotify = 'sound_alert_notification';
  static const soundFlash = 'sound_alert_flash';
  static const soundCooldown = 'sound_cooldown_sec';
  static const soundAutoStart = 'sound_auto_start';

  static const aiProvider = 'ai_provider';
  static const nvidiaKey = 'nvidia_api_key';
  static const geminiKey = 'gemini_api_key';
  static const geminiModel = 'gemini_model';
  static const aiTemperature = 'ai_temperature';
  static const aiReplyLength = 'ai_reply_length';
}

enum AiProviderType { nvidia, gemini }

enum AiReplyLength { short, balanced, detailed }

/// Immutable snapshot of all user settings.
class AppSettings {
  const AppSettings({
    this.themeMode = AppThemeMode.light,
    this.accent = 0,
    this.useDyslexicFont = false,
    this.fontScale = 1.0,
    this.reduceMotion = false,
    this.haptics = true,
    this.speechSource = 'en',
    this.speechTarget = 'ml',
    this.captionFontSize = 24,
    this.keepScreenOn = true,
    this.autoSaveTranscripts = true,
    this.liveTranslation = true,
    this.speakTranslations = false,
    this.soundSensitivity = 1,
    this.soundDisabledCategories = const {'vehicle'},
    this.soundVibrate = true,
    this.soundNotify = true,
    this.soundFlash = true,
    this.soundCooldownSec = 10,
    this.soundAutoStart = false,
    this.aiProvider = AiProviderType.nvidia,
    this.nvidiaKey = '',
    this.geminiKey = '',
    this.geminiModel = 'gemini-flash-lite-latest',
    this.aiTemperature = 0.6,
    this.aiReplyLength = AiReplyLength.balanced,
  });

  final AppThemeMode themeMode;
  final int accent;
  final bool useDyslexicFont;
  final double fontScale;
  final bool reduceMotion;
  final bool haptics;

  final String speechSource;
  final String speechTarget;
  final double captionFontSize;
  final bool keepScreenOn;
  final bool autoSaveTranscripts;
  final bool liveTranslation;
  final bool speakTranslations;

  /// 0 = low, 1 = balanced, 2 = high.
  final int soundSensitivity;
  final Set<String> soundDisabledCategories;
  final bool soundVibrate;
  final bool soundNotify;
  final bool soundFlash;
  final int soundCooldownSec;
  final bool soundAutoStart;

  final AiProviderType aiProvider;
  final String nvidiaKey;
  final String geminiKey;
  final String geminiModel;
  final double aiTemperature;
  final AiReplyLength aiReplyLength;

  AppSettings copyWith({
    AppThemeMode? themeMode,
    int? accent,
    bool? useDyslexicFont,
    double? fontScale,
    bool? reduceMotion,
    bool? haptics,
    String? speechSource,
    String? speechTarget,
    double? captionFontSize,
    bool? keepScreenOn,
    bool? autoSaveTranscripts,
    bool? liveTranslation,
    bool? speakTranslations,
    int? soundSensitivity,
    Set<String>? soundDisabledCategories,
    bool? soundVibrate,
    bool? soundNotify,
    bool? soundFlash,
    int? soundCooldownSec,
    bool? soundAutoStart,
    AiProviderType? aiProvider,
    String? nvidiaKey,
    String? geminiKey,
    String? geminiModel,
    double? aiTemperature,
    AiReplyLength? aiReplyLength,
  }) {
    return AppSettings(
      themeMode: themeMode ?? this.themeMode,
      accent: accent ?? this.accent,
      useDyslexicFont: useDyslexicFont ?? this.useDyslexicFont,
      fontScale: fontScale ?? this.fontScale,
      reduceMotion: reduceMotion ?? this.reduceMotion,
      haptics: haptics ?? this.haptics,
      speechSource: speechSource ?? this.speechSource,
      speechTarget: speechTarget ?? this.speechTarget,
      captionFontSize: captionFontSize ?? this.captionFontSize,
      keepScreenOn: keepScreenOn ?? this.keepScreenOn,
      autoSaveTranscripts: autoSaveTranscripts ?? this.autoSaveTranscripts,
      liveTranslation: liveTranslation ?? this.liveTranslation,
      speakTranslations: speakTranslations ?? this.speakTranslations,
      soundSensitivity: soundSensitivity ?? this.soundSensitivity,
      soundDisabledCategories:
          soundDisabledCategories ?? this.soundDisabledCategories,
      soundVibrate: soundVibrate ?? this.soundVibrate,
      soundNotify: soundNotify ?? this.soundNotify,
      soundFlash: soundFlash ?? this.soundFlash,
      soundCooldownSec: soundCooldownSec ?? this.soundCooldownSec,
      soundAutoStart: soundAutoStart ?? this.soundAutoStart,
      aiProvider: aiProvider ?? this.aiProvider,
      nvidiaKey: nvidiaKey ?? this.nvidiaKey,
      geminiKey: geminiKey ?? this.geminiKey,
      geminiModel: geminiModel ?? this.geminiModel,
      aiTemperature: aiTemperature ?? this.aiTemperature,
      aiReplyLength: aiReplyLength ?? this.aiReplyLength,
    );
  }

  static AppSettings fromPrefs(SharedPreferences p) {
    const d = AppSettings();
    T enumOf<T extends Enum>(List<T> values, String key, T fallback) {
      final raw = p.getString(key);
      return values.firstWhere((v) => v.name == raw, orElse: () => fallback);
    }

    return AppSettings(
      themeMode: enumOf(AppThemeMode.values, SettingsKeys.themeMode, d.themeMode),
      accent: p.getInt(SettingsKeys.accent) ?? d.accent,
      useDyslexicFont: p.getBool(SettingsKeys.dyslexicFont) ?? d.useDyslexicFont,
      fontScale: p.getDouble(SettingsKeys.fontScale) ?? d.fontScale,
      reduceMotion: p.getBool(SettingsKeys.reduceMotion) ?? d.reduceMotion,
      haptics: p.getBool(SettingsKeys.haptics) ?? d.haptics,
      speechSource: p.getString(SettingsKeys.speechSource) ?? d.speechSource,
      speechTarget: p.getString(SettingsKeys.speechTarget) ?? d.speechTarget,
      captionFontSize: p.getDouble(SettingsKeys.captionSize) ?? d.captionFontSize,
      keepScreenOn: p.getBool(SettingsKeys.keepScreenOn) ?? d.keepScreenOn,
      autoSaveTranscripts:
          p.getBool(SettingsKeys.autoSaveTranscripts) ?? d.autoSaveTranscripts,
      liveTranslation: p.getBool(SettingsKeys.liveTranslation) ?? d.liveTranslation,
      speakTranslations:
          p.getBool(SettingsKeys.speakTranslations) ?? d.speakTranslations,
      soundSensitivity: p.getInt(SettingsKeys.soundSensitivity) ?? d.soundSensitivity,
      soundDisabledCategories:
          p.getStringList(SettingsKeys.soundDisabledCategories)?.toSet() ??
              d.soundDisabledCategories,
      soundVibrate: p.getBool(SettingsKeys.soundVibrate) ?? d.soundVibrate,
      soundNotify: p.getBool(SettingsKeys.soundNotify) ?? d.soundNotify,
      soundFlash: p.getBool(SettingsKeys.soundFlash) ?? d.soundFlash,
      soundCooldownSec: p.getInt(SettingsKeys.soundCooldown) ?? d.soundCooldownSec,
      soundAutoStart: p.getBool(SettingsKeys.soundAutoStart) ?? d.soundAutoStart,
      aiProvider: enumOf(AiProviderType.values, SettingsKeys.aiProvider, d.aiProvider),
      nvidiaKey: p.getString(SettingsKeys.nvidiaKey) ?? d.nvidiaKey,
      geminiKey: p.getString(SettingsKeys.geminiKey) ?? d.geminiKey,
      geminiModel: p.getString(SettingsKeys.geminiModel) ?? d.geminiModel,
      aiTemperature: p.getDouble(SettingsKeys.aiTemperature) ?? d.aiTemperature,
      aiReplyLength:
          enumOf(AiReplyLength.values, SettingsKeys.aiReplyLength, d.aiReplyLength),
    );
  }
}

/// Synchronously available SharedPreferences, preloaded in `main()`.
final sharedPrefsProvider = Provider<SharedPreferences>(
  (ref) => throw UnimplementedError('sharedPrefsProvider must be overridden'),
);

/// Application settings, persisted to SharedPreferences.
final settingsProvider =
    NotifierProvider<SettingsNotifier, AppSettings>(SettingsNotifier.new);

class SettingsNotifier extends Notifier<AppSettings> {
  SharedPreferences get _p => ref.read(sharedPrefsProvider);

  @override
  AppSettings build() => AppSettings.fromPrefs(ref.watch(sharedPrefsProvider));

  void _set(AppSettings next) {
    state = next;
  }

  Future<void> setThemeMode(AppThemeMode v) async {
    _set(state.copyWith(themeMode: v));
    await _p.setString(SettingsKeys.themeMode, v.name);
  }

  Future<void> setAccent(int v) async {
    _set(state.copyWith(accent: v));
    await _p.setInt(SettingsKeys.accent, v);
  }

  Future<void> setDyslexicFont(bool v) async {
    _set(state.copyWith(useDyslexicFont: v));
    await _p.setBool(SettingsKeys.dyslexicFont, v);
  }

  Future<void> setFontScale(double v) async {
    final s = v.clamp(0.8, 1.6).toDouble();
    _set(state.copyWith(fontScale: s));
    await _p.setDouble(SettingsKeys.fontScale, s);
  }

  Future<void> setReduceMotion(bool v) async {
    _set(state.copyWith(reduceMotion: v));
    await _p.setBool(SettingsKeys.reduceMotion, v);
  }

  Future<void> setHaptics(bool v) async {
    _set(state.copyWith(haptics: v));
    await _p.setBool(SettingsKeys.haptics, v);
  }

  Future<void> setSpeechLanguages({String? source, String? target}) async {
    _set(state.copyWith(speechSource: source, speechTarget: target));
    if (source != null) await _p.setString(SettingsKeys.speechSource, source);
    if (target != null) await _p.setString(SettingsKeys.speechTarget, target);
  }

  Future<void> setCaptionFontSize(double v) async {
    _set(state.copyWith(captionFontSize: v));
    await _p.setDouble(SettingsKeys.captionSize, v);
  }

  Future<void> setKeepScreenOn(bool v) async {
    _set(state.copyWith(keepScreenOn: v));
    await _p.setBool(SettingsKeys.keepScreenOn, v);
  }

  Future<void> setAutoSaveTranscripts(bool v) async {
    _set(state.copyWith(autoSaveTranscripts: v));
    await _p.setBool(SettingsKeys.autoSaveTranscripts, v);
  }

  Future<void> setLiveTranslation(bool v) async {
    _set(state.copyWith(liveTranslation: v));
    await _p.setBool(SettingsKeys.liveTranslation, v);
  }

  Future<void> setSpeakTranslations(bool v) async {
    _set(state.copyWith(speakTranslations: v));
    await _p.setBool(SettingsKeys.speakTranslations, v);
  }

  Future<void> setSoundSensitivity(int v) async {
    _set(state.copyWith(soundSensitivity: v));
    await _p.setInt(SettingsKeys.soundSensitivity, v);
  }

  Future<void> setSoundCategoryEnabled(String id, bool enabled) async {
    final next = {...state.soundDisabledCategories};
    enabled ? next.remove(id) : next.add(id);
    _set(state.copyWith(soundDisabledCategories: next));
    await _p.setStringList(SettingsKeys.soundDisabledCategories, next.toList());
  }

  Future<void> setSoundVibrate(bool v) async {
    _set(state.copyWith(soundVibrate: v));
    await _p.setBool(SettingsKeys.soundVibrate, v);
  }

  Future<void> setSoundNotify(bool v) async {
    _set(state.copyWith(soundNotify: v));
    await _p.setBool(SettingsKeys.soundNotify, v);
  }

  Future<void> setSoundFlash(bool v) async {
    _set(state.copyWith(soundFlash: v));
    await _p.setBool(SettingsKeys.soundFlash, v);
  }

  Future<void> setSoundCooldown(int v) async {
    _set(state.copyWith(soundCooldownSec: v));
    await _p.setInt(SettingsKeys.soundCooldown, v);
  }

  Future<void> setSoundAutoStart(bool v) async {
    _set(state.copyWith(soundAutoStart: v));
    await _p.setBool(SettingsKeys.soundAutoStart, v);
  }

  Future<void> setAiProvider(AiProviderType v) async {
    _set(state.copyWith(aiProvider: v));
    await _p.setString(SettingsKeys.aiProvider, v.name);
  }

  Future<void> setNvidiaKey(String v) async {
    _set(state.copyWith(nvidiaKey: v.trim()));
    await _p.setString(SettingsKeys.nvidiaKey, v.trim());
  }

  Future<void> setGeminiKey(String v) async {
    _set(state.copyWith(geminiKey: v.trim()));
    await _p.setString(SettingsKeys.geminiKey, v.trim());
  }

  Future<void> setGeminiModel(String v) async {
    final m = v.trim().isEmpty ? const AppSettings().geminiModel : v.trim();
    _set(state.copyWith(geminiModel: m));
    await _p.setString(SettingsKeys.geminiModel, m);
  }

  Future<void> setAiTemperature(double v) async {
    _set(state.copyWith(aiTemperature: v));
    await _p.setDouble(SettingsKeys.aiTemperature, v);
  }

  Future<void> setAiReplyLength(AiReplyLength v) async {
    _set(state.copyWith(aiReplyLength: v));
    await _p.setString(SettingsKeys.aiReplyLength, v.name);
  }

  /// Restores every setting (except API keys) to defaults.
  Future<void> resetToDefaults() async {
    final keep = {
      SettingsKeys.nvidiaKey: _p.getString(SettingsKeys.nvidiaKey),
      SettingsKeys.geminiKey: _p.getString(SettingsKeys.geminiKey),
    };
    for (final key in _p.getKeys().toList()) {
      if (!keep.containsKey(key)) await _p.remove(key);
    }
    log.i('Settings reset to defaults');
    _set(AppSettings.fromPrefs(_p));
  }
}
