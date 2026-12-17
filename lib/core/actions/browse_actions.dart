import 'package:task_app/core/core.dart';

/// The tasks behind one smart list tile.
List<Task> smartList(List<Task> tasks, SmartList list, DateTime now) =>
    tasks
        .where(
          (t) => switch (list) {
            SmartList.overdue => isLate(t, now),
            SmartList.high => !isDone(t) && t.priority == TaskPriority.high,
            SmartList.open => !isDone(t),
            SmartList.done => isDone(t),
          },
        )
        .toList();

/// Open tasks first, then done; inside each, ordered by [sort].
List<Task> sortTasks(List<Task> tasks, BrowseSort sort) {
  int by(Task a, Task b) => switch (sort) {
    BrowseSort.date => a.dueDate.compareTo(b.dueDate),
    BrowseSort.priority =>
      b.priority.index.compareTo(a.priority.index) != 0
          ? b.priority.index.compareTo(a.priority.index)
          : a.dueDate.compareTo(b.dueDate),
    BrowseSort.title => a.title.toLowerCase().compareTo(b.title.toLowerCase()),
  };
  return [...tasks]..sort(
    (a, b) =>
        isDone(a) != isDone(b) ? (isDone(a) ? 1 : -1) : by(a, b),
  );
}

/// Every tag with how many open tasks use it; busiest first.
List<(String, int)> tagCounts(List<Task> tasks) {
  final counts = <String, int>{};
  for (final t in tasks) {
    for (final tag in t.tags) {
      counts[tag] = (counts[tag] ?? 0) + (isDone(t) ? 0 : 1);
    }
  }
  return [for (final e in counts.entries) (e.key, e.value)]..sort(
    (a, b) => b.$2 != a.$2 ? b.$2.compareTo(a.$2) : a.$1.compareTo(b.$1),
  );
}

/// Tasks whose title, note, tags or subtasks contain [query]. A leading #
/// searches tags only. Open first, then by date.
List<Task> searchTasks(List<Task> tasks, String query) {
  final q = query.trim().toLowerCase();
  if (q.isEmpty || q == '#') return const [];
  final tagOnly = q.startsWith('#');
  final word = tagOnly ? q.substring(1) : q;
  bool hit(String s) => s.toLowerCase().contains(word);
  return sortTasks(
    tasks
        .where(
          (t) =>
              t.tags.any(hit) ||
              (!tagOnly &&
                  (hit(t.title) ||
                      hit(t.description) ||
                      t.subtasks.any((s) => hit(s.title)))),
        )
        .toList(),
    BrowseSort.date,
  );
}

/// The day a task was finished (due day when the finish time is unknown).
DateTime doneDay(Task t) => dateOnly(t.completedAt ?? t.dueDate);

/// Tasks finished on each of the last 7 days, oldest first, ending today.
List<int> weekDone(List<Task> tasks, DateTime now) {
  final today = dateOnly(now);
  final days = [
    for (var i = 6; i >= 0; i--)
      DateTime(today.year, today.month, today.day - i),
  ];
  final done = tasks.where(isDone).map(doneDay).toList();
  return [for (final d in days) done.where((x) => x == d).length];
}

/// Finished tasks grouped by the day they were finished, newest day first.
List<(DateTime, List<Task>)> doneByDay(List<Task> tasks) {
  final groups = <DateTime, List<Task>>{};
  for (final t in tasks.where(isDone)) {
    groups.putIfAbsent(doneDay(t), () => []).add(t);
  }
  return [
    for (final d in groups.keys.toList()..sort((a, b) => b.compareTo(a)))
      (d, groups[d]!),
  ];
}

/// Puts [query] at the front of the recent searches, at most 5, no repeats.
List<String> addRecent(List<String> recent, String query) {
  final q = query.trim();
  if (q.isEmpty) return recent;
  return [q, ...recent.where((r) => r.toLowerCase() != q.toLowerCase())]
      .take(5)
      .toList();
}

/// Rail label for a list row: the time when due today, the date otherwise.
String browseLabel(Task t, DateTime now) =>
    isSameDay(t.dueDate, now) ? shortTime(t.dueDate) : shortDate(t.dueDate);
