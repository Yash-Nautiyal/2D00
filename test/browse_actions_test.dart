import 'package:flutter_test/flutter_test.dart';
import 'package:task_app/core/core.dart';

void main() {
  final now = DateTime(2026, 11, 25, 13);
  Task t(
    String id,
    DateTime due, {
    bool done = false,
    DateTime? finished,
    TaskPriority p = TaskPriority.medium,
    List<String> tags = const [],
    String note = '',
  }) => Task(
    id: id,
    title: id,
    description: note,
    dueDate: due,
    completedAt: finished ?? (done ? due : null),
    priority: p,
    tags: tags,
  );

  final tasks = [
    t('Late call', DateTime(2026, 11, 24, 9), tags: ['home']),
    t(
      'Big report',
      DateTime(2026, 11, 26, 9),
      p: TaskPriority.high,
      tags: ['work'],
    ),
    t(
      'Groceries',
      DateTime(2026, 11, 25, 18),
      note: 'milk and eggs',
      tags: ['home'],
    ),
    t('Old done', DateTime(2026, 11, 20), done: true, tags: ['work']),
    t(
      'Done today',
      DateTime(2026, 11, 22),
      done: true,
      finished: DateTime(2026, 11, 25, 8),
    ),
  ];
  List<String> ids(List<Task> l) => l.map((x) => x.id).toList();

  test('smart lists split by state', () {
    expect(ids(smartList(tasks, SmartList.overdue, now)), ['Late call']);
    expect(ids(smartList(tasks, SmartList.high, now)), ['Big report']);
    expect(smartList(tasks, SmartList.open, now).length, 3);
    expect(smartList(tasks, SmartList.done, now).length, 2);
  });

  test('sort keeps done last and orders the rest', () {
    expect(ids(sortTasks(tasks, BrowseSort.date)).take(3), [
      'Late call',
      'Groceries',
      'Big report',
    ]);
    expect(ids(sortTasks(tasks, BrowseSort.priority)).first, 'Big report');
    expect(ids(sortTasks(tasks, BrowseSort.title)).take(3), [
      'Big report',
      'Groceries',
      'Late call',
    ]);
    expect(sortTasks(tasks, BrowseSort.title).skip(3).every(isDone), true);
  });

  test('tag counts only count open tasks, busiest first', () {
    expect(tagCounts(tasks), [('home', 2), ('work', 1)]);
    expect(tagCounts(const []), isEmpty);
  });

  test('search matches title, note and tags; # means tags only', () {
    expect(ids(searchTasks(tasks, 'MILK')), ['Groceries']);
    expect(ids(searchTasks(tasks, 'work')), ['Big report', 'Old done']);
    expect(ids(searchTasks(tasks, '#hom')), ['Late call', 'Groceries']);
    expect(searchTasks(tasks, '#report'), isEmpty);
    expect(searchTasks(tasks, '  '), isEmpty);
    expect(searchTasks(tasks, '#'), isEmpty);
  });

  test('done week and days use finish time, falling back to due', () {
    expect(weekDone(tasks, now), [0, 1, 0, 0, 0, 0, 1]); // 19..25 Nov
    final days = doneByDay(tasks);
    expect(days.map((d) => d.$1), [
      DateTime(2026, 11, 25),
      DateTime(2026, 11, 20),
    ]);
  });

  test('recent searches: newest first, no repeats, max 5', () {
    var r = <String>[];
    for (final q in ['a', 'b', 'A', ' ', 'c', 'd', 'e', 'f']) {
      r = addRecent(r, q);
    }
    expect(r, ['f', 'e', 'd', 'c', 'A']);
  });
}
