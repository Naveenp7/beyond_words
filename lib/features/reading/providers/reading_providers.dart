import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../core/theme/app_colors.dart';
import '../../settings/providers/settings_providers.dart';

export '../../../core/database/database_provider.dart' show appDatabaseProvider;

/// Page colours for the reading view.
enum ReadingTheme {
  paper('Paper', Color(0xFFFFFFFF), Color(0xFF1A1C2E)),
  cream('Cream', Color(0xFFFDF6E3), Color(0xFF2E2A24)),
  sepia('Sepia', AppColors.sepiaBackground, AppColors.sepiaText),
  mint('Mint', Color(0xFFE8F5E9), Color(0xFF1B2E1F)),
  sky('Sky', Color(0xFFE3F2FD), Color(0xFF102A43)),
  dark('Night', Color(0xFF15171F), Color(0xFFE8E8EE));

  const ReadingTheme(this.label, this.background, this.text);
  final String label;
  final Color background;
  final Color text;
}

/// Holds all personalisation preferences for the reading view.
class ReadingPreferencesState {
  const ReadingPreferencesState({
    this.useDyslexicFont = false,
    this.fontSize = 20,
    this.lineHeight = 1.6,
    this.letterSpacing = 0.3,
    this.wordSpacing = 1.0,
    this.readingTheme = ReadingTheme.paper,
    this.showReadingRuler = false,
    this.readingRulerHeight = 56,
    this.readingRulerPosition = 220,
    this.bionicReading = false,
    this.readingSpeed = 1.0,
    this.pitch = 1.0,
  });

  final bool useDyslexicFont;
  final double fontSize;
  final double lineHeight;
  final double letterSpacing;
  final double wordSpacing;
  final ReadingTheme readingTheme;
  final bool showReadingRuler;
  final double readingRulerHeight;
  final double readingRulerPosition;
  final bool bionicReading;

  /// 0.5 – 2.0 (1.0 = normal).
  final double readingSpeed;
  final double pitch;

  String? get fontFamily => useDyslexicFont ? 'OpenDyslexic' : null;

  ReadingPreferencesState copyWith({
    bool? useDyslexicFont,
    double? fontSize,
    double? lineHeight,
    double? letterSpacing,
    double? wordSpacing,
    ReadingTheme? readingTheme,
    bool? showReadingRuler,
    double? readingRulerHeight,
    double? readingRulerPosition,
    bool? bionicReading,
    double? readingSpeed,
    double? pitch,
  }) {
    return ReadingPreferencesState(
      useDyslexicFont: useDyslexicFont ?? this.useDyslexicFont,
      fontSize: fontSize ?? this.fontSize,
      lineHeight: lineHeight ?? this.lineHeight,
      letterSpacing: letterSpacing ?? this.letterSpacing,
      wordSpacing: wordSpacing ?? this.wordSpacing,
      readingTheme: readingTheme ?? this.readingTheme,
      showReadingRuler: showReadingRuler ?? this.showReadingRuler,
      readingRulerHeight: readingRulerHeight ?? this.readingRulerHeight,
      readingRulerPosition: readingRulerPosition ?? this.readingRulerPosition,
      bionicReading: bionicReading ?? this.bionicReading,
      readingSpeed: readingSpeed ?? this.readingSpeed,
      pitch: pitch ?? this.pitch,
    );
  }
}

final readingPreferencesProvider =
    NotifierProvider<ReadingPreferences, ReadingPreferencesState>(
  ReadingPreferences.new,
);

class ReadingPreferences extends Notifier<ReadingPreferencesState> {
  static const _k = 'reading.';

  @override
  ReadingPreferencesState build() {
    final p = ref.watch(sharedPrefsProvider);
    const d = ReadingPreferencesState();
    return ReadingPreferencesState(
      useDyslexicFont: p.getBool('${_k}dyslexic') ?? d.useDyslexicFont,
      fontSize: p.getDouble('${_k}fontSize') ?? d.fontSize,
      lineHeight: p.getDouble('${_k}lineHeight') ?? d.lineHeight,
      letterSpacing: p.getDouble('${_k}letterSpacing') ?? d.letterSpacing,
      wordSpacing: p.getDouble('${_k}wordSpacing') ?? d.wordSpacing,
      readingTheme: ReadingTheme.values.firstWhere(
        (t) => t.name == p.getString('${_k}theme'),
        orElse: () => d.readingTheme,
      ),
      showReadingRuler: p.getBool('${_k}ruler') ?? d.showReadingRuler,
      readingRulerHeight: p.getDouble('${_k}rulerHeight') ?? d.readingRulerHeight,
      readingRulerPosition: p.getDouble('${_k}rulerPos') ?? d.readingRulerPosition,
      bionicReading: p.getBool('${_k}bionic') ?? d.bionicReading,
      readingSpeed: p.getDouble('${_k}speed') ?? d.readingSpeed,
      pitch: p.getDouble('${_k}pitch') ?? d.pitch,
    );
  }

  SharedPreferences get _p => ref.read(sharedPrefsProvider);

  void setDyslexicFont(bool v) {
    state = state.copyWith(useDyslexicFont: v);
    _p.setBool('${_k}dyslexic', v);
  }

  void setFontSize(double v) {
    state = state.copyWith(fontSize: v);
    _p.setDouble('${_k}fontSize', v);
  }

  void setLineHeight(double v) {
    state = state.copyWith(lineHeight: v);
    _p.setDouble('${_k}lineHeight', v);
  }

  void setLetterSpacing(double v) {
    state = state.copyWith(letterSpacing: v);
    _p.setDouble('${_k}letterSpacing', v);
  }

  void setWordSpacing(double v) {
    state = state.copyWith(wordSpacing: v);
    _p.setDouble('${_k}wordSpacing', v);
  }

  void setTheme(ReadingTheme v) {
    state = state.copyWith(readingTheme: v);
    _p.setString('${_k}theme', v.name);
  }

  void setRuler(bool v) {
    state = state.copyWith(showReadingRuler: v);
    _p.setBool('${_k}ruler', v);
  }

  void setRulerHeight(double v) {
    state = state.copyWith(readingRulerHeight: v);
    _p.setDouble('${_k}rulerHeight', v);
  }

  void setRulerPosition(double v) {
    state = state.copyWith(readingRulerPosition: v);
    _p.setDouble('${_k}rulerPos', v);
  }

  void setBionic(bool v) {
    state = state.copyWith(bionicReading: v);
    _p.setBool('${_k}bionic', v);
  }

  void setSpeed(double v) {
    state = state.copyWith(readingSpeed: v);
    _p.setDouble('${_k}speed', v);
  }

  void setPitch(double v) {
    state = state.copyWith(pitch: v);
    _p.setDouble('${_k}pitch', v);
  }
}
