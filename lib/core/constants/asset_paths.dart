/// Centralized asset path constants.
///
/// Prevents typos and provides a single point of change
/// if assets are reorganized.
class AssetPaths {
  const AssetPaths._();

  // ── Fonts ──
  static const String fontsDir = 'assets/fonts';
  static const String openDyslexicRegular =
      'assets/fonts/OpenDyslexic-Regular.otf';
  static const String openDyslexicBold = 'assets/fonts/OpenDyslexic-Bold.otf';

  // ── Images ──
  static const String imagesDir = 'assets/images';

  // ── ML Models ──
  static const String whisperDir = 'assets/models/whisper';
  static const String yamnetDir = 'assets/models/yamnet';
  static const String yamnetModel = 'assets/models/yamnet/yamnet.tflite';
  static const String yamnetLabels = 'assets/models/yamnet/yamnet_labels.txt';
}
