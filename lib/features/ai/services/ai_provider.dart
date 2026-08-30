import '../../../core/utils/result.dart';

/// Abstract representation of an AI Chat completion provider.
///
/// Ensures Beyond Words is not tightly coupled to any specific
/// LLM provider (like NVIDIA) and can swap providers in the future.
abstract class AIProvider {
  /// Generates a chat completion given a list of messages.
  ///
  /// Each message map should have 'role' (user/assistant/system) and 'content' keys.
  Future<Result<String>> getChatCompletion({
    required List<Map<String, String>> messages,
    String? systemInstruction,
    double temperature = 0.7,
  });

  /// Name of the provider (e.g., 'NVIDIA', 'Ollama', 'Gemini').
  String get providerName;
}
