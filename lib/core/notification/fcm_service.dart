import 'dart:async';
import 'dart:io';

import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// Background handler must be a top-level function.
@pragma('vm:entry-point')
Future<void> firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  // Ensure Firebase is initialized in background isolates
  try {
    await Firebase.initializeApp();
  } catch (_) {}
  // You could schedule a local notification here for data-only messages if needed.
}

class FCMService {
  FCMService._();
  static final FCMService instance = FCMService._();

  final _messaging = FirebaseMessaging.instance;
  final _local = FlutterLocalNotificationsPlugin();
  static const _channel = AndroidNotificationChannel(
    'high_importance_channel',
    'High Importance Notifications',
    description: 'For critical alerts',
    importance: Importance.max,
  );

  StreamSubscription<String>? _tokenSub;

  Future<void> init() async {
    // Register background handler
    FirebaseMessaging.onBackgroundMessage(firebaseMessagingBackgroundHandler);

    // Ask notification permission (Android 13+ and iOS)
    await _ensurePermission();

    // Create channel (Android 8+)
    await _local.initialize(
      const InitializationSettings(
        android: AndroidInitializationSettings('@mipmap/ic_launcher'),
        iOS: DarwinInitializationSettings(),
      ),
    );
    await _local
        .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin
        >()
        ?.createNotificationChannel(_channel);

    // Foreground notifications: show using local notifications
    FirebaseMessaging.onMessage.listen((RemoteMessage m) async {
      final n = m.notification;
      if (n != null) {
        await _local.show(
          n.hashCode,
          n.title,
          n.body,
          const NotificationDetails(
            android: AndroidNotificationDetails(
              'high_importance_channel',
              'High Importance Notifications',
              channelDescription: 'For critical alerts',
              importance: Importance.max,
              priority: Priority.max,
            ),
            iOS: DarwinNotificationDetails(),
          ),
        );
      }
    });

    // Save token initially and on refresh
    await syncTokenWithSupabase();
    _tokenSub = _messaging.onTokenRefresh.listen((t) {
      _saveToken(t);
    });
  }

  Future<void> dispose() async {
    await _tokenSub?.cancel();
  }

  Future<void> _ensurePermission() async {
    if (Platform.isAndroid) {
      // Android 13+
      final status = await Permission.notification.status;
      if (status.isDenied || status.isPermanentlyDenied) {
        await Permission.notification.request();
      }
    } else if (Platform.isIOS) {
      await _messaging.requestPermission(alert: true, badge: true, sound: true);
    }
  }

  Future<void> syncTokenWithSupabase() async {
    try {
      final token = await _messaging.getToken();
      if (token != null) {
        await _saveToken(token);
      }
    } catch (e, st) {
      if (kDebugMode) {
        print('FCM syncTokenWithSupabase error: $e\n$st');
      }
    }
  }

  Future<void> _saveToken(String token) async {
    final userId = Supabase.instance.client.auth.currentUser?.id;
    if (userId == null) return; // saved again after login (AuthBloc)
    try {
      // Same keys and defaults as SettingsCubit; the 08:00 digest reads this flag.
      final p = await SharedPreferences.getInstance();
      final daily =
          (p.getBool('notifications') ?? true) &&
          (p.getBool('daily_summary') ?? false);
      // The RPC also moves a token another user left on this phone to this user.
      await Supabase.instance.client.rpc(
        'register_device_token',
        params: {'p_token': token, 'p_daily_summary': daily},
      );
    } catch (e, st) {
      if (kDebugMode) {
        print('Failed to register FCM token: $e\n$st');
      }
    }
  }

  /// Call on logout if you want to remove the device token mapping.
  Future<void> removeCurrentTokenMapping() async {
    try {
      final token = await _messaging.getToken();
      if (token != null) {
        await Supabase.instance.client
            .from('user_device_tokens')
            .delete()
            .eq('fcm_token', token);
      }
    } catch (e) {
      if (kDebugMode) print('Failed to delete token mapping: $e');
    }
  }
}
