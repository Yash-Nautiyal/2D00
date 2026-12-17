import 'package:task_app/core/core.dart';

/// Second line of the detail time card: "6 PM · 2 days late",
/// "6 PM · in 2 h", "6 PM · done" or just "6 PM" for later days.
String dueLine(Task t, DateTime now) {
  final time = shortTime(t.dueDate);
  final when =
      isDone(t)
          ? 'done'
          : isLate(t, now)
          ? lateLabel(t.dueDate, now).toLowerCase()
          : isSameDay(t.dueDate, now)
          ? untilLabel(t.dueDate, now)
          : null;
  return when == null ? time : '$time · $when';
}

/// Snooze choices, soonest first. "This evening" only shows before 5 PM.
List<(String, DateTime)> snoozeOptions(DateTime now) {
  final today = DateTime(now.year, now.month, now.day);
  final monday = nextMonday(now);
  return [
    ('In 1 hour', now.add(const Duration(hours: 1))),
    if (now.hour < 17) ('This evening', today.add(const Duration(hours: 18))),
    ('Tomorrow morning', DateTime(now.year, now.month, now.day + 1, 9)),
    ('Next week', DateTime(monday.year, monday.month, monday.day, 9)),
  ];
}

/// "3 of 5"; empty when there are no subtasks.
String subtaskProgress(Task t) =>
    t.subtasks.isEmpty
        ? ''
        : '${t.subtasks.where((s) => s.isCompleted).length} of ${t.subtasks.length}';
