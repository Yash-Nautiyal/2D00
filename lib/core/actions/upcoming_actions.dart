import 'package:task_app/core/core.dart';

DateTime dateOnly(DateTime d) => DateTime(d.year, d.month, d.day);

/// The tasks due on [day] that pass [filter], split into open and done.
UpcomingDay planDay(List<Task> tasks, DateTime day, UpcomingFilter filter) {
  final list =
      tasks
          .where((t) => filter.matches(t) && dateOnly(t.dueDate) == day)
          .toList()
        ..sort((a, b) => a.dueDate.compareTo(b.dueDate));
  return UpcomingDay(
    date: day,
    open: list.where((t) => !isDone(t)).toList(),
    done: list.where(isDone).toList(),
  );
}

/// A dot for every day with open tasks; overdue wins over plain tasks.
Map<DateTime, DayMark> dayMarks(
  List<Task> tasks,
  DateTime now,
  UpcomingFilter filter,
) {
  final marks = <DateTime, DayMark>{};
  for (final t in tasks.where((t) => !isDone(t) && filter.matches(t))) {
    final day = dateOnly(t.dueDate);
    if (isLate(t, now)) {
      marks[day] = DayMark.overdue;
    } else {
      marks.putIfAbsent(day, () => DayMark.tasks);
    }
  }
  return marks;
}

/// First and last day of the strip: a year either side of today, stretched
/// to cover every task and the [selected] day.
(DateTime, DateTime) stripRange(
  List<Task> tasks,
  DateTime now,
  DateTime selected,
) {
  final today = dateOnly(now);
  var first = DateTime(today.year - 1, today.month, today.day);
  var last = DateTime(today.year + 1, today.month, today.day);
  for (final d in [selected, ...tasks.map((t) => dateOnly(t.dueDate))]) {
    if (d.isBefore(first)) first = d;
    if (d.isAfter(last)) last = d;
  }
  return (first, last);
}

/// What lies outside the visible days [first]..[last] on each side: null
/// when nothing, overdue wins over plain tasks.
({DayMark? before, DayMark? after}) edgeHints(
  Map<DateTime, DayMark> marks,
  DateTime first,
  DateTime last,
) {
  DayMark? strongest(Iterable<MapEntry<DateTime, DayMark>> side) =>
      side.isEmpty
          ? null
          : side.any((e) => e.value == DayMark.overdue)
          ? DayMark.overdue
          : DayMark.tasks;
  return (
    before: strongest(marks.entries.where((e) => e.key.isBefore(first))),
    after: strongest(marks.entries.where((e) => e.key.isAfter(last))),
  );
}

/// The closest marked day before [from] (or after it when [forward]).
DateTime? nearestMark(
  Map<DateTime, DayMark> marks,
  DateTime from, {
  required bool forward,
}) {
  final side = marks.keys.where(
    (d) => forward ? d.isAfter(from) : d.isBefore(from),
  );
  if (side.isEmpty) return null;
  return side.reduce(
    (a, b) => (forward ? a.isBefore(b) : a.isAfter(b)) ? a : b,
  );
}

/// "2 tasks", "1 overdue", "All done" or "Nothing planned".
String dayCount(UpcomingDay day, DateTime now) {
  final late = day.open.where((t) => isLate(t, now)).length;
  return switch (day.open.length) {
    0 when day.done.isEmpty => 'Nothing planned',
    0 => 'All done',
    final n when late == n => '$late overdue',
    1 => '1 task',
    final n => '$n tasks',
  };
}
