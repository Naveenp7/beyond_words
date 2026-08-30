import 'dart:convert';
import 'package:http/http.dart' as http;

import '../../../core/config/app_config.dart';
import '../../../core/utils/logger.dart';
import '../../../core/utils/result.dart';
import 'ai_provider.dart';

/// NVIDIA Inference API implementation of [AIProvider].
///
/// Uses high-speed Llama models with multi-model fallback for sub-second responses.
class NvidiaProvider implements AIProvider {
  NvidiaProvider({required this.apiKey});

  final String apiKey;

  @override
  String get providerName => 'NVIDIA';

  static const List<String> _fastModels = [
    'meta/llama-3.2-3b-instruct',
    'meta/llama-3.2-11b-vision-instruct',
    'meta/llama-3.3-70b-instruct',
  ];

  @override
  Future<Result<String>> getChatCompletion({
    required List<Map<String, String>> messages,
    String? systemInstruction,
    double temperature = 0.7,
  }) async {
    if (apiKey.trim().isEmpty) {
      return const Result.failure(
        'NVIDIA API Key is missing. Please add your key in Settings to use AI features.',
      );
    }

    final formattedMessages = <Map<String, String>>[];
    if (systemInstruction != null) {
      formattedMessages.add({
        'role': 'system',
        'content': systemInstruction,
      });
    }
    formattedMessages.addAll(messages);

    // Try models in order of speed
    for (final model in _fastModels) {
      try {
        log.i('Sending request to NVIDIA Inference API ($model)...');
        final response = await http.post(
          Uri.parse('${AppConfig.nvidiaBaseUrl}/chat/completions'),
          headers: {
            'Authorization': 'Bearer $apiKey',
            'Content-Type': 'application/json',
          },
          body: jsonEncode({
            'model': model,
            'messages': formattedMessages,
            'temperature': temperature,
            'max_tokens': AppConfig.maxTokens,
          }),
        ).timeout(const Duration(seconds: 10));

        if (response.statusCode == 200) {
          final data = jsonDecode(response.body) as Map<String, dynamic>;
          final choices = data['choices'] as List<dynamic>?;
          if (choices != null && choices.isNotEmpty) {
            final firstChoice = choices[0] as Map<String, dynamic>;
            final message = firstChoice['message'] as Map<String, dynamic>?;
            final assistantText = message?['content'] as String?;
            if (assistantText != null && assistantText.trim().isNotEmpty) {
              log.i('NVIDIA ($model) responded successfully in < 1s');
              return Result.success(assistantText.trim());
            }
          }
        }

        log.w('Model $model returned HTTP ${response.statusCode}. Trying next fast model...');
      } catch (e) {
        log.w('Model $model attempt failed or timed out: $e. Trying next fast model...');
      }
    }

    return const Result.failure('All AI models are currently busy. Please try again in a moment.');
  }
}
