import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:vibration/vibration.dart';

import '../../../core/utils/logger.dart';

part 'alert_service.g.dart';

/// Service handles alerts (Vibration, Push Notification, visual indicators).
class AlertService {
  AlertService() {
    _initNotifications();
  }

  final FlutterLocalNotificationsPlugin _notificationsPlugin =
      FlutterLocalNotificationsPlugin();

  Future<void> _initNotifications() async {
    const androidInit = AndroidInitializationSettings('@mipmap/ic_launcher');
    const initSettings = InitializationSettings(android: androidInit);
    await _notificationsPlugin.initialize(
      initSettings,
      onDidReceiveNotificationResponse: (details) {
        log.d('Notification tapped: ${details.payload}');
      },
    );
  }

  /// Triggers standard vibration pattern for warnings.
  Future<void> triggerVibration(String soundLabel) async {
    final hasVibrator = await Vibration.hasVibrator();
    if (hasVibrator != true) return;

    log.d('Triggering vibration alert for sound: $soundLabel');
    if (soundLabel.toLowerCase().contains('fire') ||
        soundLabel.toLowerCase().contains('alarm') ||
        soundLabel.toLowerCase().contains('siren')) {
      // Emergency: long repeated vibrations
      await Vibration.vibrate(pattern: [0, 1000, 500, 1000, 500, 1000]);
    } else {
      // Normal: double short pulses
      await Vibration.vibrate(pattern: [0, 300, 150, 300]);
    }
  }

  /// Pushes a system tray notification alert.
  Future<void> pushNotification(String title, String body) async {
    try {
      log.d('Pushing local alert notification: $title - $body');
      
      const androidDetails = AndroidNotificationDetails(
        'sound_alerts_channel',
        'Sound Awareness Alerts',
        channelDescription: 'Alert notifications for environmental sound awareness.',
        importance: Importance.max,
        priority: Priority.high,
      );

      const generalNotificationDetails =
          NotificationDetails(android: androidDetails);

      await _notificationsPlugin.show(
        DateTime.now().millisecond % 100000,
        title,
        body,
        generalNotificationDetails,
        payload: title,
      );
    } catch (e) {
      log.e('Failed to push notification', error: e);
    }
  }
}

@Riverpod(keepAlive: true)
AlertService alertService(AlertServiceRef ref) {
  return AlertService();
}
