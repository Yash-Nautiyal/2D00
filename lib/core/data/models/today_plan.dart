import 'package:task_app/core/data/models/task_model.dart';

/// Today's tasks split the way the Today screen shows them.
class TodayPlan {
  final List<Task> late; // not done, due before now (today or earlier days)
  final List<Task> ahead; // not done, due later today
  final List<Task> done; // completed today
  final List<Task> nextUp; // first later day that has open tasks
  final bool hasAnyTask;

  const TodayPlan({
    required this.late,
    required this.ahead,
    required this.done,
    required this.nextUp,
    required this.hasAnyTask,
  });

  int get total => late.length + ahead.length + done.length;
}

/// One row on the Today hour rail.
sealed class TimelineEntry {
  const TimelineEntry();
}

class TaskEntry extends TimelineEntry {
  final Task task;
  const TaskEntry(this.task);
}

class NowEntry extends TimelineEntry {
  const NowEntry();
}

/// A gap with nothing planned. [until] is null when the rest of the day is free.
class FreeEntry extends TimelineEntry {
  final DateTime? until;
  const FreeEntry(this.until);
}
