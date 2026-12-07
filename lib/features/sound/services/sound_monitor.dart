import 'dart:async';
import 'dart:ui' show Color;
import 'dart:io';

import 'package:drift/drift.dart' show TableUpdate;
import 'package:flutter/services.dart';
import 'package:flutter_foreground_task/flutter_foreground_task.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path_provider/path_provider.dart';
import 'package:permission_handler/permission_handler.dart';

import '../../../core/database/database_provider.dart';
import '../../../core/services/notification_service.dart';
import '../../../core/utils/logger.dart';
import '../../settings/providers/settings_providers.dart';
import '../background/sound_task_handler.dart';
import '../engine/sound_categories.dart';
import '../engine/sound_detector.dart';

enum SoundMonitorStatus { stopped, starting, listening, paused, error }

/// A detection received from the background service.
class SoundEvent {
  const SoundEvent({
    required this.category,
    required this.label,
    required this.confidence,
    required this.time,
  });

  final SoundCategory category;
  final String label;
  final double confidence;
  final DateTime time;
}

class SoundMonitorState {
  const SoundMonitorState({
    this.status = SoundMonitorStatus.stopped,
    this.dbfs = -120,
    this.topSounds = const [],
    this.recent = const [],
    this.alertCount = 0,
    this.error,
    this.startedAt,
    this.lastAlert,
  });

  final SoundMonitorStatus status;
  final double dbfs;
  final List<MapEntry<String, double>> topSounds;
  final List<SoundEvent> recent;
  final int alertCount;
  final String? error;
  final DateTime? startedAt;

  /// Most recent alert, consumed by the global flash overlay.
  final SoundEvent? lastAlert;

  bool get isActive =>
      status == SoundMonitorStatus.listening ||
      status == SoundMonitorStatus.paused ||
      status == SoundMonitorStatus.starting;

  SoundMonitorState copyWith({
    SoundMonitorStatus? status,
    double? dbfs,
    List<MapEntry<String, double>>? topSounds,
    List<SoundEvent>? recent,
    int? alertCount,
    String? error,
    bool clearError = false,
    DateTime? startedAt,
    SoundEvent? lastAlert,
  }) {
    return SoundMonitorState(
      status: status ?? this.status,
      dbfs: dbfs ?? this.dbfs,
      topSounds: topSounds ?? this.topSounds,
      recent: recent ?? this.recent,
      alertCount: alertCount ?? this.alertCount,
      error: clearError ? null : (error ?? this.error),
      startedAt: startedAt ?? this.startedAt,
      lastAlert: lastAlert ?? this.lastAlert,
    );
  }
}

/// Result of trying to start monitoring, for UI messaging.
enum StartResult { started, micDenied, failed }

final soundMonitorProvider = NotifierProvider<SoundMonitor, SoundMonitorState>(SoundMonitor.new);

/// Controls the background sound-awareness service from the UI isolate.
class SoundMonitor extends Notifier<SoundMonitorState> {
  bool _callbackRegistered = false;
  bool _pausedForSpeech = false;

  @override
  SoundMonitorState build() {
    _initForegroundTask();
    if (!_callbackRegistered) {
      FlutterForegroundTask.addTaskDataCallback(_onData);
      _callbackRegistered = true;
    }
    ref.onDispose(() => FlutterForegroundTask.removeTaskDataCallback(_onData));

    // Push setting changes to the running service.
    ref.listen<AppSettings>(settingsProvider, (prev, next) {
      if (prev == null) return;
      final changed =
          prev.soundSensitivity != next.soundSensitivity ||
          prev.soundCooldownSec != next.soundCooldownSec ||
          prev.soundNotify != next.soundNotify ||
          prev.soundVibrate != next.soundVibrate ||
          prev.soundDisabledCategories != next.soundDisabledCategories;
      if (changed) _pushConfig(next);
    });

    // Re-attach to a service that survived an app restart.
    Future.microtask(() async {
      if (await FlutterForegroundTask.isRunningService) {
        state = state.copyWith(status: SoundMonitorStatus.listening, startedAt: DateTime.now());
        FlutterForegroundTask.sendDataToTask({'cmd': SoundIpc.cmdPing});
        _pushConfig(ref.read(settingsProvider));
      } else if (ref.read(settingsProvider).soundAutoStart) {
        final mic = await Permission.microphone.status;
        if (mic.isGranted) await start();
      }
    });
    return const SoundMonitorState();
  }

  void _initForegroundTask() {
    FlutterForegroundTask.init(
      androidNotificationOptions: AndroidNotificationOptions(
        channelId: 'bw_sound_service',
        channelName: 'Sound monitoring service',
        channelDescription: 'Shows while Beyond Words listens for important sounds',
        channelImportance: NotificationChannelImportance.LOW,
        priority: NotificationPriority.LOW,
        onlyAlertOnce: true,
      ),
      iosNotificationOptions: const IOSNotificationOptions(showNotification: false),
      foregroundTaskOptions: ForegroundTaskOptions(
        eventAction: ForegroundTaskEventAction.repeat(5000),
        allowWakeLock: true,
        allowAutoRestart: true,
        autoRunOnBoot: false,
      ),
    );
  }

  void _pushConfig(AppSettings s) {
    FlutterForegroundTask.sendDataToTask({
      'cmd': SoundIpc.cmdConfig,
      'config':
          DetectorConfig(
            sensitivity: s.soundSensitivity,
            disabledCategories: s.soundDisabledCategories,
            cooldownSec: s.soundCooldownSec,
          ).toJson(),
      'notify': s.soundNotify,
      'vibrate': s.soundVibrate,
    });
  }

  void _onData(Object data) {
    if (data is! Map) return;
    switch (data['type']) {
      case SoundIpc.msgLevel:
        final top =
            (data['top'] as List<dynamic>? ?? const []).map((e) {
              final l = e as List<dynamic>;
              return MapEntry(l[0] as String, (l[1] as num).toDouble());
            }).toList();
        state = state.copyWith(dbfs: (data['db'] as num?)?.toDouble() ?? -120, topSounds: top);
      case SoundIpc.msgEvent:
        final cat = SoundCategories.byId(data['cat'] as String? ?? '');
        if (cat == null) return;
        final event = SoundEvent(
          category: cat,
          label: data['label'] as String? ?? cat.name,
          confidence: (data['conf'] as num?)?.toDouble() ?? 0,
          time: DateTime.fromMillisecondsSinceEpoch(
            (data['t'] as num?)?.toInt() ?? DateTime.now().millisecondsSinceEpoch,
          ),
        );
        state = state.copyWith(
          recent: [event, ...state.recent].take(30).toList(),
          alertCount: state.alertCount + 1,
          lastAlert: event,
        );
        // The service wrote to the DB through its own connection; refresh ours.
        final db = ref.read(appDatabaseProvider);
        db.notifyUpdates({TableUpdate.onTable(db.detectedSounds)});
      case SoundIpc.msgStatus:
        final s = switch (data['state']) {
          'listening' => SoundMonitorStatus.listening,
          'paused' => SoundMonitorStatus.paused,
          'starting' => SoundMonitorStatus.starting,
          _ => SoundMonitorStatus.stopped,
        };
        state = state.copyWith(status: s, clearError: true);
      case SoundIpc.msgError:
        state = state.copyWith(
          status: SoundMonitorStatus.error,
          error: data['message'] as String? ?? 'Unknown error',
        );
    }
  }

  /// Copies the bundled YAMNet model to app storage so the service isolate
  /// can open it by file path.
  Future<void> _installModel() async {
    final dir = await getApplicationSupportDirectory();
    final model = File('${dir.path}/yamnet.tflite');
    final labels = File('${dir.path}/yamnet_class_map.csv');
    final modelData = await rootBundle.load('assets/models/yamnet/yamnet.tflite');
    if (!model.existsSync() || model.lengthSync() != modelData.lengthInBytes) {
      await model.writeAsBytes(modelData.buffer.asUint8List(), flush: true);
    }
    if (!labels.existsSync()) {
      final csv = await rootBundle.loadString('assets/models/yamnet/yamnet_class_map.csv');
      await labels.writeAsString(csv, flush: true);
    }
    final prefs = ref.read(sharedPrefsProvider);
    await prefs.setString(SoundIpc.modelPathKey, model.path);
    await prefs.setString(SoundIpc.labelsPathKey, labels.path);
  }

  Future<StartResult> start() async {
    if (state.isActive && await FlutterForegroundTask.isRunningService) {
      return StartResult.started;
    }
    state = state.copyWith(status: SoundMonitorStatus.starting, clearError: true);
    try {
      final mic = await Permission.microphone.request();
      if (!mic.isGranted) {
        state = state.copyWith(status: SoundMonitorStatus.stopped);
        return StartResult.micDenied;
      }
      await NotificationService.instance.requestPermission();
      await _installModel();

      final prefs = ref.read(sharedPrefsProvider);
      await prefs.setBool(SoundIpc.pausedKey, _pausedForSpeech);

      final result = await FlutterForegroundTask.startService(
        serviceId: 4242,
        serviceTypes: [ForegroundServiceTypes.microphone],
        notificationTitle: 'Sound awareness is listening',
        notificationText: 'You will be alerted on your phone and watch',
        notificationButtons: const [NotificationButton(id: 'stop', text: 'Stop')],
        notificationInitialRoute: '/sound',
        notificationIcon: const NotificationIcon(
          metaDataName: 'com.beyondwords.service.NOTIFICATION_ICON',
          backgroundColor: Color(0xFF6A5CF0),
        ),
        callback: soundTaskCallback,
      );
      if (result is ServiceRequestFailure) {
        throw Exception(result.error.toString());
      }
      state = state.copyWith(
        status: SoundMonitorStatus.listening,
        startedAt: DateTime.now(),
        alertCount: 0,
      );
      _pushConfig(ref.read(settingsProvider));
      return StartResult.started;
    } catch (e, st) {
      log.e('Could not start sound monitoring', error: e, stackTrace: st);
      state = state.copyWith(status: SoundMonitorStatus.error, error: e.toString());
      return StartResult.failed;
    }
  }

  Future<void> stop() async {
    await FlutterForegroundTask.stopService();
    state = state.copyWith(status: SoundMonitorStatus.stopped, dbfs: -120, topSounds: []);
  }

  /// Releases the microphone while Live Translate is listening.
  Future<void> pauseForSpeech() async {
    _pausedForSpeech = true;
    if (await FlutterForegroundTask.isRunningService) {
      FlutterForegroundTask.sendDataToTask({'cmd': SoundIpc.cmdPause});
      state = state.copyWith(status: SoundMonitorStatus.paused);
    }
  }

  Future<void> resumeAfterSpeech() async {
    if (!_pausedForSpeech) return;
    _pausedForSpeech = false;
    await ref.read(sharedPrefsProvider).setBool(SoundIpc.pausedKey, false);
    if (await FlutterForegroundTask.isRunningService) {
      FlutterForegroundTask.sendDataToTask({'cmd': SoundIpc.cmdResume});
      state = state.copyWith(status: SoundMonitorStatus.listening);
    }
  }

  /// Opens the system dialog to exempt the app from battery optimisation,
  /// which keeps monitoring alive on aggressive OEM skins (MIUI, ColorOS…).
  Future<bool> requestBatteryExemption() =>
      FlutterForegroundTask.requestIgnoreBatteryOptimization();

  Future<bool> get isBatteryOptimizationIgnored =>
      FlutterForegroundTask.isIgnoringBatteryOptimizations;
}
