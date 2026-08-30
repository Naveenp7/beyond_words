// coverage:ignore-file
// ──────────────────────────────────────────────────────────
// Beyond Words — Environment Configuration
// Uses Envied for compile-time, obfuscated environment variables.
// ──────────────────────────────────────────────────────────
//
// To use:
// 1. Copy .env.example to .env
// 2. Fill in your API keys
// 3. Run: dart run build_runner build
//
// The generated .g.dart file is gitignored for security.
// ──────────────────────────────────────────────────────────

import 'package:envied/envied.dart';

part 'env.g.dart';

/// Compile-time environment configuration.
///
/// Values are read from the `.env` file at build time and obfuscated
/// in the compiled binary to resist casual reverse engineering.
@Envied(path: '.env', obfuscate: true)
abstract class Env {
  /// NVIDIA Inference API key for AI assistant features.
  ///
  /// This key is only used for optional AI enhancements —
  /// core features work without it.
  @EnviedField(varName: 'NVIDIA_API_KEY', defaultValue: '')
  static String nvidiaApiKey = _Env.nvidiaApiKey;

  /// LibreTranslate server URL for translation features.
  ///
  /// Defaults to the public instance. Users can self-host
  /// for better performance and no rate limits.
  @EnviedField(
    varName: 'LIBRE_TRANSLATE_URL',
    defaultValue: 'https://translate.terraprint.co',
  )
  static String libreTranslateUrl = _Env.libreTranslateUrl;
}
