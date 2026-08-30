/// Application-wide constants.
///
/// Centralizes magic strings and values to avoid duplication
/// and make refactoring safe.
class AppConstants {
  const AppConstants._();

  // ── App Identity ──
  static const String appName = 'Beyond Words';
  static const String appTagline = 'AI-Powered Unified Assistive Platform';
  static const String appVersion = '1.0.0';
  static const String packageName = 'com.beyondwords.beyond_words';

  // ── Database ──
  static const String databaseName = 'beyond_words_db';
  static const int databaseVersion = 1;

  // ── Shared Preferences Keys ──
  static const String prefThemeMode = 'theme_mode';
  static const String prefFontFamily = 'font_family';
  static const String prefFontScale = 'font_scale';
  static const String prefHighContrast = 'high_contrast';
  static const String prefColorBlindMode = 'color_blind_mode';
  static const String prefReadingTheme = 'reading_theme';
  static const String prefNvidiaApiKey = 'nvidia_api_key';
  static const String prefLibreTranslateUrl = 'libre_translate_url';
  static const String prefWhisperModel = 'whisper_model';
  static const String prefSpeechLanguage = 'speech_language';
  static const String prefSoundAlertVibration = 'sound_alert_vibration';
  static const String prefSoundAlertNotification = 'sound_alert_notification';
  static const String prefSoundAlertFlash = 'sound_alert_flash';
  static const String prefReadingSpeed = 'reading_speed';
  static const String prefLetterSpacing = 'letter_spacing';
  static const String prefWordSpacing = 'word_spacing';
  static const String prefLineHeight = 'line_height';
  static const String prefOnboardingComplete = 'onboarding_complete';

  // ── Supported Languages ──
  static const Map<String, String> supportedLanguages = {
    'en': 'English',
    'ml': 'Malayalam',
    'es': 'Spanish',
    'fr': 'French',
    'de': 'German',
    'hi': 'Hindi',
    'ja': 'Japanese',
    'ko': 'Korean',
    'zh': 'Chinese',
    'ar': 'Arabic',
    'pt': 'Portuguese',
  };
}
