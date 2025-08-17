import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:task_app/core/actions/task_actions.dart';
import 'package:task_app/core/common/notification/notification_services.dart';
import 'package:task_app/core/data/models/task_model.dart';
import 'package:workmanager/workmanager.dart';
import 'package:shared_preferences/shared_preferences.dart';

// Match these to your app's statuses
class TaskLite {
  final DateTime dueDate;
  final TaskStatus status;
  TaskLite(this.dueDate, this.status);
}

({int pending, int overdue, int inProgress}) computeCounts(
  List<TaskLite> tasks,
  DateTime now,
) {
  final today = DateTime(now.year, now.month, now.day);
  int pending = 0, overdue = 0, inProg = 0;

  for (final t in tasks) {
    if (t.status == TaskStatus.completed) continue;
    pending++;
    final d = DateTime(t.dueDate.year, t.dueDate.month, t.dueDate.day);
    if (d.isBefore(today)) overdue++;
    if (t.status == TaskStatus.inProgress) inProg++;
  }
  return (pending: pending, overdue: overdue, inProgress: inProg);
}

String? buildBody({
  required int pending,
  required int overdue,
  required int inProgress,
}) {
  final parts = <String>[];
  if (pending > 0) parts.add('$pending left');
  if (overdue > 0) parts.add('$overdue overdue');
  if (inProgress > 0) parts.add('$inProgress in progress');
  if (parts.isEmpty) return null; // => skip notification
  return parts.join(' · ');
}


// -----------------------------------------------------------------------

const String kDailyTaskUniqueName = 'unique-daily-summary';
const String kDailyTaskName = 'daily_task_summary';

@pragma('vm:entry-point')
void callbackDispatcher() {
  Workmanager().executeTask((task, input) async {
    // 1) Ensure notifications are ready
    await NotificationService.I.init();

    // 2) Ensure Supabase is initialized in THIS isolate
    await dotenv.load(fileName: ".env");
    if (Supabase.instance.client == null) {
      await Supabase.initialize(
        url: dotenv.env['SUPABASE_URL'] ?? '',
        anonKey: dotenv.env['SUPABASE_ANON_KEY'] ?? '',
      );
    }

    // 3) (Optional) quick logs to verify it runs
    // print('Workmanager task: $task');

    // 4) Guard on user id (so signed-out users don’t notify)
    final prefs = await SharedPreferences.getInstance();
    final userId = prefs.getString('user_id');
    if (userId == null) return true;

    // 5) Fetch + compute + show
    final rows = await fetchUserTasks(userId);

    final tasks =
        (rows as List).map((r) {
          final due = DateTime.parse(r['due_date'] as String);
          final s = (r['status'] as String).toLowerCase();
          final status =
              s == 'completed'
                  ? TaskStatus.completed
                  : s == 'in_progress'
                  ? TaskStatus.inProgress
                  : TaskStatus.todo;
          return TaskLite(due, status);
        }).toList();

    final c = computeCounts(tasks, DateTime.now());
    final body = buildBody(
      pending: c.pending,
      overdue: c.overdue,
      inProgress: c.inProgress,
    );
    if (body != null) {
      await NotificationService.I.showNow(title: 'Today’s tasks', body: body);
    }

    return true;
  });
}
