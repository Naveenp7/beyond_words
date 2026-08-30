import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';
import 'package:path_provider/path_provider.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:tflite_flutter/tflite_flutter.dart';
import 'package:http/http.dart' as http;

import '../../../core/utils/logger.dart';
import '../../../core/utils/result.dart';

part 'sound_classifier_service.g.dart';

/// Service managing YAMNet sound classification using TensorFlow Lite.
///
/// Runs offline. Downloads model once, parses raw audio buffers,
/// and returns predicted sound categories.
class SoundClassifierService {
  SoundClassifierService();

  Interpreter? _interpreter;
  List<String>? _labels;

  /// Downloads YAMNet model and labels from HuggingFace/Git files.
  Future<Result<void>> initialize() async {
    try {
      final docDir = await getApplicationDocumentsDirectory();
      final modelDir = Directory('${docDir.path}/yamnet');
      if (!modelDir.existsSync()) {
        modelDir.createSync(recursive: true);
      }

      final modelFile = File('${modelDir.path}/yamnet.tflite');
      final labelsFile = File('${modelDir.path}/yamnet_labels.txt');

      if (!modelFile.existsSync()) {
        log.i('Downloading YAMNet TFLite model...');
        final modelUrls = [
          'https://storage.googleapis.com/mediapipe-models/audio_classifier/yamnet/float32/1/yamnet.tflite',
          'https://github.com/google-ai-edge/mediapipe/raw/master/mediapipe/modules/audio_classifier/yamnet_without_metadata.tflite',
          'https://github.com/antonyharfield/tflite-models-audioset-yamnet/raw/master/yamnet.tflite',
        ];

        http.Response? resp;
        for (final url in modelUrls) {
          try {
            log.d('Trying model URL: $url');
            final r = await http.get(
              Uri.parse(url),
              headers: {
                'User-Agent': 'BeyondWords/1.0.0',
                'Accept': '*/*',
              },
            ).timeout(const Duration(seconds: 45));

            if (r.statusCode == 200) {
              resp = r;
              break;
            }
            log.w('URL $url failed with status: ${r.statusCode}');
          } catch (e) {
            log.w('Error downloading from $url: $e');
          }
        }

        if (resp == null || resp.statusCode != 200) {
          return Result.failure('Model download failed after trying multiple sources.');
        }
        await modelFile.writeAsBytes(resp.bodyBytes);
      }

      if (!labelsFile.existsSync()) {
        log.i('Downloading YAMNet labels...');
        final labelsUrls = [
          'https://raw.githubusercontent.com/tensorflow/models/master/research/audioset/yamnet/yamnet_class_map.csv',
          'https://raw.githubusercontent.com/tensorflow/models/main/research/audioset/yamnet/yamnet_class_map.csv',
          'https://huggingface.co/qualcomm/YamNet/resolve/main/yamnet_class_map.csv',
        ];

        http.Response? resp;
        for (final url in labelsUrls) {
          try {
            final r = await http.get(
              Uri.parse(url),
              headers: {'User-Agent': 'BeyondWords/1.0.0'},
            ).timeout(const Duration(seconds: 15));
            if (r.statusCode == 200) {
              resp = r;
              break;
            }
          } catch (_) {}
        }

        if (resp == null || resp.statusCode != 200) {
          return Result.failure('Labels download failed.');
        }
        
        // Parse CSV class map map to simple labels list
        final lines = utf8.decode(resp.bodyBytes).split('\n');
        final labelsList = <String>[];
        for (var i = 1; i < lines.length; i++) {
          final parts = lines[i].split(',');
          if (parts.length > 2) {
            labelsList.add(parts[2].replaceAll('"', '').trim());
          }
        }
        await labelsFile.writeAsString(labelsList.join('\n'));
      }

      _labels = await labelsFile.readAsLines();
      _interpreter = Interpreter.fromFile(modelFile);

      final inputTensors = _interpreter!.getInputTensors();
      log.i('YAMNet classifier initialized. Input shape: ${inputTensors.first.shape}');

      return const Result.success(null);
    } catch (e, stack) {
      log.e('YAMNet initialization failed', error: e, stackTrace: stack);
      return Result.failure('YAMNet failed: $e', exception: e, stackTrace: stack);
    }
  }

  /// Classifies audio samples (expects float32 mono PCM samples at 16kHz).
  ///
  /// Returns a map of classification tags above threshold.
  Result<Map<String, double>> classify(List<double> samples) {
    if (_interpreter == null || _labels == null) {
      return const Result.failure('Sound classifier is not initialized.');
    }

    try {
      final inputTensors = _interpreter!.getInputTensors();
      if (inputTensors.isEmpty) return const Result.failure('No input tensors found');
      
      final inputShape = inputTensors.first.shape;
      final targetLength = inputShape.isEmpty ? 15600 : (inputShape.length > 1 ? inputShape[1] : inputShape[0]);

      // Prepare Float32List for YAMNet
      final Float32List input = Float32List(targetLength);
      for (int i = 0; i < targetLength; i++) {
        if (i < samples.length) {
          input[i] = samples[i];
        } else {
          input[i] = 0.0;
        }
      }

      // Output shape is [1, 521]
      final output = {0: List<List<double>>.generate(1, (_) => List<double>.filled(521, 0.0))};

      _interpreter!.runForMultipleInputs([input], output);

      final scores = (output[0] as List<List<double>>).first;
      final results = <String, double>{};

      for (var i = 0; i < scores.length; i++) {
        final score = scores[i];
        // Only include reasonably confident results
        if (score > 0.1 && i < _labels!.length) {
          results[_labels![i]] = score;
        }
      }

      return Result.success(results);
    } catch (e, stack) {
      log.e('YAMNet classification failed', error: e, stackTrace: stack);
      return Result.failure('Classification failed: $e', exception: e, stackTrace: stack);
    }
  }

  /// Releases resources.
  void dispose() {
    _interpreter?.close();
  }
}

@Riverpod(keepAlive: true)
SoundClassifierService soundClassifierService(SoundClassifierServiceRef ref) {
  final service = SoundClassifierService();
  ref.onDispose(service.dispose);
  return service;
}
