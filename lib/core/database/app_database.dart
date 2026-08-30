import 'package:drift/drift.dart';
import 'package:drift_flutter/drift_flutter.dart';

import '../constants/app_constants.dart';
import 'tables/caption_entries.dart';
import 'tables/chat_messages.dart';
import 'tables/detected_sounds.dart';
import 'tables/ocr_entries.dart';
import 'tables/reading_sessions.dart';
import 'tables/user_preferences.dart';

part 'app_database.g.dart';

/// The central Drift database for Beyond Words.
///
/// All local data persistence flows through this class.
/// Uses SQLite under the hood via [drift_flutter] for
/// cross-platform file management.
///
/// Tables:
/// - [CaptionEntries] — Speech transcription history
/// - [OcrEntries] — OCR text extraction history
/// - [ReadingSessions] — Reading session history
/// - [ChatMessages] — AI chat conversation history
/// - [DetectedSounds] — Sound detection event log
/// - [UserPreferences] — Exportable user preferences
@DriftDatabase(
  tables: [
    CaptionEntries,
    OcrEntries,
    ReadingSessions,
    ChatMessages,
    DetectedSounds,
    UserPreferences,
  ],
)
class AppDatabase extends _$AppDatabase {
  AppDatabase() : super(_openConnection());

  /// Named constructor for testing with a custom [QueryExecutor].
  AppDatabase.forTesting(super.e);

  @override
  int get schemaVersion => AppConstants.databaseVersion;

  @override
  MigrationStrategy get migration {
    return MigrationStrategy(
      onCreate: (Migrator m) async {
        await m.createAll();
      },
      onUpgrade: (Migrator m, int from, int to) async {
        // Future migrations go here.
        // Example:
        // if (from < 2) {
        //   await m.addColumn(captionEntries, captionEntries.newColumn);
        // }
      },
      beforeOpen: (details) async {
        // Enable foreign keys for referential integrity.
        await customStatement('PRAGMA foreign_keys = ON');
      },
    );
  }

  // ──────────────────────────────────────────────────────────
  // Caption Entries (Speech Assistant)
  // ──────────────────────────────────────────────────────────

  /// Inserts a new caption entry and returns its ID.
  Future<int> insertCaption(CaptionEntriesCompanion entry) {
    return into(captionEntries).insert(entry);
  }

  /// Retrieves all captions, newest first.
  Future<List<CaptionEntry>> getAllCaptions() {
    return (select(captionEntries)
          ..orderBy([(t) => OrderingTerm.desc(t.createdAt)]))
        .get();
  }

  /// Watches all captions as a reactive stream.
  Stream<List<CaptionEntry>> watchAllCaptions() {
    return (select(captionEntries)
          ..orderBy([(t) => OrderingTerm.desc(t.createdAt)]))
        .watch();
  }

  /// Deletes a caption by [id].
  Future<int> deleteCaption(int id) {
    return (delete(captionEntries)..where((t) => t.id.equals(id))).go();
  }

  /// Toggles the favorite status of a caption.
  Future<void> toggleCaptionFavorite(int id, {required bool isFavorite}) {
    return (update(captionEntries)..where((t) => t.id.equals(id)))
        .write(CaptionEntriesCompanion(isFavorite: Value(isFavorite)));
  }

  // ──────────────────────────────────────────────────────────
  // OCR Entries (Reading Assistant)
  // ──────────────────────────────────────────────────────────

  /// Inserts a new OCR entry and returns its ID.
  Future<int> insertOcrEntry(OcrEntriesCompanion entry) {
    return into(ocrEntries).insert(entry);
  }

  /// Retrieves all OCR entries, newest first.
  Future<List<OcrEntry>> getAllOcrEntries() {
    return (select(ocrEntries)
          ..orderBy([(t) => OrderingTerm.desc(t.createdAt)]))
        .get();
  }

  /// Watches all OCR entries as a reactive stream.
  Stream<List<OcrEntry>> watchAllOcrEntries() {
    return (select(ocrEntries)
          ..orderBy([(t) => OrderingTerm.desc(t.createdAt)]))
        .watch();
  }

  /// Deletes an OCR entry by [id].
  Future<int> deleteOcrEntry(int id) {
    return (delete(ocrEntries)..where((t) => t.id.equals(id))).go();
  }

  // ──────────────────────────────────────────────────────────
  // Reading Sessions
  // ──────────────────────────────────────────────────────────

  /// Inserts a new reading session and returns its ID.
  Future<int> insertReadingSession(ReadingSessionsCompanion session) {
    return into(readingSessions).insert(session);
  }

  /// Retrieves all reading sessions, most recently opened first.
  Future<List<ReadingSession>> getAllReadingSessions() {
    return (select(readingSessions)
          ..orderBy([(t) => OrderingTerm.desc(t.lastOpenedAt)]))
        .get();
  }

  /// Watches all reading sessions as a reactive stream.
  Stream<List<ReadingSession>> watchAllReadingSessions() {
    return (select(readingSessions)
          ..orderBy([(t) => OrderingTerm.desc(t.lastOpenedAt)]))
        .watch();
  }

  /// Updates reading progress for a session.
  Future<void> updateReadingProgress(int id, double progress) {
    return (update(readingSessions)..where((t) => t.id.equals(id))).write(
      ReadingSessionsCompanion(
        progress: Value(progress),
        lastOpenedAt: Value(DateTime.now()),
      ),
    );
  }

  /// Deletes a reading session by [id].
  Future<int> deleteReadingSession(int id) {
    return (delete(readingSessions)..where((t) => t.id.equals(id))).go();
  }

  // ──────────────────────────────────────────────────────────
  // Chat Messages (AI Assistant)
  // ──────────────────────────────────────────────────────────

  /// Inserts a new chat message and returns its ID.
  Future<int> insertChatMessage(ChatMessagesCompanion message) {
    return into(chatMessages).insert(message);
  }

  /// Retrieves all messages for a conversation, oldest first.
  Future<List<ChatMessage>> getConversationMessages(String conversationId) {
    return (select(chatMessages)
          ..where((t) => t.conversationId.equals(conversationId))
          ..orderBy([(t) => OrderingTerm.asc(t.createdAt)]))
        .get();
  }

  /// Watches messages for a conversation as a reactive stream.
  Stream<List<ChatMessage>> watchConversationMessages(String conversationId) {
    return (select(chatMessages)
          ..where((t) => t.conversationId.equals(conversationId))
          ..orderBy([(t) => OrderingTerm.asc(t.createdAt)]))
        .watch();
  }

  /// Gets all unique conversation IDs with their latest message.
  Future<List<ChatMessage>> getConversationList() async {
    final allMessages = await (select(chatMessages)
          ..orderBy([(t) => OrderingTerm.desc(t.createdAt)]))
        .get();

    // Group by conversation and take the latest from each.
    final Map<String, ChatMessage> latest = {};
    for (final msg in allMessages) {
      latest.putIfAbsent(msg.conversationId, () => msg);
    }

    return latest.values.toList();
  }

  /// Deletes all messages in a conversation.
  Future<int> deleteConversation(String conversationId) {
    return (delete(chatMessages)
          ..where((t) => t.conversationId.equals(conversationId)))
        .go();
  }

  // ──────────────────────────────────────────────────────────
  // Detected Sounds (Sound Awareness)
  // ──────────────────────────────────────────────────────────

  /// Inserts a new detected sound event.
  Future<int> insertDetectedSound(DetectedSoundsCompanion sound) {
    return into(detectedSounds).insert(sound);
  }

  /// Retrieves all detected sounds, newest first.
  Future<List<DetectedSound>> getAllDetectedSounds() {
    return (select(detectedSounds)
          ..orderBy([(t) => OrderingTerm.desc(t.detectedAt)]))
        .get();
  }

  /// Watches all detected sounds as a reactive stream.
  Stream<List<DetectedSound>> watchAllDetectedSounds() {
    return (select(detectedSounds)
          ..orderBy([(t) => OrderingTerm.desc(t.detectedAt)]))
        .watch();
  }

  /// Deletes all detected sounds older than [cutoff].
  Future<int> deleteOldDetectedSounds(DateTime cutoff) {
    return (delete(detectedSounds)
          ..where((t) => t.detectedAt.isSmallerThanValue(cutoff)))
        .go();
  }

  // ──────────────────────────────────────────────────────────
  // User Preferences
  // ──────────────────────────────────────────────────────────

  /// Upserts a preference (insert or update).
  Future<void> setPreference(String key, String value, {String? category}) {
    return into(userPreferences).insertOnConflictUpdate(
      UserPreferencesCompanion(
        key: Value(key),
        value: Value(value),
        category: Value(category ?? 'general'),
        updatedAt: Value(DateTime.now()),
      ),
    );
  }

  /// Gets a preference value by key.
  Future<String?> getPreference(String key) async {
    final result = await (select(userPreferences)
          ..where((t) => t.key.equals(key)))
        .getSingleOrNull();
    return result?.value;
  }

  /// Gets all preferences in a category.
  Future<List<UserPreference>> getPreferencesByCategory(String category) {
    return (select(userPreferences)
          ..where((t) => t.category.equals(category)))
        .get();
  }

  /// Exports all preferences as a map (for backup).
  Future<Map<String, String>> exportAllPreferences() async {
    final prefs = await select(userPreferences).get();
    return {for (final p in prefs) p.key: p.value};
  }

  /// Imports preferences from a map (for restore).
  Future<void> importPreferences(Map<String, String> prefs) async {
    await batch((batch) {
      for (final entry in prefs.entries) {
        batch.insert(
          userPreferences,
          UserPreferencesCompanion(
            key: Value(entry.key),
            value: Value(entry.value),
            updatedAt: Value(DateTime.now()),
          ),
          mode: InsertMode.insertOrReplace,
        );
      }
    });
  }
}

/// Opens the database connection using drift_flutter.
QueryExecutor _openConnection() {
  return driftDatabase(name: AppConstants.databaseName);
}
