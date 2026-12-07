import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_foreground_task/flutter_foreground_task.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'app.dart';
import 'core/services/notification_service.dart';
import 'core/utils/logger.dart';
import 'features/settings/providers/settings_providers.dart';

/// Application entry point.
void main() {
  FlutterError.onError = (details) {
    log.e(
      'Flutter error: ${details.exceptionAsString()}',
      error: details.exception,
      stackTrace: details.stack,
    );
  };

  runZonedGuarded(
    () async {
      WidgetsFlutterBinding.ensureInitialized();
      log.i('Beyond Words starting up...');

      // Port used by the background sound-monitoring service to talk to the UI.
      FlutterForegroundTask.initCommunicationPort();

      final prefs = await SharedPreferences.getInstance();
      await NotificationService.instance.init();

      SystemChrome.setSystemUIOverlayStyle(
        const SystemUiOverlayStyle(
          systemNavigationBarColor: Colors.transparent,
          statusBarColor: Colors.transparent,
        ),
      );
      unawaited(SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge));

      runApp(
        ProviderScope(
          overrides: [sharedPrefsProvider.overrideWithValue(prefs)],
          child: const BeyondWordsApp(),
        ),
      );
    },
    (error, stackTrace) {
      log.e('Unhandled error', error: error, stackTrace: stackTrace);
    },
  );
}
