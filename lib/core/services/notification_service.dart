import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';

import '../../features/sound/engine/sound_categories.dart';
import '../utils/logger.dart';

/// Local notifications for sound alerts.
///
/// Alerts are posted as standard, high-importance, non-ongoing
/// notifications. That is exactly what Android forwards to paired
/// smartwatches (Wear OS, Galaxy Watch, Mi Band, Amazfit, Noise, boAt…),
/// so every alert also buzzes on the user's wrist.
///
/// Safe to use from both the UI isolate and the background service isolate.
class NotificationService {
  NotificationService._();
  static final NotificationService instance = NotificationService._();

  final FlutterLocalNotificationsPlugin _plugin = FlutterLocalNotificationsPlugin();
  bool _ready = false;

  static const criticalChannel = 'bw_sound_critical_v2';
  static const alertChannel = 'bw_sound_alert_v2';
  static const infoChannel = 'bw_sound_info_v2';

  static final Int64List _criticalPattern = Int64List.fromList([
    0,
    900,
    250,
    900,
    250,
    900,
    250,
    900,
  ]);
  static final Int64List _alertPattern = Int64List.fromList([0, 500, 200, 500, 200, 500]);
  static final Int64List _infoPattern = Int64List.fromList([0, 300, 150, 300]);

  Future<void> init() async {
    if (_ready) return;
    try {
      const android = AndroidInitializationSettings('@drawable/ic_stat_logo');
      await _plugin.initialize(
        const InitializationSettings(android: android),
        onDidReceiveNotificationResponse: (r) => log.d('Notification tapped: ${r.payload}'),
      );
      final impl =
          _plugin.resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>();
      await impl?.createNotificationChannel(
        AndroidNotificationChannel(
          criticalChannel,
          'Critical sound alerts',
          description: 'Fire alarms, sirens, glass breaking, screaming',
          importance: Importance.max,
          vibrationPattern: _criticalPattern,
          enableLights: true,
          ledColor: const Color(0xFFFF0000),
        ),
      );
      await impl?.createNotificationChannel(
        AndroidNotificationChannel(
          alertChannel,
          'Sound alerts',
          description: 'Doorbell, knocking, baby crying, phone ringing…',
          importance: Importance.high,
          vibrationPattern: _alertPattern,
          enableLights: true,
          ledColor: const Color(0xFFFFA726),
        ),
      );
      await impl?.createNotificationChannel(
        AndroidNotificationChannel(
          infoChannel,
          'Everyday sounds',
          description: 'Speech nearby, dog barking, water running…',
          importance: Importance.high,
          vibrationPattern: _infoPattern,
        ),
      );
      _ready = true;
    } catch (e, st) {
      log.e('Notification init failed', error: e, stackTrace: st);
    }
  }

  /// Asks for POST_NOTIFICATIONS (Android 13+). Returns true if allowed.
  Future<bool> requestPermission() async {
    final impl =
        _plugin.resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>();
    final granted = await impl?.requestNotificationsPermission();
    return granted ?? true;
  }

  Future<bool> areEnabled() async {
    final impl =
        _plugin.resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>();
    return await impl?.areNotificationsEnabled() ?? true;
  }

  /// Posts a sound alert. One notification slot per category, so a repeated
  /// sound replaces (and re-alerts) instead of flooding the shade.
  Future<void> showSoundAlert({
    required SoundCategory category,
    required String label,
    required double confidence,
    required DateTime time,
    bool silent = false,
  }) async {
    await init();
    final idx = SoundCategories.all.indexOf(category);
    final hh = time.hour.toString().padLeft(2, '0');
    final mm = time.minute.toString().padLeft(2, '0');
    final pct = (confidence * 100).round().clamp(1, 100);

    final (channel, channelName, pattern, importance) = switch (category.priority) {
      SoundPriority.critical => (
        criticalChannel,
        'Critical sound alerts',
        _criticalPattern,
        Importance.max,
      ),
      SoundPriority.high => (alertChannel, 'Sound alerts', _alertPattern, Importance.high),
      SoundPriority.normal => (infoChannel, 'Everyday sounds', _infoPattern, Importance.high),
    };

    final title =
        category.isCritical
            ? '${category.emoji} ${category.name.toUpperCase()}'
            : '${category.emoji} ${category.name}';
    final detail = label.toLowerCase() == category.name.toLowerCase() ? '' : ' ($label)';
    final body =
        category.isCritical
            ? 'Detected nearby$detail at $hh:$mm. Check your surroundings now.'
            : 'Heard nearby$detail at $hh:$mm · $pct% sure';

    final details = AndroidNotificationDetails(
      channel,
      channelName,
      importance: importance,
      priority: category.isCritical ? Priority.max : Priority.high,
      category:
          category.isCritical
              ? AndroidNotificationCategory.alarm
              : AndroidNotificationCategory.event,
      visibility: NotificationVisibility.public,
      vibrationPattern: pattern,
      enableVibration: !silent,
      silent: silent,
      ticker: '${category.name} detected',
      color: category.isCritical ? const Color(0xFFE53935) : const Color(0xFFFFA726),
      colorized: category.isCritical,
      fullScreenIntent: category.isCritical,
      autoCancel: true,
      onlyAlertOnce: false,
      styleInformation: BigTextStyleInformation(body),
      when: time.millisecondsSinceEpoch,
      showWhen: true,
    );

    try {
      await _plugin.show(
        2000 + (idx < 0 ? 99 : idx),
        title,
        body,
        NotificationDetails(android: details),
        payload: 'sound:${category.id}',
      );
    } catch (e, st) {
      log.e('Failed to post sound alert', error: e, stackTrace: st);
    }
  }

  /// Sends a sample alert so the user can confirm their watch receives it.
  Future<void> showTestAlert() => showSoundAlert(
    category: SoundCategories.byId('doorbell')!,
    label: 'Test alert from Beyond Words',
    confidence: 1,
    time: DateTime.now(),
  );
}
