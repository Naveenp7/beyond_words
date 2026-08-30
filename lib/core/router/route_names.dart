/// Centralized route name constants.
///
/// Avoids magic strings in navigation and makes
/// refactoring route paths safe.
class RouteNames {
  const RouteNames._();

  // ── Shell Routes ──
  static const String home = 'home';
  static const String speech = 'speech';
  static const String reading = 'reading';
  static const String sound = 'sound';
  static const String ai = 'ai';

  // ── Top-Level Routes ──
  static const String settings = 'settings';
  static const String settingsTheme = 'settings-theme';
  static const String settingsAccessibility = 'settings-accessibility';
  static const String settingsAi = 'settings-ai';
  static const String settingsSpeech = 'settings-speech';
  static const String settingsReading = 'settings-reading';
  static const String settingsSound = 'settings-sound';

  // ── Speech Sub-Routes ──
  static const String captionHistory = 'caption-history';

  // ── Reading Sub-Routes ──
  static const String ocrCapture = 'ocr-capture';
  static const String readingView = 'reading-view';
  static const String readingHistory = 'reading-history';

  // ── Sound Sub-Routes ──
  static const String soundHistory = 'sound-history';

  // ── AI Sub-Routes ──
  static const String aiChat = 'ai-chat';
  static const String aiConversations = 'ai-conversations';

  // ── Route Paths ──
  static const String homePath = '/';
  static const String speechPath = '/speech';
  static const String readingPath = '/reading';
  static const String soundPath = '/sound';
  static const String aiPath = '/ai';
  static const String settingsPath = '/settings';
}
