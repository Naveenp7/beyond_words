import 'package:logger/logger.dart';

/// Application-wide logger instance.
///
/// Usage:
/// ```dart
/// import 'package:beyond_words/core/utils/logger.dart';
///
/// log.d('Debug message');
/// log.i('Info message');
/// log.w('Warning message');
/// log.e('Error message', error: exception, stackTrace: stack);
/// ```
///
/// We use a single global instance rather than per-class loggers
/// for simplicity. The Logger package provides:
/// - Formatted output with colors
/// - Stack trace for errors
/// - Level filtering
/// - No `print()` statements
final Logger log = Logger(
  printer: PrettyPrinter(
    lineLength: 80,
    dateTimeFormat: DateTimeFormat.onlyTimeAndSinceStart,
  ),
);

/// Production logger with minimal output.
///
/// Switch to this in release builds to reduce log noise.
final Logger logRelease = Logger(
  printer: PrettyPrinter(
    methodCount: 0,
    errorMethodCount: 5,
    lineLength: 80,
    colors: false,
    printEmojis: false,
    dateTimeFormat: DateTimeFormat.onlyTime,
  ),
  level: Level.warning,
);
