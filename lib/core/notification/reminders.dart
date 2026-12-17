import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:task_app/core/data/local/task_store.dart';
import 'package:task_app/core/data/models/task_model.dart';
import 'package:timezone/timezone.dart' as tz;

const _before = {
  'At due': Duration.zero,
  '15 min': Duration(minutes: 15),
  '1 hour': Duration(hours: 1),
  '1 day': Duration(days: 1),
};

/// iOS keeps at most 64 pending notifications per app; leave room.
const maxReminders = 60;

/// When each open task should remind, nearest first. 'None', done and past
/// reminders are left out.
List<(Task, DateTime)> planReminders(List<Task> tasks, DateTime now) {
  final plan = [
    for (final t in tasks)
      if (t.completedAt == null && _before[t.remind] != null)
        (t, t.dueDate.subtract(_before[t.remind]!)),
  ]..removeWhere((p) => !p.$2.isAfter(now));
  plan.sort((a, b) => a.$2.compareTo(b.$2));
  return plan.take(maxReminders).toList();
}

/// Schedules task reminders with the phone's own notifications, so they fire
/// offline and with the app closed. Re-plans after every change to the store.
class Reminders {
  Reminders._();
  static final instance = Reminders._();

  final _plugin = FlutterLocalNotificationsPlugin();
  StreamSubscription<void>? _sub;
  String? _userId;

  void start(String userId) {
    if (_userId == userId) return;
    _userId = userId;
    _sub?.cancel();
    _sub = TaskStore.instance.changes.listen((_) => refresh());
    refresh();
  }

  /// Re-plans from the saved list; also after the notifications setting changes.
  Future<void> refresh() async {
    try {
      final tasks = await TaskStore.instance.loadAll(_userId ?? '');
      final on =
          (await SharedPreferences.getInstance()).getBool('notifications') ??
          true;
      await _plugin.cancelAllPendingNotifications();
      if (tasks == null || !on) return; // signed out or turned off
      final android =
          _plugin
              .resolvePlatformSpecificImplementation<
                AndroidFlutterLocalNotificationsPlugin
              >();
      final exact = await android?.canScheduleExactNotifications() ?? true;
      for (final (t, at) in planReminders(tasks, DateTime.now())) {
        await _plugin.zonedSchedule(
          t.id.hashCode & 0x7fffffff,
          t.title,
          t.remind == 'At due' ? 'Due now' : 'Due in ${t.remind}',
          // An absolute instant, so a time zone change needs no re-plan.
          tz.TZDateTime.from(at, tz.UTC),
          const NotificationDetails(
            android: AndroidNotificationDetails(
              'high_importance_channel',
              'High Importance Notifications',
              importance: Importance.max,
              priority: Priority.max,
            ),
            iOS: DarwinNotificationDetails(),
          ),
          androidScheduleMode:
              exact
                  ? AndroidScheduleMode.exactAllowWhileIdle
                  : AndroidScheduleMode.inexactAllowWhileIdle,
          payload: t.id,
        );
      }
    } catch (e) {
      debugPrint('Reminders not scheduled: $e'); // never break the task list
    }
  }
}
