import 'package:drift/drift.dart';

/// Stores AI chat messages for the AI Assistant.
///
/// Preserves full conversation history with role-based messages
/// for context-aware AI interactions.
class ChatMessages extends Table {
  /// Auto-incrementing primary key.
  IntColumn get id => integer().autoIncrement()();

  /// Conversation ID to group messages into threads.
  TextColumn get conversationId => text()();

  /// Message role: 'user', 'assistant', 'system'.
  TextColumn get role => text()();

  /// The message content.
  TextColumn get content => text()();

  /// Optional context (e.g., OCR text being explained).
  TextColumn get context => text().nullable()();

  /// The AI model used (e.g., 'meta/llama-3.1-8b-instruct').
  TextColumn get model => text().nullable()();

  /// Token count for this message (for usage tracking).
  IntColumn get tokenCount => integer().withDefault(const Constant(0))();

  /// When this message was created.
  DateTimeColumn get createdAt =>
      dateTime().withDefault(currentDateAndTime)();
}
