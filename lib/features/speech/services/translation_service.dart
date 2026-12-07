import 'dart:async';
import 'dart:collection';
import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:http/http.dart' as http;

import '../../../core/utils/logger.dart';
import '../../../core/utils/result.dart';
import '../../ai/services/ai_service.dart';

/// Low-latency translation with caching and multi-provider fallback.
///
/// 1. Google Translate web endpoint (≈0.3–0.6 s, excellent for Indian languages)
/// 2. AI translation (NVIDIA NIM / Gemini)
/// 3. MyMemory public API
///
/// A single keep-alive HTTP client is reused so live captions avoid a new
/// TLS handshake per sentence.
class TranslationService {
  TranslationService({required AIService Function() ai, http.Client? client})
      : _ai = ai,
        _client = client ?? http.Client();

  /// Read lazily so AI settings changes apply without losing the cache.
  final AIService Function() _ai;
  final http.Client _client;

  final LinkedHashMap<String, String> _cache = LinkedHashMap();
  static const int _cacheSize = 400;

  /// Consecutive Google failures; after 3 we skip it for a while.
  int _googleFailures = 0;
  DateTime? _googleRetryAt;

  Future<Result<String>> translate({
    required String text,
    required String sourceLang,
    required String targetLang,
  }) async {
    final trimmed = text.trim();
    if (trimmed.isEmpty) return const Result.success('');
    if (sourceLang == targetLang) return Result.success(trimmed);

    final key = '$sourceLang|$targetLang|$trimmed';
    final cached = _cache.remove(key);
    if (cached != null) {
      _cache[key] = cached;
      return Result.success(cached);
    }

    Result<String>? res;
    final googleAllowed =
        _googleRetryAt == null || DateTime.now().isAfter(_googleRetryAt!);
    if (googleAllowed) {
      res = await _google(trimmed, sourceLang, targetLang);
      if (res.isSuccess) {
        _googleFailures = 0;
        _googleRetryAt = null;
      } else if (++_googleFailures >= 3) {
        _googleRetryAt = DateTime.now().add(const Duration(minutes: 2));
        log.w('Google translate failing; using fallbacks for 2 minutes');
      }
    }
    if (res == null || !res.isSuccess) {
      final ai = _ai();
      if (ai.isConfigured) res = await ai.translate(trimmed, targetLang);
    }
    if (res == null || !res.isSuccess) {
      res = await _myMemory(trimmed, sourceLang, targetLang);
    }

    final out = res.getOrNull();
    if (out != null && out.isNotEmpty) {
      _cache[key] = out;
      if (_cache.length > _cacheSize) _cache.remove(_cache.keys.first);
      return Result.success(out);
    }
    return res;
  }

  Future<Result<String>> _google(String text, String sl, String tl) async {
    try {
      if (text.length <= 1500) return await _googleSingle(text, sl, tl);
      final parts = <String>[];
      for (final chunk in _chunks(text, 1500)) {
        final r = await _googleSingle(chunk, sl, tl);
        final v = r.getOrNull();
        if (v == null) return r;
        parts.add(v);
      }
      return Result.success(parts.join(' '));
    } catch (e) {
      return Result.failure('Google translate error: $e');
    }
  }

  Future<Result<String>> _googleSingle(String text, String sl, String tl) async {
    final uri = Uri.https('translate.googleapis.com', '/translate_a/single', {
      'client': 'gtx',
      'sl': sl,
      'tl': tl,
      'dt': 't',
      'q': text,
    });
    final resp = await _client.get(uri, headers: {
      'User-Agent': 'Mozilla/5.0 (Linux; Android 11) AppleWebKit/537.36',
    }).timeout(const Duration(seconds: 4));
    if (resp.statusCode != 200) {
      return Result.failure('Google translate HTTP ${resp.statusCode}');
    }
    final data = jsonDecode(utf8.decode(resp.bodyBytes));
    final buffer = StringBuffer();
    if (data is List && data.isNotEmpty && data[0] is List) {
      for (final part in data[0] as List<dynamic>) {
        if (part is List && part.isNotEmpty && part[0] is String) {
          buffer.write(part[0] as String);
        }
      }
    }
    final out = buffer.toString().trim();
    return out.isEmpty
        ? const Result.failure('Google translate returned nothing')
        : Result.success(out);
  }

  Future<Result<String>> _myMemory(String text, String sl, String tl) async {
    try {
      final uri = Uri.https('api.mymemory.translated.net', '/get', {
        'q': text.length > 480 ? text.substring(0, 480) : text,
        'langpair': '${sl == 'auto' ? 'en' : sl}|$tl',
      });
      final resp = await _client.get(uri).timeout(const Duration(seconds: 6));
      if (resp.statusCode == 200) {
        final data = jsonDecode(utf8.decode(resp.bodyBytes)) as Map<String, dynamic>;
        final t = (data['responseData'] as Map<String, dynamic>?)?['translatedText'];
        if (t is String && t.trim().isNotEmpty && !t.startsWith('MYMEMORY WARNING')) {
          return Result.success(t.trim());
        }
      }
      return const Result.failure('MyMemory returned no translation');
    } catch (e) {
      return Result.failure('Translation unavailable: $e');
    }
  }

  List<String> _chunks(String text, int max) {
    final sentences = text.split(RegExp(r'(?<=[.!?।\n])\s+'));
    final out = <String>[];
    final current = StringBuffer();
    for (final s in sentences) {
      if (current.length + s.length + 1 > max && current.isNotEmpty) {
        out.add(current.toString());
        current.clear();
      }
      if (s.length > max) {
        for (var i = 0; i < s.length; i += max) {
          out.add(s.substring(i, i + max > s.length ? s.length : i + max));
        }
        continue;
      }
      if (current.isNotEmpty) current.write(' ');
      current.write(s);
    }
    if (current.isNotEmpty) out.add(current.toString());
    return out;
  }

  /// Pre-opens the HTTPS connection so the first live caption is fast.
  Future<void> warmUp() async {
    try {
      await _client
          .head(Uri.https('translate.googleapis.com', '/'))
          .timeout(const Duration(seconds: 3));
    } catch (_) {}
  }
}

final translationServiceProvider = Provider<TranslationService>((ref) {
  final client = http.Client();
  ref.onDispose(client.close);
  return TranslationService(ai: () => ref.read(aiServiceProvider), client: client);
});
