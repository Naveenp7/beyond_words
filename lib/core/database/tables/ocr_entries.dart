import 'package:drift/drift.dart';

/// Stores OCR text extraction results from the Reading Assistant.
///
/// Each entry represents one image → text extraction operation,
/// preserving both the source image path and extracted content.
class OcrEntries extends Table {
  /// Auto-incrementing primary key.
  IntColumn get id => integer().autoIncrement()();

  /// Path to the source image (local file path).
  TextColumn get imagePath => text()();

  /// The extracted text from OCR.
  TextColumn get extractedText => text()();

  /// Optional title given by the user.
  TextColumn get title => text().nullable()();

  /// The language detected or specified.
  TextColumn get language => text().withDefault(const Constant('en'))();

  /// Whether this entry has been favorited.
  BoolColumn get isFavorite =>
      boolean().withDefault(const Constant(false))();

  /// When this OCR was performed.
  DateTimeColumn get createdAt =>
      dateTime().withDefault(currentDateAndTime)();
}
