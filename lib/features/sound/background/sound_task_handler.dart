import 'dart:async';
import 'dart:io';
import 'dart:typed_data';

import 'package:drift/drift.dart' show Value;
import 'package:flutter_foreground_task/flutter_foreground_task.dart';
import 'package:record/record.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:tflite_flutter/tflite_flutter.dart';
import 'package:vibration/vibration.dart';

import '../../../core/database/app_database.dart';
import '../../../core/services/notification_service.dart';
import '../../../core/utils/logger.dart';
import '../../settings/providers/settings_providers.dart';
import '../engine/sound_categories.dart';
import '../engine/sound_detector.dart';

/// Keys / message types shared between the UI isolate and the service.
class SoundIpc {
  const SoundIpc._();
  static const modelPathKey = 'sound_model_path';
  static const labelsPathKey = 'sound_labels_path';
  static const pausedKey = 'sound_paused_for_speech';

  // UI → service commands
  static const cmdConfig = 'config';
  static const cmdPause = 'pause';
  static const cmdResume = 'resume';
  static const cmdPing = 'ping';

  // service → UI messages
  static const msgStatus = 'status';
  static const msgLevel = 'level';
  static const msgEvent = 'event';
  static const msgError = 'error';
}

/// Entry point of the background isolate started by the foreground service.
@pragma('vm:entry-point')
void soundTaskCallback() {
  FlutterForegroundTask.setTaskHandler(SoundTaskHandler());
}

/// Runs continuous sound detection inside an Android foreground service so
/// it keeps working with the screen off or the app in the background.
class SoundTaskHandler extends TaskHandler {
  AudioRecorder? _recorder;
  StreamSubscription<Uint8List>? _audioSub;
  Interpreter? _interpreter;
  SoundDetector? _detector;
  AppDatabase? _db;

  bool _notify = true;
  bool _vibrate = true;
  bool _paused = false;
  DateTime? _pausedAt;
  DateTime _lastAudio = DateTime.now();
  DateTime _lastLevelSent = DateTime.fromMillisecondsSinceEpoch(0);
  bool _restarting = false;
  int _alertsThisSession = 0;
  String? _lastAlertText;

  @override
  Future<void> onStart(DateTime timestamp, TaskStarter starter) async {
    log.i('Sound service starting ($starter)');
    try {
      await NotificationService.instance.init();
      final prefs = await SharedPreferences.getInstance();
      await prefs.reload();
      _applyPrefs(prefs);

      final modelPath = prefs.getString(SoundIpc.modelPathKey);
      final labelsPath = prefs.getString(SoundIpc.labelsPathKey);
      if (modelPath == null || labelsPath == null || !File(modelPath).existsSync()) {
        throw StateError('Sound model is not installed. Open the app once.');
      }
      final options = InterpreterOptions()..threads = 2;
      _interpreter = Interpreter.fromFile(File(modelPath), options: options);
      final labels = SoundDetector.parseLabels(await File(labelsPath).readAsString());
      _detector = SoundDetector(
        interpreter: _interpreter!,
        labels: labels,
        config: _configFromPrefs(prefs),
      );
      _db = AppDatabase();

      _paused = prefs.getBool(SoundIpc.pausedKey) ?? false;
      if (!_paused) await _startMic();
      _sendStatus();
    } catch (e, st) {
      log.e('Sound service failed to start', error: e, stackTrace: st);
      FlutterForegroundTask.sendDataToMain({
        'type': SoundIpc.msgError,
        'message': e.toString(),
      });
      await FlutterForegroundTask.updateService(
        notificationTitle: 'Sound awareness stopped',
        notificationText: 'Could not start: $e',
      );
    }
  }

  DetectorConfig _configFromPrefs(SharedPreferences p) => DetectorConfig(
        sensitivity: p.getInt(SettingsKeys.soundSensitivity) ?? 1,
        disabledCategories:
            (p.getStringList(SettingsKeys.soundDisabledCategories) ?? const ['vehicle'])
                .toSet(),
        cooldownSec: p.getInt(SettingsKeys.soundCooldown) ?? 10,
      );

  void _applyPrefs(SharedPreferences p) {
    _notify = p.getBool(SettingsKeys.soundNotify) ?? true;
    _vibrate = p.getBool(SettingsKeys.soundVibrate) ?? true;
  }

  Future<void> _startMic() async {
    await _stopMic();
    _recorder = AudioRecorder();
    Stream<Uint8List>? stream;
    // Voice-recognition source disables noise suppression / AGC on most
    // devices, so alarms and doorbells are not filtered out.
    for (final source in [
      AndroidAudioSource.voiceRecognition,
      AndroidAudioSource.mic,
      AndroidAudioSource.defaultSource,
    ]) {
      try {
        stream = await _recorder!.startStream(
          RecordConfig(
            encoder: AudioEncoder.pcm16bits,
            sampleRate: 16000,
            numChannels: 1,
            androidConfig: AndroidRecordConfig(
              audioSource: source,
              manageBluetooth: false,
            ),
          ),
        );
        log.i('Sound service mic started with source $source');
        break;
      } catch (e) {
        log.w('Mic source $source failed: $e');
        try {
          await _recorder!.stop();
        } catch (_) {}
      }
    }
    if (stream == null) throw StateError('Microphone is unavailable.');
    _detector?.reset();
    _lastAudio = DateTime.now();
    _audioSub = stream.listen(
      _onAudio,
      onError: (Object e) => log.w('Mic stream error: $e'),
      cancelOnError: false,
    );
  }

  Future<void> _stopMic() async {
    await _audioSub?.cancel();
    _audioSub = null;
    final r = _recorder;
    _recorder = null;
    if (r != null) {
      try {
        await r.stop();
      } catch (_) {}
      try {
        await r.dispose();
      } catch (_) {}
    }
  }

  void _onAudio(Uint8List chunk) {
    _lastAudio = DateTime.now();
    final detector = _detector;
    if (detector == null || _paused) return;
    final analyses = detector.addPcm16(chunk);
    for (final a in analyses) {
      final now = DateTime.now();
      if (now.difference(_lastLevelSent).inMilliseconds >= 450) {
        _lastLevelSent = now;
        FlutterForegroundTask.sendDataToMain({
          'type': SoundIpc.msgLevel,
          'db': a.dbfs,
          'top': [
            for (final t in a.topSounds) [t.key, t.value],
          ],
        });
      }
      for (final d in a.detections) {
        unawaited(_handleDetection(d));
      }
    }
  }

  Future<void> _handleDetection(SoundDetection d) async {
    _alertsThisSession++;
    log.i('Detected ${d.category.id} (${d.label}) ${d.confidence.toStringAsFixed(2)}');

    if (_notify) {
      await NotificationService.instance.showSoundAlert(
        category: d.category,
        label: d.label,
        confidence: d.confidence,
        time: d.time,
        silent: !_vibrate,
      );
    } else if (_vibrate) {
      try {
        if (await Vibration.hasVibrator()) {
          await Vibration.vibrate(
            pattern: d.category.isCritical
                ? [0, 900, 250, 900, 250, 900]
                : [0, 400, 200, 400],
          );
        }
      } catch (_) {}
    }

    try {
      await _db?.insertDetectedSound(
        DetectedSoundsCompanion.insert(
          label: d.label,
          categoryIndex: SoundCategories.all.indexOf(d.category),
          confidence: d.confidence,
          wasAlerted: Value(_notify || _vibrate),
        ),
      );
    } catch (e) {
      log.w('Could not log detection: $e');
    }

    FlutterForegroundTask.sendDataToMain({
      'type': SoundIpc.msgEvent,
      'cat': d.category.id,
      'label': d.label,
      'conf': d.confidence,
      'db': d.dbfs,
      't': d.time.millisecondsSinceEpoch,
    });

    final hh = d.time.hour.toString().padLeft(2, '0');
    final mm = d.time.minute.toString().padLeft(2, '0');
    _lastAlertText = 'Last: ${d.category.emoji} ${d.category.name} at $hh:$mm';
    await _updateServiceNotification();
  }

  Future<void> _updateServiceNotification() async {
    await FlutterForegroundTask.updateService(
      notificationTitle: _paused
          ? 'Sound awareness paused'
          : 'Sound awareness is listening',
      notificationText: _paused
          ? 'Paused while Live Translate uses the microphone'
          : (_lastAlertText ??
              'You will be alerted on your phone and watch'),
    );
  }

  void _sendStatus() {
    FlutterForegroundTask.sendDataToMain({
      'type': SoundIpc.msgStatus,
      'state': _paused ? 'paused' : (_recorder != null ? 'listening' : 'starting'),
      'alerts': _alertsThisSession,
    });
  }

  @override
  void onRepeatEvent(DateTime timestamp) {
    // Watchdog: revive the microphone if audio stopped flowing.
    if (_paused) {
      final since = _pausedAt == null ? Duration.zero : timestamp.difference(_pausedAt!);
      if (since > const Duration(minutes: 45)) unawaited(_resume());
    } else if (!_restarting &&
        _detector != null &&
        timestamp.difference(_lastAudio) > const Duration(seconds: 6)) {
      _restarting = true;
      log.w('No audio for 6 s — restarting microphone');
      _startMic().catchError((Object e) {
        log.e('Mic restart failed: $e');
      }).whenComplete(() => _restarting = false);
    }
    _sendStatus();
  }

  Future<void> _pause() async {
    if (_paused) return;
    _paused = true;
    _pausedAt = DateTime.now();
    await _stopMic();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(SoundIpc.pausedKey, true);
    await _updateServiceNotification();
    _sendStatus();
  }

  Future<void> _resume() async {
    _paused = false;
    _pausedAt = null;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(SoundIpc.pausedKey, false);
    try {
      await _startMic();
    } catch (e) {
      log.e('Mic resume failed: $e');
    }
    await _updateServiceNotification();
    _sendStatus();
  }

  @override
  void onReceiveData(Object data) {
    if (data is! Map) return;
    switch (data['cmd']) {
      case SoundIpc.cmdConfig:
        final cfg = data['config'];
        if (cfg is Map) _detector?.updateConfig(DetectorConfig.fromJson(cfg));
        _notify = data['notify'] as bool? ?? _notify;
        _vibrate = data['vibrate'] as bool? ?? _vibrate;
      case SoundIpc.cmdPause:
        unawaited(_pause());
      case SoundIpc.cmdResume:
        unawaited(_resume());
      case SoundIpc.cmdPing:
        _sendStatus();
    }
  }

  @override
  void onNotificationButtonPressed(String id) {
    if (id == 'stop') {
      FlutterForegroundTask.sendDataToMain({'type': SoundIpc.msgStatus, 'state': 'stopped'});
      unawaited(FlutterForegroundTask.stopService());
    }
  }

  @override
  void onNotificationPressed() {
    FlutterForegroundTask.launchApp('/sound');
  }

  @override
  Future<void> onDestroy(DateTime timestamp, bool isTimeout) async {
    log.i('Sound service stopping');
    await _stopMic();
    _interpreter?.close();
    _interpreter = null;
    await _db?.close();
    _db = null;
    FlutterForegroundTask.sendDataToMain({'type': SoundIpc.msgStatus, 'state': 'stopped'});
  }
}
