import 'package:flutter_test/flutter_test.dart';
import 'package:task_app/core/actions/upcoming_actions.dart';
import 'package:task_app/core/data/models/task_model.dart';
import 'package:task_app/core/data/models/upcoming_plan.dart';

void main() {
  final now = DateTime(2026, 11, 25, 13);
  Task t(
    String id,
    DateTime due, {
    bool done = false,
    TaskPriority p = TaskPriority.medium,
    List<String> tags = const [],
  }) => Task(
    id: id,
    title: id,
    description: '',
    dueDate: due,
    priority: p,
    tags: tags,
    completedAt: done ? due : null,
  );

  final tasks = [
    t('late', DateTime(2026, 11, 21, 18)),
    t('lateDone', DateTime(2026, 11, 21, 9), done: true),
    t('lateToday', DateTime(2026, 11, 25, 9)),
    t('later', DateTime(2026, 11, 25, 18), p: TaskPriority.high),
    t('fri2', DateTime(2026, 11, 27, 15), tags: ['work']),
    t('fri1', DateTime(2026, 11, 27, 9), tags: ['home']),
    t('doneOnly', DateTime(2026, 11, 29, 9), done: true),
  ];
  const any = UpcomingFilter();

  test('a day: open sorted, done apart, filter applied', () {
    final fri = planDay(tasks, DateTime(2026, 11, 27), any);
    expect(fri.open.map((e) => e.id), ['fri1', 'fri2']);
    final past = planDay(tasks, DateTime(2026, 11, 21), any);
    expect(past.open.single.id, 'late');
    expect(past.done.single.id, 'lateDone');
    final work = planDay(
      tasks,
      DateTime(2026, 11, 27),
      const UpcomingFilter(tags: {'work'}),
    );
    expect(work.open.single.id, 'fri2');
  });

  test('marks: overdue wins, done-only days have none', () {
    final m = dayMarks(tasks, now, any);
    expect(m[DateTime(2026, 11, 21)], DayMark.overdue);
    expect(m[DateTime(2026, 11, 25)], DayMark.overdue); // 9 AM missed today
    expect(m[DateTime(2026, 11, 27)], DayMark.tasks);
    expect(m.containsKey(DateTime(2026, 11, 29)), isFalse);
  });

  test('edge hints and nearest marked day', () {
    final m = dayMarks(tasks, now, any);
    final h = edgeHints(m, DateTime(2026, 11, 22), DateTime(2026, 11, 26));
    expect(h.before, DayMark.overdue);
    expect(h.after, DayMark.tasks);
    final none = edgeHints(m, DateTime(2026, 11, 1), DateTime(2026, 11, 30));
    expect(none.before, isNull);
    expect(none.after, isNull);
    expect(
      nearestMark(m, DateTime(2026, 11, 26), forward: true),
      DateTime(2026, 11, 27),
    );
    expect(
      nearestMark(m, DateTime(2026, 11, 25), forward: false),
      DateTime(2026, 11, 21),
    );
    expect(nearestMark(m, DateTime(2026, 11, 27), forward: true), isNull);
  });

  test('strip covers a year each way and far tasks', () {
    final far = [t('far', DateTime(2028, 3, 1))];
    final (first, last) = stripRange(far, now, DateTime(2026, 11, 25));
    expect(first, DateTime(2025, 11, 25));
    expect(last, DateTime(2028, 3, 1));
  });

  test('counts', () {
    String c(DateTime d) => dayCount(planDay(tasks, d, any), now);
    expect(c(DateTime(2026, 11, 21)), '1 overdue');
    expect(c(DateTime(2026, 11, 27)), '2 tasks');
    expect(c(DateTime(2026, 11, 29)), 'All done');
    expect(c(DateTime(2026, 11, 30)), 'Nothing planned');
    expect(c(DateTime(2026, 11, 25)), '2 tasks');
  });
}
