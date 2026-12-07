import 'dart:typed_data';

import '../../../core/utils/result.dart';

/// One chat turn sent to a provider.
class AiMessage {
  const AiMessage(this.role, this.content);

  /// `user` or `assistant`.
  final String role;
  final String content;
}

/// Thrown inside streams when a provider fails.
class AiException implements Exception {
  AiException(this.message, {this.retryable = true});
  final String message;
  final bool retryable;
  @override
  String toString() => message;
}

/// Abstraction over LLM backends (NVIDIA NIM, Google Gemini).
abstract class AIProvider {
  String get providerName;

  /// Whether the provider has credentials and can be called.
  bool get isConfigured;

  /// Streams the assistant reply token-by-token.
  Stream<String> streamChat({
    required List<AiMessage> messages,
    String? system,
    double temperature = 0.6,
    int maxTokens = 1024,
  });

  /// Non-streaming completion built on [streamChat].
  Future<Result<String>> complete({
    required List<AiMessage> messages,
    String? system,
    double temperature = 0.3,
    int maxTokens = 1024,
    Duration timeout = const Duration(seconds: 40),
  }) async {
    try {
      final buffer = StringBuffer();
      await for (final chunk in streamChat(
        messages: messages,
        system: system,
        temperature: temperature,
        maxTokens: maxTokens,
      ).timeout(timeout)) {
        buffer.write(chunk);
      }
      final text = buffer.toString().trim();
      if (text.isEmpty) return const Result.failure('The AI returned an empty reply.');
      return Result.success(text);
    } on AiException catch (e) {
      return Result.failure(e.message, exception: e);
    } catch (e) {
      return Result.failure('AI request failed: $e', exception: e);
    }
  }

  /// Answers [prompt] about an image (used for OCR of Indian scripts).
  Future<Result<String>> vision({
    required Uint8List imageBytes,
    required String mimeType,
    required String prompt,
  });
}
