import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../../core/database/app_database.dart';
import '../../reading/providers/reading_providers.dart';

part 'ai_providers.g.dart';

/// Active conversation ID provider.
@riverpod
class ActiveConversationId extends _$ActiveConversationId {
  @override
  String build() {
    return 'default_chat_thread';
  }

  void setConversationId(String id) {
    state = id;
  }
}

/// Watches list of chat messages for current thread.
@riverpod
Stream<List<ChatMessage>> activeChatMessages(Ref ref) {
  final db = ref.watch(appDatabaseProvider);
  final activeId = ref.watch(activeConversationIdProvider);
  return db.watchConversationMessages(activeId);
}
