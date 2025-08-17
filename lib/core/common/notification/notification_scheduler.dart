import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:task_app/core/common/notification/daily_summury_job.dart';
import 'package:task_app/core/common/notification/notification_services.dart';
import 'package:task_app/core/data/models/task_model.dart';
import 'package:workmanager/workmanager.dart';

class NotificationScheduler {
  // Save/remove user id + start/stop background job

  static Future<void> enableForUser(
    String userId, {
    int hour = 20,
    int minute = 45,
  }) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('user_id', userId);
    // Ensure dispatcher is registered (call Workmanager().initialize(...) once in main)
    // Schedule daily work starting at next HH:MM
    final now = DateTime.now();
    DateTime target = DateTime(now.year, now.month, now.day, hour, minute);
    if (target.isBefore(now)) target = target.add(const Duration(days: 1));
    final initialDelay = target.difference(now);

    await Workmanager().registerPeriodicTask(
      kDailyTaskUniqueName,
      kDailyTaskName,
      frequency: const Duration(hours: 24),
      initialDelay: initialDelay,
      existingWorkPolicy: ExistingWorkPolicy.replace,
      constraints: Constraints(networkType: NetworkType.connected),
      backoffPolicy: BackoffPolicy.linear,
      backoffPolicyDelay: const Duration(minutes: 15),
    );
  }

  static Future<void> notifyOnceNowForUser(String userId) async {
    await NotificationService.I.init(); // ensure permission/channel ready

    // Fetch minimal data for this user (swap with your TaskActions if you prefer)
    final rows = await Supabase.instance.client
        .from('tasks')
        .select('due_date,status')
        .eq('user_id', userId);

    final tasks =
        (rows as List).map((r) {
          final due = DateTime.parse(r['due_date'] as String);
          final s = (r['status'] as String).toLowerCase();
          final status = switch (s) {
            'completed' => TaskStatus.completed,
            'in_progress' => TaskStatus.inProgress,
            _ => TaskStatus.todo,
          };
          return TaskLite(due, status);
        }).toList();

    final c = computeCounts(tasks, DateTime.now());
    final body = buildBody(
      pending: c.pending,
      overdue: c.overdue,
      inProgress: c.inProgress,
    );

    // Skip if all are zero (same UX rule as daily job)
    if (body == null) return;

    await NotificationService.I.showNow(title: 'Today’s tasks', body: body);
  }

  static Future<void> scheduleOneOffIn(Duration delay) async {
    await Workmanager().registerOneOffTask(
      'debug-once-daily-summary',
      // any name is fine; our dispatcher above doesn’t filter by name
      'daily_task_summary',
      initialDelay: delay,
      existingWorkPolicy: ExistingWorkPolicy.replace,
      constraints: Constraints(networkType: NetworkType.connected),
      backoffPolicy: BackoffPolicy.linear,
      backoffPolicyDelay: const Duration(minutes: 1),
    );
  }

  static Future<void> disable() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('user_id');
    await Workmanager().cancelByUniqueName(kDailyTaskUniqueName);
  }
}
