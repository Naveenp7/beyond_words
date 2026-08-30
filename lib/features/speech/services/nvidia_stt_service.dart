import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:riverpod_annotation/riverpod_annotation.dart';
import '../../../core/config/env.dart';
import '../../../core/utils/logger.dart';
import '../../../core/utils/result.dart';

part 'nvidia_stt_service.g.dart';

/// High-performance Speech-to-Text service using NVIDIA Cloud AI.
class NvidiaSttService {
  NvidiaSttService({required this.apiKey});

  final String apiKey;

  /// Transcribes a small audio chunk. Optimized for speed to enable "live" feel.
  Future<Result<String>> transcribeChunk(String audioPath, String language) async {
    try {
      // Using the NVIDIA API Catalog endpoint
      final request = http.MultipartRequest(
        'POST',
        Uri.parse('https://ai.api.nvidia.com/v1/audio/transcriptions'),
      );

      request.headers['Authorization'] = 'Bearer $apiKey';
      request.files.add(await http.MultipartFile.fromPath('file', audioPath));
      request.fields['model'] = 'nvidia/parakeet-ctc-1.1b-asr';
      request.fields['language'] = language == 'ml' ? 'ml-IN' : 'en-US';
      request.fields['response_format'] = 'json';

      final streamedResponse = await request.send().timeout(const Duration(seconds: 10));
      final response = await http.Response.fromStream(streamedResponse);

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body) as Map<String, dynamic>;
        final text = (data['text'] as String?) ?? '';
        return Result.success(text.trim());
      } else {
        // Log detailed error from NVIDIA
        log.e('NVIDIA STT API Error: ${response.statusCode} - ${response.body}');
        
        // If 404, try the integration subdomain as backup
        if (response.statusCode == 404) {
           return await _transcribeChunkFallback(audioPath, language);
        }
        
        return Result.failure('NVIDIA STT Error: ${response.statusCode}');
      }
    } catch (e) {
      return Result.failure('NVIDIA Connection failed: $e');
    }
  }

  /// Fallback using the integration endpoint if the main one 404s
  Future<Result<String>> _transcribeChunkFallback(String audioPath, String language) async {
    try {
      final request = http.MultipartRequest(
        'POST',
        Uri.parse('https://integrate.api.nvidia.com/v1/audio/transcriptions'),
      );

      request.headers['Authorization'] = 'Bearer $apiKey';
      request.files.add(await http.MultipartFile.fromPath('file', audioPath));
      request.fields['model'] = 'nvidia/parakeet-ctc-1.1b-asr';
      request.fields['language'] = language == 'ml' ? 'ml-IN' : 'en-US';
      request.fields['response_format'] = 'json';

      final streamedResponse = await request.send().timeout(const Duration(seconds: 10));
      final response = await http.Response.fromStream(streamedResponse);

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body) as Map<String, dynamic>;
        final text = (data['text'] as String?) ?? '';
        return Result.success(text.trim());
      } else {
        return Result.failure('NVIDIA Fallback Error: ${response.statusCode}');
      }
    } catch (e) {
      return Result.failure('NVIDIA Fallback failed: $e');
    }
  }
}

@Riverpod(keepAlive: true)
NvidiaSttService nvidiaSttService(NvidiaSttServiceRef ref) {
  return NvidiaSttService(apiKey: Env.nvidiaApiKey);
}
