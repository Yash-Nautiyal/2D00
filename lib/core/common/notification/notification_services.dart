import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:timezone/timezone.dart' as tz;
import 'package:timezone/data/latest.dart' as tzdata;

class NotificationService {
  NotificationService._();
  static final NotificationService I = NotificationService._();

  final _plugin = FlutterLocalNotificationsPlugin();
  static const _chId = 'daily_summary';
  static const _chName = 'Daily Summary';

  Future<void> init() async {
    tzdata.initializeTimeZones();
    try {
      final name = await FlutterTimezone.getLocalTimezone();
      tz.setLocalLocation(tz.getLocation(name));
    } catch (_) {
      tz.setLocalLocation(tz.getLocation('UTC'));
    }

    const initSettings = InitializationSettings(
      android: AndroidInitializationSettings('@mipmap/ic_launcher'),
      iOS: DarwinInitializationSettings(
        requestAlertPermission: true,
        requestBadgePermission: true,
        requestSoundPermission: true,
      ),
    );

    // Initializes tap handling; on tap the OS opens your app’s main activity / app.
    await _plugin.initialize(
      initSettings,
      onDidReceiveNotificationResponse: (resp) {}, // no deep link for now
      onDidReceiveBackgroundNotificationResponse: notificationTapBackground,
    );

    final android =
        _plugin
            .resolvePlatformSpecificImplementation<
              AndroidFlutterLocalNotificationsPlugin
            >();
    await android?.requestNotificationsPermission();
    await android?.createNotificationChannel(
      const AndroidNotificationChannel(
        _chId,
        _chName,
        description: 'Daily task summary',
        importance: Importance.max,
      ),
    );
  }

  Future<void> showNow({required String title, required String body}) async {
    final details = NotificationDetails(
      android: AndroidNotificationDetails(
        _chId,
        _chName,
        importance: Importance.max,
        priority: Priority.high,
        icon: '@mipmap/ic_launcher',
      ),
      iOS: const DarwinNotificationDetails(),
    );
    await _plugin.show(30001, title, body, details);
  }
}

// Required by flutter_local_notifications for Android background tap callback.
@pragma('vm:entry-point')
void notificationTapBackground(NotificationResponse resp) {
  // Nothing needed; tapping opens the app automatically.
}
