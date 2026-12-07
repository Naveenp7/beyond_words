/// Supported languages across speech recognition, translation and TTS.
///
/// Focused on major Indian languages plus English. Each entry carries the
/// locale identifiers used by the Android speech recognizer and the TTS
/// engine, plus the Unicode block used for script auto-detection.
class AppLanguage {
  const AppLanguage({
    required this.code,
    required this.name,
    required this.nativeName,
    required this.speechLocale,
    required this.ttsLocale,
    this.scriptStart,
    this.scriptEnd,
  });

  /// ISO-639-1 code used by translation services (e.g. `ml`).
  final String code;

  /// English display name.
  final String name;

  /// Name written in the language's own script.
  final String nativeName;

  /// Locale passed to the speech recognizer (e.g. `ml_IN`).
  final String speechLocale;

  /// Locale passed to the TTS engine (e.g. `ml-IN`).
  final String ttsLocale;

  /// Unicode range of the script, used to auto-detect text language.
  final int? scriptStart;
  final int? scriptEnd;

  String get label => name == nativeName ? name : '$name · $nativeName';
}

class AppLanguages {
  const AppLanguages._();

  static const List<AppLanguage> all = [
    AppLanguage(
      code: 'en',
      name: 'English',
      nativeName: 'English',
      speechLocale: 'en_IN',
      ttsLocale: 'en-IN',
    ),
    AppLanguage(
      code: 'ml',
      name: 'Malayalam',
      nativeName: 'മലയാളം',
      speechLocale: 'ml_IN',
      ttsLocale: 'ml-IN',
      scriptStart: 0x0D00,
      scriptEnd: 0x0D7F,
    ),
    AppLanguage(
      code: 'hi',
      name: 'Hindi',
      nativeName: 'हिन्दी',
      speechLocale: 'hi_IN',
      ttsLocale: 'hi-IN',
      scriptStart: 0x0900,
      scriptEnd: 0x097F,
    ),
    AppLanguage(
      code: 'ta',
      name: 'Tamil',
      nativeName: 'தமிழ்',
      speechLocale: 'ta_IN',
      ttsLocale: 'ta-IN',
      scriptStart: 0x0B80,
      scriptEnd: 0x0BFF,
    ),
    AppLanguage(
      code: 'te',
      name: 'Telugu',
      nativeName: 'తెలుగు',
      speechLocale: 'te_IN',
      ttsLocale: 'te-IN',
      scriptStart: 0x0C00,
      scriptEnd: 0x0C7F,
    ),
    AppLanguage(
      code: 'kn',
      name: 'Kannada',
      nativeName: 'ಕನ್ನಡ',
      speechLocale: 'kn_IN',
      ttsLocale: 'kn-IN',
      scriptStart: 0x0C80,
      scriptEnd: 0x0CFF,
    ),
    AppLanguage(
      code: 'bn',
      name: 'Bengali',
      nativeName: 'বাংলা',
      speechLocale: 'bn_IN',
      ttsLocale: 'bn-IN',
      scriptStart: 0x0980,
      scriptEnd: 0x09FF,
    ),
    AppLanguage(
      code: 'mr',
      name: 'Marathi',
      nativeName: 'मराठी',
      speechLocale: 'mr_IN',
      ttsLocale: 'mr-IN',
    ),
    AppLanguage(
      code: 'gu',
      name: 'Gujarati',
      nativeName: 'ગુજરાતી',
      speechLocale: 'gu_IN',
      ttsLocale: 'gu-IN',
      scriptStart: 0x0A80,
      scriptEnd: 0x0AFF,
    ),
    AppLanguage(
      code: 'pa',
      name: 'Punjabi',
      nativeName: 'ਪੰਜਾਬੀ',
      speechLocale: 'pa_IN',
      ttsLocale: 'pa-IN',
      scriptStart: 0x0A00,
      scriptEnd: 0x0A7F,
    ),
    AppLanguage(
      code: 'ur',
      name: 'Urdu',
      nativeName: 'اردو',
      speechLocale: 'ur_IN',
      ttsLocale: 'ur-IN',
      scriptStart: 0x0600,
      scriptEnd: 0x06FF,
    ),
  ];

  static AppLanguage byCode(String code) =>
      all.firstWhere((l) => l.code == code, orElse: () => all.first);

  static String nameOf(String code) => byCode(code).name;

  /// Detects the dominant language of [text] from its script.
  ///
  /// Devanagari is reported as Hindi. Latin text falls back to English.
  static AppLanguage detect(String text) {
    final counts = <String, int>{};
    var latin = 0;
    for (final rune in text.runes) {
      if ((rune >= 0x41 && rune <= 0x5A) || (rune >= 0x61 && rune <= 0x7A)) {
        latin++;
        continue;
      }
      for (final lang in all) {
        final s = lang.scriptStart;
        final e = lang.scriptEnd;
        if (s != null && e != null && rune >= s && rune <= e) {
          counts[lang.code] = (counts[lang.code] ?? 0) + 1;
          break;
        }
      }
    }
    if (counts.isEmpty) return all.first;
    final best = counts.entries.reduce((a, b) => a.value >= b.value ? a : b);
    if (latin > best.value * 2) return all.first;
    return byCode(best.key);
  }
}
