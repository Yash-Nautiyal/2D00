import 'package:flutter_test/flutter_test.dart';
import 'package:task_app/core/core.dart';

void main() {
  final now = DateTime(2026, 12, 15, 10);
  Task t(
    String id,
    DateTime due, {
    String remind = 'At due',
    bool done = false,
  }) => Task(
    id: id,
    title: id,
    description: '',
    dueDate: due,
    remind: remind,
    completedAt: done ? now : null,
  );

  test('plans open future reminders, nearest first, honouring the offset', () {
    final plan = planReminders([
      t('later', DateTime(2026, 12, 15, 18)),
      t('hour', DateTime(2026, 12, 15, 12), remind: '1 hour'),
      t('none', DateTime(2026, 12, 15, 12), remind: 'None'),
      t('done', DateTime(2026, 12, 15, 12), done: true),
      t('past', DateTime(2026, 12, 15, 9)),
      t('dayGone', DateTime(2026, 12, 16, 9), remind: '1 day'),
    ], now);
    expect(plan.map((p) => p.$1.id), ['hour', 'later']);
    expect(plan.first.$2, DateTime(2026, 12, 15, 11));
  });

  test('keeps only the nearest $maxReminders', () {
    final many = [
      for (var i = 1; i <= 70; i++) t('$i', now.add(Duration(hours: i))),
    ];
    final plan = planReminders(many, now);
    expect(plan, hasLength(maxReminders));
    expect(plan.last.$1.id, '$maxReminders');
  });
}
