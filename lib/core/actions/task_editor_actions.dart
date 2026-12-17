import 'package:task_app/core/core.dart';
import 'package:uuid/uuid.dart';

final _tag = RegExp(r'(?:^|\s)#([A-Za-z][\w-]*)');
final _time = RegExp(
  r'\b(?:at\s+)?(\d{1,2})(?::(\d{2}))?\s*(am|pm)\b',
  caseSensitive: false,
);
final _day = RegExp(
  r'\b(?:on\s+)?(today|tonight|tomorrow|next week|monday|tuesday|wednesday|thursday|friday|saturday|sunday)\b',
  caseSensitive: false,
);
const _weekdays = [
  'monday',
  'tuesday',
  'wednesday',
  'thursday',
  'friday',
  'saturday',
  'sunday',
];

/// Reads "Call mom tomorrow at 6pm #family" as title "Call mom", due
/// tomorrow 6 PM and tag "family". Tags need a letter first, so "PR #142"
/// stays in the title. With [dates] off only tags are taken out.
SmartText parseSmartText(String input, DateTime now, {bool dates = true}) {
  var text = input;
  final tags = [
    for (final m in _tag.allMatches(text)) m.group(1)!.toLowerCase(),
  ];
  text = text.replaceAll(_tag, ' ');

  DateTime? due;
  if (dates) {
    final t = _time.firstMatch(text);
    final d = _day.firstMatch(text);
    if (t != null) text = text.replaceRange(t.start, t.end, ' ');
    if (d != null) text = text.replaceFirst(_day, ' ');
    if (t != null || d != null) due = _dueFrom(d?.group(1), t, now);
  }

  return SmartText(
    title: text.replaceAll(RegExp(r'\s+'), ' ').trim(),
    due: due,
    tags: tags.toSet().toList(),
  );
}

DateTime? _dueFrom(String? day, RegExpMatch? time, DateTime now) {
  final today = DateTime(now.year, now.month, now.day);
  int? hour, minute;
  if (time != null) {
    final h = int.parse(time.group(1)!);
    if (h < 1 || h > 12) return null;
    final pm = time.group(3)!.toLowerCase() == 'pm';
    hour = h % 12 + (pm ? 12 : 0);
    minute = int.tryParse(time.group(2) ?? '') ?? 0;
    if (minute > 59) return null;
  }

  final DateTime date;
  switch (day?.toLowerCase()) {
    case null:
      // Time alone: today, or tomorrow if that time has gone.
      final at = today.add(Duration(hours: hour!, minutes: minute!));
      return at.isAfter(now) ? at : at.add(const Duration(days: 1));
    case 'today':
      if (hour == null) return defaultDue(now);
      date = today;
    case 'tonight':
      date = today;
      hour ??= 20;
    case 'tomorrow':
      date = today.add(const Duration(days: 1));
    case 'next week':
      date = nextMonday(now);
    case final name:
      final wd = _weekdays.indexOf(name) + 1;
      var ahead = (wd - now.weekday) % 7;
      if (ahead == 0) ahead = 7;
      date = today.add(Duration(days: ahead));
  }
  return DateTime(date.year, date.month, date.day, hour ?? 9, minute ?? 0);
}

/// A new task's starting time: the next whole hour.
DateTime defaultDue(DateTime now) =>
    DateTime(now.year, now.month, now.day, now.hour + 1);

/// Every tag used across [tasks], sorted, for suggestions.
List<String> allTags(List<Task> tasks) =>
    {for (final t in tasks) ...t.tags}.toList()..sort();

/// Builds the task the editor saves. Editing keeps the id, completion and each
/// subtask's id and tick; a new subtask gets a fresh id.
Task buildTask({
  Task? original,
  required String title,
  required String note,
  required DateTime due,
  required TaskPriority priority,
  required List<String> subtasks,
  required List<String> tags,
  required String remind,
  required DateTime now,
}) {
  final old = {for (final s in original?.subtasks ?? <SubTask>[]) s.title: s};
  final subs = [
    for (final title in subtasks
        .map((s) => s.trim())
        .where((s) => s.isNotEmpty))
      old[title] ?? SubTask(id: const Uuid().v4(), title: title),
  ];
  final base = (original ?? newTask(title, due)).copyWith(
    title: title,
    description: note.trim(),
    priority: priority,
    subtasks: subs,
    tags: tags,
    remind: remind,
  );
  return moveTask(base, due, now);
}
