import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:http/http.dart' as http;

import '../../../core/utils/logger.dart';
import '../../../core/utils/result.dart';
import 'ai_provider.dart';

/// NVIDIA NIM (build.nvidia.com) — OpenAI-compatible API.
class NvidiaProvider extends AIProvider {
  NvidiaProvider({required this.apiKey, http.Client? client}) : _client = client ?? http.Client();

  final String apiKey;
  final http.Client _client;

  static const String baseUrl = 'https://integrate.api.nvidia.com/v1';

  /// Fast model first, stronger model as fallback.
  static const List<String> chatModels = [
    'nvidia/nemotron-3.5-bolt-e4b',
    'nvidia/nemotron-3.5-lightning-30b-a3b',
  ];

  static const List<String> visionModels = [
    'nvidia/nemotron-3-nano-omni-30b-a3b-reasoning',
    'nvidia/nemotron-3.5-super-vl-120b-a12b',
  ];

  @override
  String get providerName => 'NVIDIA NIM';

  @override
  bool get isConfigured => apiKey.trim().isNotEmpty;

  Map<String, String> get _headers => {
    'Authorization': 'Bearer $apiKey',
    'Content-Type': 'application/json',
    'Accept': 'text/event-stream',
  };

  @override
  Stream<String> streamChat({
    required List<AiMessage> messages,
    String? system,
    double temperature = 0.6,
    int maxTokens = 1024,
  }) async* {
    if (!isConfigured) {
      throw AiException('NVIDIA API key is missing. Add it in Settings → AI.', retryable: false);
    }
    final payloadMessages = [
      if (system != null) {'role': 'system', 'content': system},
      for (final m in messages) {'role': m.role, 'content': m.content},
    ];

    Object? lastError;
    for (final model in chatModels) {
      var emitted = false;
      try {
        final req =
            http.Request('POST', Uri.parse('$baseUrl/chat/completions'))
              ..headers.addAll(_headers)
              ..body = jsonEncode({
                'model': model,
                'messages': payloadMessages,
                'temperature': temperature,
                'max_tokens': maxTokens,
                'stream': true,
                'chat_template_kwargs': {'enable_thinking': false},
              });
        final resp = await _client.send(req).timeout(const Duration(seconds: 20));
        if (resp.statusCode != 200) {
          final body = await resp.stream.bytesToString();
          lastError = 'HTTP ${resp.statusCode}';
          log.w('NVIDIA $model failed: ${resp.statusCode} $body');
          if (resp.statusCode == 401 || resp.statusCode == 403) {
            throw AiException(
              'NVIDIA rejected the API key. Check Settings → AI.',
              retryable: false,
            );
          }
          continue;
        }
        await for (final line in resp.stream
            .transform(utf8.decoder)
            .transform(const LineSplitter())
            .timeout(const Duration(seconds: 30))) {
          if (!line.startsWith('data:')) continue;
          final data = line.substring(5).trim();
          if (data == '[DONE]') break;
          try {
            final json = jsonDecode(data) as Map<String, dynamic>;
            final choices = json['choices'] as List<dynamic>?;
            if (choices == null || choices.isEmpty) continue;
            final delta = (choices.first as Map<String, dynamic>)['delta'] as Map<String, dynamic>?;
            final content = delta?['content'];
            if (content is String && content.isNotEmpty) {
              emitted = true;
              yield content;
            }
          } catch (_) {
            // Ignore keep-alive / malformed chunks.
          }
        }
        if (emitted) return;
        lastError = 'empty response';
      } on AiException {
        rethrow;
      } catch (e) {
        lastError = e;
        log.w('NVIDIA $model stream error: $e');
        if (emitted) {
          throw AiException('Connection dropped while the AI was replying.');
        }
      }
    }
    throw AiException('NVIDIA AI is unavailable right now ($lastError).');
  }

  @override
  Future<Result<String>> vision({
    required Uint8List imageBytes,
    required String mimeType,
    required String prompt,
  }) async {
    if (!isConfigured) return const Result.failure('NVIDIA API key is missing.');
    final dataUrl = 'data:$mimeType;base64,${base64Encode(imageBytes)}';
    Object? lastError;
    for (final model in visionModels) {
      try {
        final resp = await _client
            .post(
              Uri.parse('$baseUrl/chat/completions'),
              headers: {..._headers, 'Accept': 'application/json'},
              body: jsonEncode({
                'model': model,
                'messages': [
                  {
                    'role': 'user',
                    'content': [
                      {'type': 'text', 'text': prompt},
                      {
                        'type': 'image_url',
                        'image_url': {'url': dataUrl},
                      },
                    ],
                  },
                ],
                'max_tokens': 2048,
                'temperature': 0.1,
                'chat_template_kwargs': {'enable_thinking': false},
              }),
            )
            .timeout(const Duration(seconds: 60));
        if (resp.statusCode == 200) {
          final json = jsonDecode(utf8.decode(resp.bodyBytes)) as Map<String, dynamic>;
          final msg =
              ((json['choices'] as List<dynamic>).first as Map<String, dynamic>)['message']
                  as Map<String, dynamic>;
          final text = (msg['content'] as String?)?.trim() ?? '';
          if (text.isNotEmpty) return Result.success(text);
        }
        lastError = 'HTTP ${resp.statusCode}';
        log.w('NVIDIA vision $model failed: ${resp.statusCode}');
      } catch (e) {
        lastError = e;
      }
    }
    return Result.failure('AI text scan failed ($lastError).');
  }
}
