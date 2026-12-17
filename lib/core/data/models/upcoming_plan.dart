import 'package:task_app/core/data/models/task_model.dart';

/// Which tasks Upcoming shows. Empty sets mean "any".
class UpcomingFilter {
  final Set<TaskPriority> priorities;
  final Set<String> tags;

  const UpcomingFilter({this.priorities = const {}, this.tags = const {}});

  int get count => priorities.length + tags.length;

  bool matches(Task t) =>
      (priorities.isEmpty || priorities.contains(t.priority)) &&
      (tags.isEmpty || t.tags.any(tags.contains));
}

/// One calendar day in Upcoming: its open tasks and the ones already done.
class UpcomingDay {
  final DateTime date; // midnight
  final List<Task> open;
  final List<Task> done;

  const UpcomingDay({
    required this.date,
    required this.open,
    required this.done,
  });
}

/// Dot on a strip day (and its edge bubble): open tasks, or overdue ones.
enum DayMark { tasks, overdue }
