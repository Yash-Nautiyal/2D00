import 'package:uuid/uuid.dart';
import 'package:flutter/material.dart' show Color;
import 'package:task_app/core/core.dart';

bool isDone(Task t) => t.status == TaskStatus.completed;

bool isLate(Task t, DateTime now) => !isDone(t) && t.dueDate.isBefore(now);

TodayPlan planToday(List<Task> tasks, DateTime now) {
  final sorted = [...tasks]..sort((a, b) => a.dueDate.compareTo(b.dueDate));
  final tomorrow = DateTime(now.year, now.month, now.day + 1);
  final later = sorted.where(
    (t) => !isDone(t) && !t.dueDate.isBefore(tomorrow),
  );
  return TodayPlan(
    late: sorted.where((t) => isLate(t, now)).toList(),
    ahead:
        sorted
            .where(
              (t) =>
                  !isDone(t) &&
                  !t.dueDate.isBefore(now) &&
                  t.dueDate.isBefore(tomorrow),
            )
            .toList(),
    done:
        sorted
            .where(
              (t) => isDone(t) && isSameDay(t.completedAt ?? t.dueDate, now),
            )
            .toList(),
    nextUp:
        later.isEmpty
            ? const []
            : later
                .where((t) => isSameDay(t.dueDate, later.first.dueDate))
                .toList(),
    hasAnyTask: tasks.isNotEmpty,
  );
}

/// Rows for the hour rail: past items, the now line, then the rest of the day
/// with a free gap wherever 90+ minutes are empty.
List<TimelineEntry> buildTimeline(TodayPlan plan, DateTime now) {
  int byDue(Task a, Task b) => a.dueDate.compareTo(b.dueDate);
  final past = [
    ...plan.late,
    ...plan.done.where((t) => t.dueDate.isBefore(now)),
  ]..sort(byDue);
  final ahead = [
    ...plan.ahead,
    ...plan.done.where((t) => !t.dueDate.isBefore(now)),
  ]..sort(byDue);

  final entries = <TimelineEntry>[
    for (final t in past) TaskEntry(t),
    const NowEntry(),
  ];
  for (var i = 0; i < ahead.length; i++) {
    entries.add(TaskEntry(ahead[i]));
    final next = i + 1 < ahead.length ? ahead[i + 1] : null;
    if (next != null &&
        next.dueDate.difference(ahead[i].dueDate).inMinutes >= 90) {
      entries.add(FreeEntry(next.dueDate));
    }
  }
  if (plan.ahead.isEmpty) entries.add(const FreeEntry(null));
  return entries;
}

/// Label in the rail's time column: the time for today's tasks, else the day.
String railLabel(Task t, DateTime now) =>
    isSameDay(t.dueDate, now) ? shortTime(t.dueDate) : shortDate(t.dueDate);

Color priorityColor(TaskPriority p, TaskColors c) => switch (p) {
  TaskPriority.high => c.high,
  TaskPriority.medium => c.medium,
  TaskPriority.low => c.low,
};

/// A new open task.
Task newTask(String title, DateTime due) => Task(
  id: const Uuid().v4(),
  title: title,
  description: '',
  dueDate: due,
);

/// Today at [hour] o'clock, or tomorrow if that time has passed.
DateTime nextAt(int hour, DateTime now) {
  final today = DateTime(now.year, now.month, now.day, hour);
  return today.isAfter(now) ? today : today.add(const Duration(days: 1));
}

/// Same day as [day], same time as [due]; pushed to the next hour if that
/// time has already passed.
DateTime moveToDay(DateTime due, DateTime day, DateTime now) {
  final moved = DateTime(day.year, day.month, day.day, due.hour, due.minute);
  if (!moved.isBefore(now)) return moved;
  return DateTime(now.year, now.month, now.day, now.hour + 1);
}

/// [t] due at [due]. Late follows from the date, so nothing else changes.
Task moveTask(Task t, DateTime due, DateTime now) => t.copyWith(dueDate: due);
