import 'dart:async';
import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:http/http.dart' as http;

import '../../../core/config/env.dart';
import '../../../core/constants/languages.dart';
import '../../../core/utils/logger.dart';
import '../../../core/utils/result.dart';
import '../../settings/providers/settings_providers.dart';
import 'ai_provider.dart';
import 'gemini_provider.dart';
import 'nvidia_provider.dart';

/// Facade over the configured AI providers with automatic failover.
class AIService {
  AIService({
    required this.primary,
    this.secondary,
    required this.replyLength,
    this.chatTemperature = 0.6,
  });

  final AIProvider primary;
  final AIProvider? secondary;
  final AiReplyLength replyLength;
  final double chatTemperature;

  bool get isConfigured =>
      primary.isConfigured || (secondary?.isConfigured ?? false);

  String get activeProviderName =>
      primary.isConfigured ? primary.providerName : (secondary?.providerName ?? '—');

  List<AIProvider> get _chain => [
        if (primary.isConfigured) primary,
        if (secondary != null && secondary!.isConfigured) secondary!,
      ];

  String get chatSystemPrompt {
    final length = switch (replyLength) {
      AiReplyLength.short =>
        'Keep answers very short: 1-3 short sentences or up to 4 bullets.',
      AiReplyLength.balanced =>
        'Keep answers clear and reasonably brief. Prefer short paragraphs and bullet lists.',
      AiReplyLength.detailed =>
        'Give thorough, well-structured answers with headings and bullet lists when useful.',
    };
    return 'You are Beyond Words AI, a warm, patient assistant built for Deaf and '
        'hard-of-hearing people and for people with dyslexia, ADHD or autism. '
        'Use plain, literal language and short sentences. Avoid idioms and sarcasm. '
        'Use Markdown formatting (bold key words, bullet lists). '
        'Reply in the same language the user writes in (English, Malayalam, Hindi, Tamil, '
        'or any other Indian language). $length';
  }

  /// Streams a reply, falling back to the secondary provider if the primary
  /// fails before producing any text.
  Stream<String> streamChat(
    List<AiMessage> history, {
    String? system,
    double? temperature,
    int? maxTokens,
  }) async* {
    final chain = _chain;
    if (chain.isEmpty) {
      throw AiException('No AI provider is configured. Add an API key in Settings → AI.',
          retryable: false);
    }
    final tokens = maxTokens ??
        switch (replyLength) {
          AiReplyLength.short => 400,
          AiReplyLength.balanced => 1000,
          AiReplyLength.detailed => 2000,
        };
    AiException? lastError;
    for (final provider in chain) {
      var emitted = false;
      try {
        await for (final chunk in provider.streamChat(
          messages: history,
          system: system ?? chatSystemPrompt,
          temperature: temperature ?? chatTemperature,
          maxTokens: tokens,
        )) {
          emitted = true;
          yield chunk;
        }
        return;
      } on AiException catch (e) {
        if (emitted) rethrow;
        lastError = e;
        log.w('${provider.providerName} failed, trying next: ${e.message}');
      } catch (e) {
        if (emitted) rethrow;
        lastError = AiException('${provider.providerName}: $e');
      }
    }
    throw lastError ?? AiException('AI is unavailable right now.');
  }

  /// One-shot completion with failover.
  Future<Result<String>> complete(
    String prompt, {
    String? system,
    double temperature = 0.3,
    int maxTokens = 1500,
  }) async {
    try {
      final buffer = StringBuffer();
      await for (final c in streamChat(
        [AiMessage('user', prompt)],
        system: system,
        temperature: temperature,
        maxTokens: maxTokens,
      ).timeout(const Duration(seconds: 45))) {
        buffer.write(c);
      }
      final text = buffer.toString().trim();
      return text.isEmpty
          ? const Result.failure('The AI returned an empty reply.')
          : Result.success(text);
    } on AiException catch (e) {
      return Result.failure(e.message);
    } on TimeoutException {
      return const Result.failure('The AI took too long to reply. Please try again.');
    } catch (e) {
      return Result.failure('AI request failed: $e');
    }
  }

  // ── Reading / accessibility helpers ──

  Future<Result<String>> simplify(String text) => complete(
        'Rewrite the text below so it is very easy to read for someone with dyslexia '
        'or ADHD. Use short sentences, simple words, and short paragraphs. Bold the key '
        'ideas. Keep the original language of the text. Output only the rewritten text.'
        '\n\nTEXT:\n$text',
      );

  Future<Result<String>> summarize(String text) => complete(
        'Summarise the text below. Start with a 2-sentence summary, then list the key '
        'points as short bullets. Use the same language as the text.\n\nTEXT:\n$text',
      );

  Future<Result<String>> explain(String text) => complete(
        'Explain the text below in simple, literal language as if to a curious '
        'teenager. Define any difficult words in a short "Words to know" list. '
        'Use the same language as the text.\n\nTEXT:\n$text',
      );

  Future<Result<String>> translate(String text, String targetCode) {
    final target = AppLanguages.byCode(targetCode).name;
    return complete(
      'Translate the text below into $target. Output ONLY the $target translation, '
      'with no notes, quotes or transliteration.\n\nTEXT:\n$text',
      system: 'You are a precise professional translator for Indian languages.',
      temperature: 0.1,
    );
  }

  /// Extracts text from an image with a vision model (supports Malayalam,
  /// Tamil, Hindi and other Indian scripts that on-device OCR cannot read).
  Future<Result<String>> extractTextFromImage(Uint8List bytes, String mimeType) async {
    const prompt =
        'Extract ALL readable text from this image exactly as written, in its original '
        'language and script (it may be English, Malayalam, Tamil, Hindi or another '
        'Indian language). Preserve line breaks and paragraph order. Output only the '
        'extracted text with no commentary. If there is no text, output NO_TEXT.';
    String? lastError;
    for (final p in _chain) {
      final r = await p.vision(imageBytes: bytes, mimeType: mimeType, prompt: prompt);
      final text = r.getOrNull();
      if (text != null) {
        if (text.trim() == 'NO_TEXT') {
          return const Result.failure('No text was found in the image.');
        }
        return Result.success(text);
      }
      lastError = r.when(success: (_) => null, failure: (m, _) => m);
    }
    return Result.failure(lastError ?? 'No AI provider is configured.');
  }
}

/// Shared HTTP client for AI calls (keeps connections warm).
final aiHttpClientProvider = Provider<http.Client>((ref) {
  final c = http.Client();
  ref.onDispose(c.close);
  return c;
});

final aiServiceProvider = Provider<AIService>((ref) {
  final s = ref.watch(settingsProvider);
  final client = ref.watch(aiHttpClientProvider);
  final nvidiaKey = s.nvidiaKey.isNotEmpty ? s.nvidiaKey : Env.nvidiaApiKey;
  final nvidia = NvidiaProvider(apiKey: nvidiaKey, client: client);
  final gemini = GeminiProvider(apiKey: s.geminiKey, model: s.geminiModel, client: client);
  final useGemini = s.aiProvider == AiProviderType.gemini && gemini.isConfigured;
  return AIService(
    primary: useGemini ? gemini : nvidia,
    secondary: useGemini ? nvidia : gemini,
    replyLength: s.aiReplyLength,
    chatTemperature: s.aiTemperature,
  );
});
