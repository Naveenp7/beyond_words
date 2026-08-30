import 'dart:convert';
import 'package:http/http.dart' as http;

import '../../../core/config/app_config.dart';
import '../../../core/utils/logger.dart';
import '../../../core/utils/result.dart';
import 'ai_provider.dart';

/// NVIDIA Inference API implementation of [AIProvider].
///
/// Model used: meta/llama-3.1-8b-instruct.
/// Uses OpenAI-compatible HTTP REST request format.
class NvidiaProvider implements AIProvider {
  NvidiaProvider({required this.apiKey});

  final String apiKey;

  @override
  String get providerName => 'NVIDIA';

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

    try {
      final formattedMessages = <Map<String, String>>[];
      
      if (systemInstruction != null) {
        formattedMessages.add({
          'role': 'system',
          'content': systemInstruction,
        });
      }
      formattedMessages.addAll(messages);

      log.i('Sending request to NVIDIA Inference API (${AppConfig.defaultModel})...');
      var response = await http.post(
        Uri.parse('${AppConfig.nvidiaBaseUrl}/chat/completions'),
        headers: {
          'Authorization': 'Bearer $apiKey',
          'Content-Type': 'application/json',
        },
        body: jsonEncode({
          'model': AppConfig.defaultModel,
          'messages': formattedMessages,
          'temperature': temperature,
          'max_tokens': AppConfig.maxTokens,
        }),
      ).timeout(const Duration(seconds: 30));

      // Fallback model retry if primary model has reached end of life (410) or not found (404)
      if (response.statusCode == 410 || response.statusCode == 404 || response.statusCode == 503) {
        log.w('Primary NVIDIA model returned ${response.statusCode}. Retrying with ${AppConfig.fallbackModel}...');
        response = await http.post(
          Uri.parse('${AppConfig.nvidiaBaseUrl}/chat/completions'),
          headers: {
            'Authorization': 'Bearer $apiKey',
            'Content-Type': 'application/json',
          },
          body: jsonEncode({
            'model': AppConfig.fallbackModel,
            'messages': formattedMessages,
            'temperature': temperature,
            'max_tokens': AppConfig.maxTokens,
          }),
        ).timeout(const Duration(seconds: 30));
      }

      if (response.statusCode != 200) {
        log.e('NVIDIA API failed with status ${response.statusCode}: ${response.body}');
        return Result.failure(
          'Inference failure (HTTP ${response.statusCode})',
        );
      }

      final data = jsonDecode(response.body) as Map<String, dynamic>;
      final choices = data['choices'] as List<dynamic>?;
      if (choices == null || choices.isEmpty) {
        return const Result.failure('Invalid choices payload returned');
      }

      final firstChoice = choices[0] as Map<String, dynamic>;
      final message = firstChoice['message'] as Map<String, dynamic>?;
      final assistantText = message?['content'] as String?;
      if (assistantText == null) {
        return const Result.failure('Message content is missing from completion response');
      }

      return Result.success(assistantText.trim());
    } catch (e, stack) {
      log.e('NVIDIA Provider connection failure', error: e, stackTrace: stack);
      return Result.failure('Connection failed: $e', exception: e, stackTrace: stack);
    }
  }
}
