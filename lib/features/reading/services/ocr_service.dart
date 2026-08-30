import 'dart:io';
import 'package:google_mlkit_text_recognition/google_mlkit_text_recognition.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../../core/utils/logger.dart';
import '../../../core/utils/result.dart';

part 'ocr_service.g.dart';

/// Service class for performing on-device, offline OCR (Optical Character Recognition)
/// using Google's Mobile ML Kit Text Recognition.
class OcrService {
  OcrService();

  final TextRecognizer _textRecognizer = TextRecognizer();

  /// Performs OCR on an image file and extracts the text.
  ///
  /// Runs completely offline.
  Future<Result<String>> extractText(File imageFile) async {
    try {
      log.i('Starting OCR text extraction for file: ${imageFile.path}');
      final inputImage = InputImage.fromFile(imageFile);
      final RecognizedText recognizedText = await _textRecognizer.processImage(inputImage);
      
      final text = recognizedText.text;
      log.i('OCR text extraction completed. Length: ${text.length}');
      
      if (text.trim().isEmpty) {
        return const Result.failure('No text was found in the image.');
      }
      
      return Result.success(text);
    } catch (e, stack) {
      log.e('Failed to perform OCR', error: e, stackTrace: stack);
      return Result.failure('OCR processing failed: $e', exception: e, stackTrace: stack);
    }
  }

  /// Closes the recognizer and releases resources.
  void dispose() {
    _textRecognizer.close();
  }
}

@Riverpod(keepAlive: true)
OcrService ocrService(OcrServiceRef ref) {
  final service = OcrService();
  ref.onDispose(service.dispose);
  return service;
}
