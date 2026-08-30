import 'package:drift/drift.dart';

/// Key-value store for user preferences.
///
/// While SharedPreferences handles simple settings,
/// this table stores complex or exportable user preferences
/// that need to be part of backup/restore operations.
class UserPreferences extends Table {
  /// The preference key (unique identifier).
  TextColumn get key => text()();

  /// The preference value (stored as JSON string for complex types).
  TextColumn get value => text()();

  /// Category for grouping: 'general', 'reading', 'speech',
  /// 'sound', 'ai', 'accessibility'.
  TextColumn get category =>
      text().withDefault(const Constant('general'))();

  /// When this preference was last updated.
  DateTimeColumn get updatedAt =>
      dateTime().withDefault(currentDateAndTime)();

  @override
  Set<Column> get primaryKey => {key};
}
