import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:riverpod_annotation/riverpod_annotation.dart';
import '../../../core/constants/app_constants.dart';
import '../../../core/utils/logger.dart';
import '../../../core/utils/result.dart';
import '../../../features/settings/providers/settings_providers.dart';
import '../../ai/services/ai_service.dart';

part 'translation_service.g.dart';

/// Service handles translation calling free self-hosted or public LibreTranslate API.
class TranslationService {
  TranslationService({required this.baseUrl, required this.aiService});

  final String baseUrl;
  final AIService aiService;

  Future<Result<String>> translate({
    required String text,
    required String sourceLang,
    required String targetLang,
  }) async {
    if (text.trim().isEmpty) return const Result.success('');
    if (sourceLang == targetLang) return Result.success(text);

    // 1. Primary: Instant Google Translation API (super fast < 1s, highly accurate for Malayalam)
    var res = await _translateWithGoogle(text, sourceLang, targetLang);
    if (res.isSuccess) return res;

    // 2. Secondary: MyMemory Translation API
    res = await _translateWithMyMemory(text, sourceLang, targetLang);
    if (res.isSuccess) return res;

    // 3. Tertiary: Configured LibreTranslate instance (if custom server specified)
    res = await _doLibreTranslate(baseUrl, text, sourceLang, targetLang);
    if (res.isSuccess) return res;

    // 4. Final Fallback: Use NVIDIA AI Assistant
    log.i('Translation APIs unavailable. Using NVIDIA AI Assistant for translation...');
    return await aiService.translateText(
      text: text,
      sourceLang: sourceLang,
      targetLang: targetLang,
    );
  }

  /// Instant Google Translate Web API (< 1s, zero configuration required).
  Future<Result<String>> _translateWithGoogle(
    String text,
    String sourceLang,
    String targetLang,
  ) async {
    try {
      final trimmed = text.trim();
      if (trimmed.isEmpty) return const Result.success('');

      // Split into 500-char chunks if text is long to prevent URL length limits
      if (trimmed.length > 500) {
        final chunks = _splitTextIntoChunks(trimmed, 500);
        final translatedChunks = <String>[];
        for (final chunk in chunks) {
          final res = await _doSingleGoogleTranslate(chunk, sourceLang, targetLang);
          if (res.isSuccess) {
            translatedChunks.add(res.getOrNull() ?? '');
          } else {
            return res;
          }
        }
        return Result.success(translatedChunks.join(' '));
      }

      return await _doSingleGoogleTranslate(trimmed, sourceLang, targetLang);
    } catch (e) {
      log.w('Google translate attempt failed: $e');
      return Result.failure('Google translate error: $e');
    }
  }

  Future<Result<String>> _doSingleGoogleTranslate(
    String text,
    String sourceLang,
    String targetLang,
  ) async {
    try {
      final encoded = Uri.encodeComponent(text);
      final sl = sourceLang == 'auto' ? 'auto' : sourceLang;
      final uri = Uri.parse(
        'https://translate.googleapis.com/translate_a/single?client=gtx&sl=$sl&tl=$targetLang&dt=t&q=$encoded',
      );

      final response = await http.get(
        uri,
        headers: {
          'User-Agent': 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36',
        },
      ).timeout(const Duration(seconds: 5));

      if (response.statusCode == 200) {
        final dynamic data = jsonDecode(response.body);
        final buffer = StringBuffer();
        if (data is List && data.isNotEmpty && data[0] is List) {
          final parts = data[0] as List<dynamic>;
          for (final dynamic part in parts) {
            if (part is List && part.isNotEmpty && part[0] is String) {
              buffer.write(part[0] as String);
            }
          }
        }
        final result = buffer.toString().trim();
        if (result.isNotEmpty) {
          return Result.success(result);
        }
      }
      return const Result.failure('Google translate returned empty response');
    } catch (e) {
      return Result.failure('Google translate single chunk error: $e');
    }
  }

  List<String> _splitTextIntoChunks(String text, int maxChunkSize) {
    final words = text.split(' ');
    final chunks = <String>[];
    final currentChunk = StringBuffer();

    for (final word in words) {
      if (currentChunk.length + word.length + 1 > maxChunkSize) {
        if (currentChunk.isNotEmpty) {
          chunks.add(currentChunk.toString().trim());
          currentChunk.clear();
        }
      }
      if (currentChunk.isNotEmpty) currentChunk.write(' ');
      currentChunk.write(word);
    }

    if (currentChunk.isNotEmpty) {
      chunks.add(currentChunk.toString().trim());
    }

    return chunks.isNotEmpty ? chunks : [text];
  }

  /// MyMemory Translation API fallback.
  Future<Result<String>> _translateWithMyMemory(
    String text,
    String sourceLang,
    String targetLang,
  ) async {
    try {
      log.i('Translating via MyMemory from $sourceLang to $targetLang...');
      final sl = sourceLang == 'auto' ? 'en' : sourceLang;
      final encoded = Uri.encodeComponent(text);
      final uri = Uri.parse(
        'https://api.mymemory.translated.net/get?q=$encoded&langpair=$sl|$targetLang',
      );

      final response = await http.get(uri).timeout(const Duration(seconds: 5));
      if (response.statusCode == 200) {
        final data = jsonDecode(response.body) as Map<String, dynamic>;
        final responseData = data['responseData'] as Map<String, dynamic>?;
        final translated = responseData?['translatedText'] as String?;
        if (translated != null && translated.trim().isNotEmpty && !translated.startsWith('MYMEMORY WARNING')) {
          log.i('MyMemory success: $translated');
          return Result.success(translated.trim());
        }
      }
      return const Result.failure('MyMemory returned invalid response');
    } catch (e) {
      log.w('MyMemory attempt failed: $e');
      return Result.failure('MyMemory error: $e');
    }
  }

  /// LibreTranslate API fallback.
  Future<Result<String>> _doLibreTranslate(
    String endpoint,
    String text,
    String sourceLang,
    String targetLang,
  ) async {
    try {
      final url = Uri.parse('${endpoint.replaceAll(RegExp(r'/$'), '')}/translate');
      final response = await http.post(
        url,
        headers: {
          'Content-Type': 'application/json',
          'User-Agent': 'BeyondWords/1.0.0 (Flutter; Android)',
        },
        body: jsonEncode({
          'q': text,
          'source': sourceLang,
          'target': targetLang,
          'format': 'text',
          'api_key': '',
        }),
      ).timeout(const Duration(seconds: 3));

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body) as Map<String, dynamic>;
        final translatedText = data['translatedText'] as String?;
        if (translatedText != null && translatedText.isNotEmpty) {
          return Result.success(translatedText);
        }
      }
      return Result.failure('LibreTranslate failed (HTTP ${response.statusCode})');
    } catch (e) {
      return Result.failure('LibreTranslate error: $e');
    }
  }
}

@Riverpod(keepAlive: true)
TranslationService translationService(TranslationServiceRef ref) {
  final prefs = ref.watch(sharedPreferencesProvider).value;
  final ai = ref.watch(aiServiceProvider);
  // translate.terraprint.co is the primary mirror choice
  final url = prefs?.getString(AppConstants.prefLibreTranslateUrl) ?? 'https://translate.terraprint.co';
  return TranslationService(baseUrl: url, aiService: ai);
}
