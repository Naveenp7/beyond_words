import 'package:drift/drift.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../../core/config/env.dart';
import '../../../core/constants/app_constants.dart';
import '../../../core/database/app_database.dart';
import '../../../core/utils/result.dart';
import '../../../core/utils/logger.dart';
import '../../../features/settings/providers/settings_providers.dart';
import '../../reading/providers/reading_providers.dart';
import 'ai_provider.dart';
import 'nvidia_provider.dart';

part 'ai_service.g.dart';

/// Facade service linking AI provider implementations, SharedPreferences API key management,
/// and local SQLite databases histories.
class AIService {
  AIService({
    required this.provider,
    required this.database,
  });

  final AIProvider provider;
  final AppDatabase database;

  /// Default system guidance instruction.
  static const String systemInstruction =
      'You are Beyond Words AI, a fast accessibility assistant for Deaf, Hard of Hearing, Dyslexia, ADHD, and Autism users. '
      'IMPORTANT: Provide very short, concise, and direct answers (maximum 2 to 4 bullet points or 2-3 short sentences). Never give lengthy walls of text. Be clear and quick.';

  /// Sends a chat message, saves history, calls the AI provider, and logs the response.
  Future<Result<String>> sendChatMessage({
    required String conversationId,
    required String messageContent,
    String? contextualPrompt,
  }) async {
    try {
      // 1. Save user message to database
      await database.insertChatMessage(
        ChatMessagesCompanion.insert(
          conversationId: conversationId,
          role: 'user',
          content: messageContent,
          context: Value(contextualPrompt),
        ),
      );

      // 2. Fetch past conversation messages to provide context
      final pastMessages = await database.getConversationMessages(conversationId);
      final formattedMessages = pastMessages
          .map((m) => {'role': m.role, 'content': m.content})
          .toList();

      // 3. Request completion from LLM provider
      final responseResult = await provider.getChatCompletion(
        messages: formattedMessages,
        systemInstruction: systemInstruction,
      );

      return await responseResult.when(
        success: (assistantReply) async {
          // 4. Save assistant reply to database
          await database.insertChatMessage(
            ChatMessagesCompanion.insert(
              conversationId: conversationId,
              role: 'assistant',
              content: assistantReply,
              model: Value(provider.providerName),
            ),
          );
          return Result.success(assistantReply);
        },
        failure: (msg, exc) async {
          return Result.failure(msg, exception: exc);
        },
      );
    } catch (e, stack) {
      log.e('Failed to process chat workflow', error: e, stackTrace: stack);
      return Result.failure('Workflow failed: $e', exception: e, stackTrace: stack);
    }
  }

  /// Context Shortcut: Explain a complex segment of text simply.
  Future<Result<String>> explainText(String text, String conversationId) {
    return sendChatMessage(
      conversationId: conversationId,
      messageContent: 'Please explain the following text in simple terms, using bullet points for readability:\n\n"$text"',
      contextualPrompt: 'Explain text snippet',
    );
  }

  /// Context Shortcut: Simplify text structure for ADHD/Dyslexia readability.
  Future<Result<String>> simplifyText(String text, String conversationId) {
    return sendChatMessage(
      conversationId: conversationId,
      messageContent: 'Please simplify and rewrite the following text to make it extremely easy to read for an ADHD/Dyslexic user. Use shorter sentences, clear paragraphs, and bold key concepts:\n\n"$text"',
      contextualPrompt: 'Simplify text snippet',
    );
  }

  /// Context Shortcut: Summarize long speech transcripts or lecture notes.
  Future<Result<String>> summarizeText(String text, String conversationId) {
    return sendChatMessage(
      conversationId: conversationId,
      messageContent: 'Please summarize the following speech caption transcript or notes. Provide a 2-sentence summary followed by a list of key takeaways:\n\n"$text"',
      contextualPrompt: 'Summarize transcript',
    );
  }

  /// Clears the chat history for a specific conversation.
  Future<void> clearConversation(String conversationId) async {
    try {
      await database.deleteConversation(conversationId);
      log.i('Cleared conversation: $conversationId');
    } catch (e, stack) {
      log.e('Failed to clear conversation history', error: e, stackTrace: stack);
    }
  }

  /// Pure utility translation using LLM (no DB history).
  Future<Result<String>> translateText({
    required String text,
    required String sourceLang,
    required String targetLang,
  }) async {
    try {
      final sourceName = AppConstants.supportedLanguages[sourceLang] ?? sourceLang;
      final targetName = AppConstants.supportedLanguages[targetLang] ?? targetLang;

      final messages = [
        {
          'role': 'user',
          'content': 'Translate the following text from $sourceName to $targetName. '
              'Respond ONLY with the translated $targetName text. Do not add quotes, markdown, pronunciation, or explanations:\n\n$text'
        }
      ];

      return await provider.getChatCompletion(
        messages: messages,
        systemInstruction: 'You are a precise, professional translator. Return ONLY the translated text with zero commentary or extra formatting.',
      );
    } catch (e) {
      return Result.failure('AI Translation failed: $e');
    }
  }
}

@Riverpod(keepAlive: true)
AIService aiService(AiServiceRef ref) {
  // Inject Drift Database
  final db = ref.watch(appDatabaseProvider);
  
  // Load NVIDIA API Key from Shared preferences
  final prefs = ref.watch(sharedPreferencesProvider).value;
  String key = prefs?.getString(AppConstants.prefNvidiaApiKey) ?? '';
  
  if (key.trim().isEmpty) {
    key = Env.nvidiaApiKey;
  }

  final provider = NvidiaProvider(apiKey: key);
  return AIService(provider: provider, database: db);
}
