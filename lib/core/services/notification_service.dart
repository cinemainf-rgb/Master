import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'db_service.dart';

class NotificationService {
  static final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();

  static Future<void> init() async {
    const android = AndroidInitializationSettings('@mipmap/ic_launcher');
    const ios = DarwinInitializationSettings();
    const settings = InitializationSettings(android: android, iOS: ios);
    try {
      await _plugin.initialize(settings);
    } catch (_) {}
  }

  static Future<void> checkAndNotify() async {
    try {
      final alerts = DbService.getAlerts();
      if (alerts.isEmpty) return;

      final sp = await SharedPreferences.getInstance();
      final lastCount = sp.getInt('last_alert_count') ?? 0;

      if (alerts.length != lastCount) {
        await sp.setInt('last_alert_count', alerts.length);
      }

      if (alerts.isNotEmpty) {
        const details = NotificationDetails(
          android: AndroidNotificationDetails(
            'fazlaka_alerts',
            'Fazlaka Alerts',
            channelDescription: 'Fazlaka Master Alerts',
            importance: Importance.high,
            priority: Priority.high,
          ),
        );
        await _plugin.show(
          0,
          'تنبيهات فزلكة',
          '${alerts.length} تنبيه جديد في البرنامج',
          details,
        );
      }
    } catch (_) {}
  }
}
