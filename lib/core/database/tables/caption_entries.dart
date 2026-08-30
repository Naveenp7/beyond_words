import 'package:drift/drift.dart';

/// Stores speech-to-text caption entries from the Speech Assistant.
///
/// Each entry represents a transcription session or segment,
/// with optional translation and metadata.
class CaptionEntries extends Table {
  /// Auto-incrementing primary key.
  IntColumn get id => integer().autoIncrement()();

  /// The original transcribed text.
  TextColumn get originalText => text()();

  /// The translated text, if translation was performed.
  TextColumn get translatedText => text().nullable()();

  /// Source language code (e.g., 'en', 'es').
  TextColumn get sourceLanguage => text().withDefault(const Constant('en'))();

  /// Target language code for translation.
  TextColumn get targetLanguage => text().nullable()();

  /// Duration of the audio segment in seconds.
  IntColumn get durationSeconds => integer().withDefault(const Constant(0))();

  /// Whether this entry has been favorited/bookmarked.
  BoolColumn get isFavorite =>
      boolean().withDefault(const Constant(false))();

  /// When this caption was created.
  DateTimeColumn get createdAt =>
      dateTime().withDefault(currentDateAndTime)();
}
