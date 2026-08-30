import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'app.dart';
import 'core/utils/logger.dart';

/// Application entry point.
///
/// Responsibilities:
/// 1. Initialize Flutter binding
/// 2. Set up error handling zone
/// 3. Initialize Riverpod scope
/// 4. Launch the app
void main() {
  // Catch synchronous errors in the Flutter framework.
  FlutterError.onError = (details) {
    log.e(
      'Flutter error: ${details.exceptionAsString()}',
      error: details.exception,
      stackTrace: details.stack,
    );
  };

  // Run the app inside an error zone to catch async errors.
  runZonedGuarded(
    () {
      WidgetsFlutterBinding.ensureInitialized();
      log.i('Beyond Words starting up...');

      runApp(
        const ProviderScope(
          child: BeyondWordsApp(),
        ),
      );
    },
    (error, stackTrace) {
      log.e(
        'Unhandled error',
        error: error,
        stackTrace: stackTrace,
      );
    },
  );
}
