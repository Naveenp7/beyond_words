import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_mlkit_text_recognition/google_mlkit_text_recognition.dart';
import 'package:image_picker/image_picker.dart';

import '../../../core/utils/logger.dart';
import '../../../core/utils/result.dart';
import '../../ai/services/ai_service.dart';

enum ScanMode { offline, ai }

/// Text extraction from images.
///
/// * Offline: Google ML Kit (Latin script, fast, private).
/// * AI: vision model (NVIDIA / Gemini) — reads Malayalam, Tamil, Hindi and
///   other Indian scripts that ML Kit cannot.
///
/// Each mode falls back to the other when it finds nothing.
class OcrService {
  OcrService(this._ai);

  final AIService Function() _ai;
  final TextRecognizer _recognizer = TextRecognizer();
  final ImagePicker _picker = ImagePicker();

  Future<File?> pick({required bool camera}) async {
    try {
      final x = await _picker.pickImage(
        source: camera ? ImageSource.camera : ImageSource.gallery,
        imageQuality: 88,
        maxWidth: 2200,
        maxHeight: 2200,
      );
      return x == null ? null : File(x.path);
    } catch (e) {
      log.e('Image pick failed', error: e);
      rethrow;
    }
  }

  Future<Result<String>> extract(File file, ScanMode mode) async {
    if (mode == ScanMode.ai) {
      final r = await _aiExtract(file);
      if (r.isSuccess) return r;
      log.w('AI scan failed, trying offline OCR');
      final offline = await _mlKit(file);
      return offline.isSuccess ? offline : r;
    }
    final r = await _mlKit(file);
    final text = r.getOrNull() ?? '';
    // Very little text usually means a non-Latin script — let AI try.
    if (text.trim().length < 4 && _ai().isConfigured) {
      final ai = await _aiExtract(file);
      if (ai.isSuccess) return ai;
    }
    return r;
  }

  Future<Result<String>> _mlKit(File file) async {
    try {
      final recognized = await _recognizer.processImage(InputImage.fromFile(file));
      final text = recognized.blocks.map((b) => b.text).join('\n\n').trim();
      if (text.isEmpty) return const Result.failure('No text was found in the image.');
      return Result.success(text);
    } catch (e, st) {
      log.e('ML Kit OCR failed', error: e, stackTrace: st);
      return Result.failure('Text recognition failed: $e');
    }
  }

  Future<Result<String>> _aiExtract(File file) async {
    final ai = _ai();
    if (!ai.isConfigured) return const Result.failure('AI is not configured.');
    final bytes = await file.readAsBytes();
    final lower = file.path.toLowerCase();
    final mime =
        lower.endsWith('.png')
            ? 'image/png'
            : lower.endsWith('.webp')
            ? 'image/webp'
            : 'image/jpeg';
    return ai.extractTextFromImage(bytes, mime);
  }

  void dispose() => _recognizer.close();
}

final ocrServiceProvider = Provider<OcrService>((ref) {
  final s = OcrService(() => ref.read(aiServiceProvider));
  ref.onDispose(s.dispose);
  return s;
});
