/// Runtime application configuration.
///
/// Holds values that can be changed at runtime (e.g., user-provided
/// API keys from Settings) while falling back to compile-time defaults.
class AppConfig {
  const AppConfig._();

  /// NVIDIA API base URL (OpenAI-compatible endpoint).
  static const String nvidiaBaseUrl = 'https://integrate.api.nvidia.com/v1';

  /// Default LLM model identifier (high-speed multimodal instruction model).
  static const String defaultModel = 'meta/llama-3.2-11b-vision-instruct';

  /// Fallback LLM model identifier (high-speed alternative).
  static const String fallbackModel = 'meta/llama-3.2-3b-instruct';

  /// Maximum tokens for LLM responses (kept small for fast, concise answers).
  static const int maxTokens = 256;

  /// LLM temperature (0.0 = deterministic, 1.0 = creative).
  static const double defaultTemperature = 0.7;

  /// Whisper model variants available for download.
  static const Map<String, String> whisperModels = {
    'tiny': 'ggml-tiny.bin',
    'base': 'ggml-base.bin',
    'small': 'ggml-small.bin',
  };

  /// Default Whisper model to use.
  static const String defaultWhisperModel = 'base';

  /// Audio recording sample rate for Whisper (must be 16kHz).
  static const int audioSampleRate = 16000;

  /// Audio chunk duration in seconds for real-time transcription.
  static const int audioChunkDurationSec = 10;

  /// YAMNet confidence threshold for sound classification.
  static const double soundConfidenceThreshold = 0.3;

  /// Minimum seconds between duplicate sound alerts.
  static const int soundAlertCooldownSec = 5;
}
