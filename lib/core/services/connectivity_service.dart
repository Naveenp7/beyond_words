import 'dart:async';

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../utils/logger.dart';

part 'connectivity_service.g.dart';

/// Provides the current network connectivity status.
///
/// This is critical for the app because:
/// - Core features work offline (OCR, STT, TTS, Sound Detection)
/// - AI features require internet (NVIDIA LLM)
/// - Translation may require internet (LibreTranslate)
///
/// The UI uses this to:
/// - Show/hide online-only features
/// - Display connectivity banners
/// - Queue operations for when connectivity returns
@riverpod
Stream<bool> connectivityStatus(ConnectivityStatusRef ref) {
  final connectivity = Connectivity();

  return connectivity.onConnectivityChanged.map((results) {
    final isConnected =
        results.any((r) => r != ConnectivityResult.none);
    log.i('Connectivity changed: ${isConnected ? "online" : "offline"}');
    return isConnected;
  });
}

/// Provides a one-shot check of current connectivity.
@riverpod
Future<bool> isConnected(IsConnectedRef ref) async {
  final results = await Connectivity().checkConnectivity();
  return results.any((r) => r != ConnectivityResult.none);
}
