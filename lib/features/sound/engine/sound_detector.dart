import 'dart:math' as math;
import 'dart:typed_data';

import 'package:tflite_flutter/tflite_flutter.dart';

import 'sound_categories.dart';

/// Runtime configuration for the detector (derived from user settings).
class DetectorConfig {
  const DetectorConfig({
    this.sensitivity = 1,
    this.disabledCategories = const {},
    this.cooldownSec = 10,
  });

  final int sensitivity;
  final Set<String> disabledCategories;
  final int cooldownSec;

  /// Windows quieter than this are not classified (saves battery).
  double get silenceGateDb => switch (sensitivity) {
        0 => -55.0,
        2 => -70.0,
        _ => -63.0,
      };

  Map<String, Object> toJson() => {
        'sensitivity': sensitivity,
        'disabled': disabledCategories.toList(),
        'cooldown': cooldownSec,
      };

  static DetectorConfig fromJson(Map<dynamic, dynamic> j) => DetectorConfig(
        sensitivity: (j['sensitivity'] as num?)?.toInt() ?? 1,
        disabledCategories:
            ((j['disabled'] as List<dynamic>?) ?? const []).cast<String>().toSet(),
        cooldownSec: (j['cooldown'] as num?)?.toInt() ?? 10,
      );
}

/// A confirmed, alert-worthy sound event.
class SoundDetection {
  const SoundDetection({
    required this.category,
    required this.label,
    required this.confidence,
    required this.dbfs,
    required this.time,
  });

  final SoundCategory category;

  /// Most specific YAMNet label inside the category (e.g. "Ding-dong").
  final String label;
  final double confidence;
  final double dbfs;
  final DateTime time;
}

/// Result of analysing one ~1 s window.
class SoundAnalysis {
  const SoundAnalysis({
    required this.dbfs,
    required this.topSounds,
    required this.detections,
    required this.classified,
  });

  final double dbfs;

  /// Top YAMNet labels for this window (label → score), best first.
  final List<MapEntry<String, double>> topSounds;
  final List<SoundDetection> detections;

  /// False when the window was skipped by the silence gate.
  final bool classified;
}

/// Streaming YAMNet sound-event detector.
///
/// Feed raw 16 kHz mono PCM16 audio with [addPcm16]. Audio is analysed in
/// 0.975 s windows with 50 % overlap (one analysis every ~0.49 s). Each
/// category's score is the max of its member classes; an alert fires when
/// the score passes the sensitivity-adjusted threshold in enough of the
/// last four windows (temporal voting), or once on a very strong hit.
/// Per-category cooldowns prevent repeated alerts for the same sound.
class SoundDetector {
  SoundDetector({
    required Interpreter interpreter,
    required List<String> labels,
    DetectorConfig config = const DetectorConfig(),
  })  : _interpreter = interpreter,
        _labels = labels,
        _config = config {
    final inShape = _interpreter.getInputTensor(0).shape;
    _windowSize = inShape.isEmpty ? 15600 : inShape.last;
    _hopSize = _windowSize ~/ 2;
    final outShape = _interpreter.getOutputTensor(0).shape;
    _numClasses = outShape.isEmpty ? 521 : outShape.last;
    _ring = Float32List(_windowSize);
    _input = Float32List(_windowSize);
    _output = Float32List(_numClasses);
  }

  final Interpreter _interpreter;
  final List<String> _labels;
  DetectorConfig _config;

  late final int _windowSize;
  late final int _hopSize;
  late final int _numClasses;
  late final Float32List _ring;
  late final Float32List _input;
  late final Float32List _output;

  int _filled = 0;
  int _writePos = 0;
  int _sinceLast = 0;
  int? _carryByte;

  static const int _votingWindow = 4;
  final Map<String, List<double>> _history = {};
  final Map<String, DateTime> _lastFired = {};

  DetectorConfig get config => _config;

  void updateConfig(DetectorConfig config) => _config = config;

  /// Clears buffered audio (e.g. after the microphone was paused).
  void reset() {
    _filled = 0;
    _writePos = 0;
    _sinceLast = 0;
    _carryByte = null;
    _history.clear();
  }

  /// Feeds little-endian PCM16 bytes; returns zero or more analyses.
  List<SoundAnalysis> addPcm16(Uint8List bytes) {
    final results = <SoundAnalysis>[];
    var data = bytes;
    if (_carryByte != null) {
      final merged = Uint8List(bytes.length + 1);
      merged[0] = _carryByte!;
      merged.setRange(1, merged.length, bytes);
      data = merged;
      _carryByte = null;
    }
    final usable = data.length & ~1;
    if (usable != data.length) _carryByte = data[data.length - 1];

    final bd = ByteData.sublistView(data, 0, usable);
    final count = usable ~/ 2;
    for (var i = 0; i < count; i++) {
      _ring[_writePos] = bd.getInt16(i * 2, Endian.little) / 32768.0;
      _writePos = (_writePos + 1) % _windowSize;
      if (_filled < _windowSize) _filled++;
      _sinceLast++;
      if (_filled >= _windowSize && _sinceLast >= _hopSize) {
        _sinceLast = 0;
        results.add(_analyse());
      }
    }
    return results;
  }

  SoundAnalysis _analyse() {
    // Unroll the circular buffer (oldest sample first) into the input.
    final head = _windowSize - _writePos;
    _input.setRange(0, head, _ring, _writePos);
    _input.setRange(head, _windowSize, _ring, 0);
    var sumSq = 0.0;
    var mean = 0.0;
    for (var i = 0; i < _windowSize; i++) {
      mean += _input[i];
    }
    mean /= _windowSize;
    for (var i = 0; i < _windowSize; i++) {
      final v = _input[i] - mean; // remove DC offset
      _input[i] = v;
      sumSq += v * v;
    }
    final rms = math.sqrt(sumSq / _windowSize);
    final dbfs = rms <= 1e-7 ? -120.0 : 20 * math.log(rms) / math.ln10;

    if (dbfs < _config.silenceGateDb) {
      // Silence counts as a miss for every category.
      for (final h in _history.values) {
        _push(h, 0);
      }
      return SoundAnalysis(
        dbfs: dbfs,
        topSounds: const [],
        detections: const [],
        classified: false,
      );
    }

    _interpreter.getInputTensor(0).setTo(_input.buffer.asUint8List());
    _interpreter.invoke();
    _interpreter.getOutputTensor(0).copyTo(_output.buffer);

    final now = DateTime.now();
    final factor = SoundCategories.sensitivityFactor(_config.sensitivity);
    final detections = <SoundDetection>[];

    for (final cat in SoundCategories.all) {
      var best = 0.0;
      var bestIdx = -1;
      for (final idx in cat.classes) {
        if (idx < _numClasses && _output[idx] > best) {
          best = _output[idx];
          bestIdx = idx;
        }
      }
      // Speech from a TV / radio / music is not someone talking to you.
      if (cat.id == 'speech') {
        final media = [132, 137, 518, 519]
            .where((i) => i < _numClasses)
            .map((i) => _output[i])
            .fold<double>(0, math.max);
        if (media > best * 0.8) best *= 0.5;
      }

      final hist = _history.putIfAbsent(cat.id, () => <double>[]);
      _push(hist, best);
      if (_config.disabledCategories.contains(cat.id)) continue;

      final thr = (cat.threshold * factor).clamp(0.08, 0.9);
      final hits = hist.where((s) => s >= thr).length;
      final strong = best >= math.min(0.92, thr * 1.6);
      if (!(strong || hits >= cat.minHits)) continue;

      final cooldown = Duration(
        milliseconds: (_config.cooldownSec * 1000 * cat.cooldownFactor).round(),
      );
      final last = _lastFired[cat.id];
      if (last != null && now.difference(last) < cooldown) continue;

      _lastFired[cat.id] = now;
      final conf = hist.fold<double>(0, math.max);
      detections.add(
        SoundDetection(
          category: cat,
          label: bestIdx >= 0 && bestIdx < _labels.length ? _labels[bestIdx] : cat.name,
          confidence: conf,
          dbfs: dbfs,
          time: now,
        ),
      );
    }

    // Highest priority first.
    detections.sort((a, b) {
      final p = a.category.priority.index.compareTo(b.category.priority.index);
      return p != 0 ? p : b.confidence.compareTo(a.confidence);
    });

    return SoundAnalysis(
      dbfs: dbfs,
      topSounds: _topK(3),
      detections: detections,
      classified: true,
    );
  }

  void _push(List<double> h, double v) {
    h.add(v);
    if (h.length > _votingWindow) h.removeAt(0);
  }

  List<MapEntry<String, double>> _topK(int k) {
    final top = <MapEntry<String, double>>[];
    for (var i = 0; i < _numClasses; i++) {
      final s = _output[i];
      if (s < 0.08) continue;
      // Skip uninformative ambience labels.
      if (i == 494 || (i >= 500 && i <= 520)) continue;
      top.add(MapEntry(i < _labels.length ? _labels[i] : '#$i', s));
    }
    top.sort((a, b) => b.value.compareTo(a.value));
    return top.take(k).toList();
  }

  /// Parses the YAMNet class-map CSV (`index,mid,display_name`).
  static List<String> parseLabels(String csv) {
    final labels = <String>[];
    final lines = csv.split('\n');
    for (var i = 1; i < lines.length; i++) {
      final line = lines[i].trim();
      if (line.isEmpty) continue;
      final firstComma = line.indexOf(',');
      final secondComma = line.indexOf(',', firstComma + 1);
      if (secondComma < 0) continue;
      var name = line.substring(secondComma + 1).trim();
      if (name.startsWith('"') && name.endsWith('"')) {
        name = name.substring(1, name.length - 1);
      }
      labels.add(name);
    }
    return labels;
  }
}
