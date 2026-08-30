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

  /// Fallback mirrors in case the primary one is down.
  final List<String> _mirrors = [
    'https://translate.terraprint.co',
    'https://trans.zillyhuhn.com',
    'https://libretranslate.de',
    'https://lt.vern.cc',
  ];

  /// Translates dynamic text from [sourceLang] to [targetLang] offline/online hybrid.
  Future<Result<String>> translate({
    required String text,
    required String sourceLang,
    required String targetLang,
  }) async {
    if (text.trim().isEmpty) return const Result.success('');
    if (sourceLang == targetLang) return Result.success(text);

    // 1. Try primary URL first
    var res = await _doTranslate(baseUrl, text, sourceLang, targetLang);
    if (res.isSuccess) return res;

    // 2. Try fallbacks if primary fails
    for (final mirror in _mirrors) {
      if (mirror == baseUrl) continue;
      res = await _doTranslate(mirror, text, sourceLang, targetLang);
      if (res.isSuccess) return res;
    }

    // 3. Final Fallback: Use NVIDIA AI Assistant if all free mirrors fail
    log.i('All LibreTranslate mirrors failed. Falling back to AI Assistant for translation...');
    return await aiService.translateText(
      text: text,
      sourceLang: sourceLang,
      targetLang: targetLang,
    );
  }

  Future<Result<String>> _doTranslate(
    String endpoint,
    String text,
    String sourceLang,
    String targetLang,
  ) async {
    try {
      log.i('Requesting translation from $sourceLang to $targetLang using endpoint: $endpoint');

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
      ).timeout(const Duration(seconds: 12));

      if (response.statusCode != 200) {
        log.e('Translation API ($endpoint) failed with status ${response.statusCode}');
        return Result.failure('Translation failed (HTTP ${response.statusCode})');
      }

      final data = jsonDecode(response.body) as Map<String, dynamic>;
      final translatedText = data['translatedText'] as String?;

      if (translatedText == null) {
        return const Result.failure('Invalid API response structure');
      }

      return Result.success(translatedText);
    } catch (e) {
      log.w('Mirror $endpoint failed: $e');
      return Result.failure('Connection failed: $e');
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
