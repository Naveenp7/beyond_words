import 'dart:async';

import 'package:drift/drift.dart' show Value;
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/database/app_database.dart';
import '../../../core/database/database_provider.dart';
import '../../../core/utils/logger.dart';
import '../services/ai_provider.dart';
import '../services/ai_service.dart';

class ChatState {
  const ChatState({
    required this.conversationId,
    this.streamingText,
    this.isStreaming = false,
    this.error,
  });

  final String conversationId;

  /// Partial assistant reply while streaming (null when idle).
  final String? streamingText;
  final bool isStreaming;
  final String? error;

  ChatState copyWith({
    String? conversationId,
    String? streamingText,
    bool clearStreaming = false,
    bool? isStreaming,
    String? error,
    bool clearError = false,
  }) => ChatState(
    conversationId: conversationId ?? this.conversationId,
    streamingText: clearStreaming ? null : (streamingText ?? this.streamingText),
    isStreaming: isStreaming ?? this.isStreaming,
    error: clearError ? null : (error ?? this.error),
  );
}

final chatControllerProvider = NotifierProvider<ChatController, ChatState>(ChatController.new);

/// Messages of the active conversation.
final activeChatMessagesProvider = StreamProvider<List<ChatMessage>>((ref) {
  final db = ref.watch(appDatabaseProvider);
  final id = ref.watch(chatControllerProvider.select((s) => s.conversationId));
  return db.watchConversationMessages(id);
});

/// One entry per saved conversation (its first user message).
final conversationHeadsProvider = StreamProvider<List<ChatMessage>>((ref) {
  return ref.watch(appDatabaseProvider).watchConversationHeads();
});

class ChatController extends Notifier<ChatState> {
  StreamSubscription<String>? _sub;

  @override
  ChatState build() {
    ref.onDispose(() => _sub?.cancel());
    return ChatState(conversationId: _newId());
  }

  String _newId() => 'chat_${DateTime.now().millisecondsSinceEpoch}';

  AppDatabase get _db => ref.read(appDatabaseProvider);

  void newConversation() {
    unawaited(stop());
    state = ChatState(conversationId: _newId());
  }

  void openConversation(String id) {
    unawaited(stop());
    state = ChatState(conversationId: id);
  }

  Future<void> deleteConversation(String id) async {
    await _db.deleteConversation(id);
    if (id == state.conversationId) newConversation();
  }

  Future<void> send(String text) async {
    final content = text.trim();
    if (content.isEmpty || state.isStreaming) return;
    await _db.insertChatMessage(
      ChatMessagesCompanion.insert(
        conversationId: state.conversationId,
        role: 'user',
        content: content,
      ),
    );
    await _respond();
  }

  /// Regenerates the last assistant reply.
  Future<void> regenerate() async {
    if (state.isStreaming) return;
    final msgs = await _db.getConversationMessages(state.conversationId);
    if (msgs.isEmpty) return;
    if (msgs.last.role == 'assistant') await _db.deleteChatMessage(msgs.last.id);
    await _respond();
  }

  Future<void> _respond() async {
    final ai = ref.read(aiServiceProvider);
    final convo = state.conversationId;
    final all = await _db.getConversationMessages(convo);
    // Keep the request small: the last 20 turns are plenty of context.
    final history =
        all
            .skip(all.length > 20 ? all.length - 20 : 0)
            .map((m) => AiMessage(m.role == 'assistant' ? 'assistant' : 'user', m.content))
            .toList();

    state = state.copyWith(isStreaming: true, streamingText: '', clearError: true);
    final buffer = StringBuffer();
    final completer = Completer<void>();

    _sub = ai
        .streamChat(history)
        .listen(
          (chunk) {
            buffer.write(chunk);
            if (state.conversationId == convo) {
              state = state.copyWith(streamingText: buffer.toString());
            }
          },
          onError: (Object e) {
            log.w('Chat stream error: $e');
            final msg = e is AiException ? e.message : 'Something went wrong: $e';
            _finish(convo, buffer.toString(), error: msg);
            if (!completer.isCompleted) completer.complete();
          },
          onDone: () {
            _finish(convo, buffer.toString());
            if (!completer.isCompleted) completer.complete();
          },
          cancelOnError: true,
        );
    await completer.future;
  }

  Future<void> _finish(String convo, String text, {String? error}) async {
    _sub = null;
    final reply = text.trim();
    if (reply.isNotEmpty) {
      await _db.insertChatMessage(
        ChatMessagesCompanion.insert(
          conversationId: convo,
          role: 'assistant',
          content: reply,
          model: Value(ref.read(aiServiceProvider).activeProviderName),
        ),
      );
    }
    if (state.conversationId == convo) {
      state = state.copyWith(
        isStreaming: false,
        clearStreaming: true,
        error: error,
        clearError: error == null,
      );
    }
  }

  /// Stops the current reply, keeping what was generated so far.
  Future<void> stop() async {
    final sub = _sub;
    if (sub == null) return;
    _sub = null;
    await sub.cancel();
    await _finish(state.conversationId, state.streamingText ?? '');
  }

  void dismissError() => state = state.copyWith(clearError: true);
}
