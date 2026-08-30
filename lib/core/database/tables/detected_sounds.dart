import 'package:drift/drift.dart';

/// Stores detected sound events from the Sound Awareness module.
///
/// Logs every significant sound detection with classification
/// details for review and alert history.
class DetectedSounds extends Table {
  /// Auto-incrementing primary key.
  IntColumn get id => integer().autoIncrement()();

  /// The classified sound label (e.g., 'Fire alarm', 'Door bell').
  TextColumn get label => text()();

  /// YAMNet category index.
  IntColumn get categoryIndex => integer()();

  /// Confidence score (0.0 to 1.0).
  RealColumn get confidence => real()();

  /// Whether the user was alerted for this detection.
  BoolColumn get wasAlerted =>
      boolean().withDefault(const Constant(true))();

  /// Whether the user dismissed/acknowledged this alert.
  BoolColumn get wasDismissed =>
      boolean().withDefault(const Constant(false))();

  /// When this sound was detected.
  DateTimeColumn get detectedAt =>
      dateTime().withDefault(currentDateAndTime)();
}
