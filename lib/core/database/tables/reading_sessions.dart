import 'package:drift/drift.dart';

/// Stores reading session history for the Reading Assistant.
///
/// Tracks what the user read, their reading preferences at the time,
/// and progress through the text.
class ReadingSessions extends Table {
  /// Auto-incrementing primary key.
  IntColumn get id => integer().autoIncrement()();

  /// The text content being read.
  TextColumn get content => text()();

  /// Optional title for the reading session.
  TextColumn get title => text().nullable()();

  /// Source of the content: 'ocr', 'manual', 'clipboard', 'file'.
  TextColumn get source => text().withDefault(const Constant('manual'))();

  /// Reference to the OCR entry ID, if sourced from OCR.
  IntColumn get ocrEntryId => integer().nullable()();

  /// Reading progress (0.0 to 1.0).
  RealColumn get progress => real().withDefault(const Constant(0.0))();

  /// Font family used during this session.
  TextColumn get fontFamily => text().withDefault(const Constant('Inter'))();

  /// Font size used during this session.
  RealColumn get fontSize => real().withDefault(const Constant(18.0))();

  /// Line height multiplier.
  RealColumn get lineHeight => real().withDefault(const Constant(1.5))();

  /// Letter spacing in logical pixels.
  RealColumn get letterSpacing => real().withDefault(const Constant(0.0))();

  /// Word spacing in logical pixels.
  RealColumn get wordSpacing => real().withDefault(const Constant(0.0))();

  /// Theme used: 'light', 'dark', 'sepia'.
  TextColumn get readingTheme =>
      text().withDefault(const Constant('light'))();

  /// Whether this session has been favorited.
  BoolColumn get isFavorite =>
      boolean().withDefault(const Constant(false))();

  /// When this session was created.
  DateTimeColumn get createdAt =>
      dateTime().withDefault(currentDateAndTime)();

  /// When this session was last opened.
  DateTimeColumn get lastOpenedAt =>
      dateTime().withDefault(currentDateAndTime)();
}
