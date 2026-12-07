import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:http/http.dart' as http;

import '../../../core/utils/logger.dart';
import '../../../core/utils/result.dart';
import 'ai_provider.dart';

/// Google AI Studio (Gemini) provider using the REST API.
class GeminiProvider extends AIProvider {
  GeminiProvider({required this.apiKey, required this.model, http.Client? client})
      : _client = client ?? http.Client();

  final String apiKey;
  final String model;
  final http.Client _client;

  static const String _base = 'https://generativelanguage.googleapis.com/v1beta';

  /// Suggested model ids shown in Settings.
  static const List<String> suggestedModels = [
    'gemini-flash-lite-latest',
    'gemini-flash-latest',
    'gemini-2.5-flash-lite',
    'gemini-2.5-flash',
  ];

  @override
  String get providerName => 'Google Gemini';

  @override
  bool get isConfigured => apiKey.trim().isNotEmpty;

  Map<String, String> get _headers => {
        'x-goog-api-key': apiKey,
        'Content-Type': 'application/json',
      };

  Map<String, Object> _body(
    List<Map<String, Object>> contents,
    String? system,
    double temperature,
    int maxTokens,
  ) =>
      {
        if (system != null)
          'systemInstruction': {
            'parts': [
              {'text': system},
            ],
          },
        'contents': contents,
        'generationConfig': {
          'temperature': temperature,
          'maxOutputTokens': maxTokens,
        },
      };

  @override
  Stream<String> streamChat({
    required List<AiMessage> messages,
    String? system,
    double temperature = 0.6,
    int maxTokens = 1024,
  }) async* {
    if (!isConfigured) {
      throw AiException('Gemini API key is missing. Add it in Settings → AI.',
          retryable: false);
    }
    final contents = [
      for (final m in messages)
        {
          'role': m.role == 'assistant' ? 'model' : 'user',
          'parts': [
            {'text': m.content},
          ],
        },
    ];
    final req = http.Request(
      'POST',
      Uri.parse('$_base/models/$model:streamGenerateContent?alt=sse'),
    )
      ..headers.addAll(_headers)
      ..body = jsonEncode(_body(contents, system, temperature, maxTokens));

    final resp = await _client.send(req).timeout(const Duration(seconds: 20));
    if (resp.statusCode != 200) {
      final body = await resp.stream.bytesToString();
      log.w('Gemini failed: ${resp.statusCode} $body');
      final retryable = resp.statusCode != 400 &&
          resp.statusCode != 401 &&
          resp.statusCode != 403 &&
          resp.statusCode != 404;
      throw AiException(
        switch (resp.statusCode) {
          400 || 401 || 403 => 'Gemini rejected the API key or request. Check Settings → AI.',
          404 => 'Gemini model "$model" was not found. Pick another model in Settings → AI.',
          429 => 'Gemini rate limit reached. Try again in a moment.',
          _ => 'Gemini is unavailable (HTTP ${resp.statusCode}).',
        },
        retryable: retryable,
      );
    }
    var emitted = false;
    await for (final line in resp.stream
        .transform(utf8.decoder)
        .transform(const LineSplitter())
        .timeout(const Duration(seconds: 30))) {
      if (!line.startsWith('data:')) continue;
      try {
        final json = jsonDecode(line.substring(5).trim()) as Map<String, dynamic>;
        final text = _extractText(json);
        if (text.isNotEmpty) {
          emitted = true;
          yield text;
        }
      } catch (_) {}
    }
    if (!emitted) throw AiException('Gemini returned an empty reply.');
  }

  String _extractText(Map<String, dynamic> json) {
    final candidates = json['candidates'] as List<dynamic>?;
    if (candidates == null || candidates.isEmpty) return '';
    final content = (candidates.first as Map<String, dynamic>)['content']
        as Map<String, dynamic>?;
    final parts = content?['parts'] as List<dynamic>? ?? const [];
    return parts
        .map((p) => (p as Map<String, dynamic>)['text'])
        .whereType<String>()
        .join();
  }

  @override
  Future<Result<String>> vision({
    required Uint8List imageBytes,
    required String mimeType,
    required String prompt,
  }) async {
    if (!isConfigured) return const Result.failure('Gemini API key is missing.');
    try {
      final resp = await _client
          .post(
            Uri.parse('$_base/models/$model:generateContent'),
            headers: _headers,
            body: jsonEncode(
              _body(
                [
                  {
                    'role': 'user',
                    'parts': [
                      {
                        'inline_data': {
                          'mime_type': mimeType,
                          'data': base64Encode(imageBytes),
                        },
                      },
                      {'text': prompt},
                    ],
                  },
                ],
                null,
                0.1,
                4096,
              ),
            ),
          )
          .timeout(const Duration(seconds: 60));
      if (resp.statusCode == 200) {
        final text = _extractText(
          jsonDecode(utf8.decode(resp.bodyBytes)) as Map<String, dynamic>,
        ).trim();
        if (text.isNotEmpty) return Result.success(text);
      }
      return Result.failure('Gemini text scan failed (HTTP ${resp.statusCode}).');
    } catch (e) {
      return Result.failure('Gemini text scan failed: $e');
    }
  }
}
