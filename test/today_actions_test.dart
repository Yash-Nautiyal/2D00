import 'package:flutter_test/flutter_test.dart';
import 'package:task_app/core/actions/date_time_actions.dart';
import 'package:task_app/core/actions/task_detail_actions.dart';
import 'package:task_app/core/actions/today_actions.dart';
import 'package:task_app/core/data/models/task_model.dart';
import 'package:task_app/core/data/models/today_plan.dart';

void main() {
  final now = DateTime(2026, 11, 24, 13, 20);
  Task t(String id, DateTime due, {bool done = false}) => Task(
    id: id,
    title: id,
    description: '',
    dueDate: due,
    completedAt: done ? now : null,
  );

  test('splits late / ahead / done / next up', () {
    final plan = planToday([
      t('old', DateTime(2026, 11, 21, 18)),
      t('missed', DateTime(2026, 11, 24, 9)),
      t('later', DateTime(2026, 11, 24, 15)),
      t('done', DateTime(2026, 11, 24, 8), done: true),
      t('tomorrow', DateTime(2026, 11, 25, 9)),
      t('tomorrow2', DateTime(2026, 11, 25, 11)),
      t('friday', DateTime(2026, 11, 27, 9)),
    ], now);
    expect(plan.late.map((e) => e.id), ['old', 'missed']);
    expect(plan.ahead.map((e) => e.id), ['later']);
    expect(plan.done.map((e) => e.id), ['done']);
    expect(plan.nextUp.map((e) => e.id), ['tomorrow', 'tomorrow2']);
    expect(plan.total, 4);
  });

  test('first time: no tasks at all', () {
    final plan = planToday([], now);
    expect(plan.hasAnyTask, isFalse);
    expect(buildTimeline(plan, now).last, isA<FreeEntry>());
  });

  test('free today: tasks exist only on other days', () {
    final plan = planToday([t('tomorrow', DateTime(2026, 11, 25, 9))], now);
    expect(plan.total, 0);
    expect(plan.nextUp, hasLength(1));
    final rail = buildTimeline(plan, now);
    expect(rail.first, isA<NowEntry>());
    expect((rail.last as FreeEntry).until, isNull);
  });

  test('all done: done items sit around the now line, rest is free', () {
    final plan = planToday([
      t('a', DateTime(2026, 11, 24, 9), done: true),
      t('b', DateTime(2026, 11, 24, 17), done: true),
    ], now);
    expect(plan.late, isEmpty);
    expect(plan.ahead, isEmpty);
    final rail = buildTimeline(plan, now);
    expect(rail.map((e) => e.runtimeType), [
      TaskEntry,
      NowEntry,
      TaskEntry,
      FreeEntry,
    ]);
  });

  test('free gap only between items 90+ minutes apart', () {
    final plan = planToday([
      t('a', DateTime(2026, 11, 24, 14)),
      t('b', DateTime(2026, 11, 24, 15)),
      t('c', DateTime(2026, 11, 24, 18, 30)),
    ], now);
    final rail = buildTimeline(plan, now);
    expect(
      rail.whereType<FreeEntry>().single.until,
      DateTime(2026, 11, 24, 18, 30),
    );
  });

  test('moveToDay keeps the time, or uses the next hour if it passed', () {
    expect(
      moveToDay(DateTime(2026, 11, 21, 18), now, now),
      DateTime(2026, 11, 24, 18),
    );
    expect(
      moveToDay(DateTime(2026, 11, 21, 9), now, now),
      DateTime(2026, 11, 24, 14),
    );
    expect(
      moveToDay(DateTime(2026, 11, 21, 9), DateTime(2026, 11, 30), now),
      DateTime(2026, 11, 30, 9),
    );
  });

  test('month grid: Monday-first, always 6 weeks', () {
    final g = monthGrid(DateTime(2026, 11)); // 1 Nov 2026 is a Sunday
    expect(g, hasLength(42));
    expect(g.take(6).every((d) => d == null), isTrue);
    expect(g[6], DateTime(2026, 11, 1));
    expect(g[35], DateTime(2026, 11, 30));
    expect(nextSaturday(DateTime(2026, 11, 24)), DateTime(2026, 11, 28));
    expect(nextMonday(DateTime(2026, 11, 24)), DateTime(2026, 11, 30));
    expect(nextMonday(DateTime(2026, 11, 30)), DateTime(2026, 12, 7));
  });

  test('labels', () {
    expect(lateLabel(DateTime(2026, 11, 24, 9), now), 'Missed');
    expect(lateLabel(DateTime(2026, 11, 23, 23), now), '1 day late');
    expect(lateLabel(DateTime(2026, 11, 21, 18), now), '3 days late');
    expect(untilLabel(DateTime(2026, 11, 24, 15), now), 'in 1 h 40 min');
    expect(untilLabel(DateTime(2026, 11, 24, 13, 50), now), 'in 30 min');
    expect(shortTime(DateTime(2026, 11, 24, 15)), '3 PM');
    expect(shortTime(DateTime(2026, 11, 24, 18, 30)), '6:30 PM');
    expect(dayName(DateTime(2026, 11, 25), now), 'Tomorrow');
    expect(nextAt(18, now), DateTime(2026, 11, 24, 18));
    expect(nextAt(9, now), DateTime(2026, 11, 25, 9));
  });

  test('detail: due line, day names, snooze, move', () {
    expect(
      dueLine(t('a', DateTime(2026, 11, 21, 18)), now),
      '6 PM · 3 days late',
    );
    expect(
      dueLine(t('b', DateTime(2026, 11, 24, 15)), now),
      '3 PM · in 1 h 40 min',
    );
    expect(dueLine(t('c', DateTime(2026, 11, 26, 9)), now), '9 AM');
    expect(
      dueLine(t('d', DateTime(2026, 11, 24, 8), done: true), now),
      '8 AM · done',
    );
    expect(dayName(DateTime(2026, 11, 23), now), 'Yesterday');
    expect(dayName(DateTime(2026, 11, 21), now), 'Sat 21 Nov');
    expect(dayHeading(DateTime(2026, 11, 23), now), 'Yesterday, 23 Nov');
    expect(dayHeading(DateTime(2026, 11, 21), now), 'Saturday, 21 Nov');
    expect(dayHeading(DateTime(2026, 11, 24), now), 'Today, 24 Nov');
    expect(dayTime(DateTime(2026, 11, 25, 9), now), 'Wed 9 AM');

    final snooze = snoozeOptions(now);
    expect(snooze.map((o) => o.$1), [
      'In 1 hour',
      'This evening',
      'Tomorrow morning',
      'Next week',
    ]);
    expect(snooze[1].$2, DateTime(2026, 11, 24, 18));
    expect(snooze.last.$2, DateTime(2026, 11, 30, 9));
    // After 5 PM there is no "This evening".
    expect(snoozeOptions(DateTime(2026, 11, 24, 19)).length, 3);

    final late = t('o', DateTime(2026, 11, 21, 18));
    final moved = moveTask(late, DateTime(2026, 11, 24, 18), now);
    expect(moved.dueDate, DateTime(2026, 11, 24, 18));
    expect(moved.completedAt, isNull);
  });
}
