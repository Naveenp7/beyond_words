import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/database/app_database.dart';
import '../../../core/utils/logger.dart';

part 'reading_providers.g.dart';

@riverpod
AppDatabase appDatabase(AppDatabaseRef ref) {
  final db = AppDatabase();
  ref.onDispose(db.close);
  return db;
}

/// Personalization themes for reading view.
enum ReadingTheme {
  light,
  dark,
  sepia,
}

/// Highlight options during active reading.
enum HighlightMode {
  none,
  word,
  sentence,
  paragraph,
}

/// Holds all personalization preferences for the reading workspace.
class ReadingPreferencesState {
  const ReadingPreferencesState({
    required this.fontFamily,
    required this.fontSize,
    required this.lineHeight,
    required this.letterSpacing,
    required this.wordSpacing,
    required this.readingTheme,
    required this.showReadingRuler,
    required this.readingRulerHeight,
    required this.readingRulerPosition,
    required this.highlightMode,
    required this.readingSpeed,
  });

  final String fontFamily;
  final double fontSize;
  final double lineHeight;
  final double letterSpacing;
  final double wordSpacing;
  final ReadingTheme readingTheme;
  final bool showReadingRuler;
  final double readingRulerHeight;
  final double readingRulerPosition;
  final HighlightMode highlightMode;
  final double readingSpeed;

  ReadingPreferencesState copyWith({
    String? fontFamily,
    double? fontSize,
    double? lineHeight,
    double? letterSpacing,
    double? wordSpacing,
    ReadingTheme? readingTheme,
    bool? showReadingRuler,
    double? readingRulerHeight,
    double? readingRulerPosition,
    HighlightMode? highlightMode,
    double? readingSpeed,
  }) {
    return ReadingPreferencesState(
      fontFamily: fontFamily ?? this.fontFamily,
      fontSize: fontSize ?? this.fontSize,
      lineHeight: lineHeight ?? this.lineHeight,
      letterSpacing: letterSpacing ?? this.letterSpacing,
      wordSpacing: wordSpacing ?? this.wordSpacing,
      readingTheme: readingTheme ?? this.readingTheme,
      showReadingRuler: showReadingRuler ?? this.showReadingRuler,
      readingRulerHeight: readingRulerHeight ?? this.readingRulerHeight,
      readingRulerPosition: readingRulerPosition ?? this.readingRulerPosition,
      highlightMode: highlightMode ?? this.highlightMode,
      readingSpeed: readingSpeed ?? this.readingSpeed,
    );
  }
}

@riverpod
class ReadingPreferences extends _$ReadingPreferences {
  @override
  ReadingPreferencesState build() {
    _loadPreferences();
    return const ReadingPreferencesState(
      fontFamily: 'Inter',
      fontSize: 18.0,
      lineHeight: 1.5,
      letterSpacing: 0.0,
      wordSpacing: 0.0,
      readingTheme: ReadingTheme.light,
      showReadingRuler: false,
      readingRulerHeight: 40.0,
      readingRulerPosition: 200.0,
      highlightMode: HighlightMode.none,
      readingSpeed: 1.0,
    );
  }

  Future<void> _loadPreferences() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      state = ReadingPreferencesState(
        fontFamily: prefs.getString(AppConstants.prefFontFamily) ?? 'Inter',
        fontSize: prefs.getDouble(AppConstants.prefFontScale) != null
            ? (prefs.getDouble(AppConstants.prefFontScale)! * 18.0)
            : 18.0,
        lineHeight: prefs.getDouble(AppConstants.prefLineHeight) ?? 1.5,
        letterSpacing: prefs.getDouble(AppConstants.prefLetterSpacing) ?? 0.0,
        wordSpacing: prefs.getDouble(AppConstants.prefWordSpacing) ?? 0.0,
        readingTheme: ReadingTheme.values.firstWhere(
          (t) => t.name == prefs.getString(AppConstants.prefReadingTheme),
          orElse: () => ReadingTheme.light,
        ),
        showReadingRuler: prefs.getBool('show_reading_ruler') ?? false,
        readingRulerHeight: prefs.getDouble('reading_ruler_height') ?? 40.0,
        readingRulerPosition: prefs.getDouble('reading_ruler_position') ?? 200.0,
        highlightMode: HighlightMode.values.firstWhere(
          (m) => m.name == prefs.getString('highlight_mode'),
          orElse: () => HighlightMode.none,
        ),
        readingSpeed: prefs.getDouble(AppConstants.prefReadingSpeed) ?? 1.0,
      );
    } catch (e) {
      log.e('Failed to load reading preferences', error: e);
    }
  }

  Future<void> updateFontFamily(String family) async {
    state = state.copyWith(fontFamily: family);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(AppConstants.prefFontFamily, family);
  }

  Future<void> updateFontSize(double size) async {
    state = state.copyWith(fontSize: size);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setDouble(AppConstants.prefFontScale, size / 18.0);
  }

  Future<void> updateLineHeight(double height) async {
    state = state.copyWith(lineHeight: height);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setDouble(AppConstants.prefLineHeight, height);
  }

  Future<void> updateLetterSpacing(double spacing) async {
    state = state.copyWith(letterSpacing: spacing);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setDouble(AppConstants.prefLetterSpacing, spacing);
  }

  Future<void> updateWordSpacing(double spacing) async {
    state = state.copyWith(wordSpacing: spacing);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setDouble(AppConstants.prefWordSpacing, spacing);
  }

  Future<void> updateReadingTheme(ReadingTheme theme) async {
    state = state.copyWith(readingTheme: theme);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(AppConstants.prefReadingTheme, theme.name);
  }

  Future<void> toggleReadingRuler(bool show) async {
    state = state.copyWith(showReadingRuler: show);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('show_reading_ruler', show);
  }

  Future<void> updateReadingRulerHeight(double height) async {
    state = state.copyWith(readingRulerHeight: height);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setDouble('reading_ruler_height', height);
  }

  Future<void> updateReadingRulerPosition(double pos) async {
    state = state.copyWith(readingRulerPosition: pos);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setDouble('reading_ruler_position', pos);
  }

  Future<void> updateHighlightMode(HighlightMode mode) async {
    state = state.copyWith(highlightMode: mode);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('highlight_mode', mode.name);
  }

  Future<void> updateReadingSpeed(double speed) async {
    state = state.copyWith(readingSpeed: speed);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setDouble(AppConstants.prefReadingSpeed, speed);
  }
}
