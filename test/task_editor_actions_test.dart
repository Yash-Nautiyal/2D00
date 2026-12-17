import 'package:flutter_test/flutter_test.dart';
import 'package:task_app/core/actions/task_editor_actions.dart';
import 'package:task_app/core/data/models/task_model.dart';

void main() {
  // Wednesday 25 Nov 2026, 12:20.
  final now = DateTime(2026, 11, 25, 12, 20);

  test('smart text: day, time and tags', () {
    final s = parseSmartText('Call mom tomorrow at 6pm #family', now);
    expect(s.title, 'Call mom');
    expect(s.due, DateTime(2026, 11, 26, 18));
    expect(s.tags, ['family']);

    expect(parseSmartText('Gym friday', now).due, DateTime(2026, 11, 27, 9));
    expect(
      parseSmartText('Pay rent next week 10:30am', now).due,
      DateTime(2026, 11, 30, 10, 30),
    );
    expect(parseSmartText('Read tonight', now).due, DateTime(2026, 11, 25, 20));
    // Same weekday means next week, not today.
    expect(
      parseSmartText('Standup wednesday', now).due,
      DateTime(2026, 12, 2, 9),
    );
  });

  test('smart text: time alone rolls to tomorrow once passed', () {
    expect(parseSmartText('Lunch 1pm', now).due, DateTime(2026, 11, 25, 13));
    expect(parseSmartText('Wake 7am', now).due, DateTime(2026, 11, 26, 7));
    expect(parseSmartText('Midnight 12am', now).due, DateTime(2026, 11, 26, 0));
  });

  test('smart text: leaves ordinary words alone', () {
    final pr = parseSmartText('Review PR #142', now);
    expect(pr.title, 'Review PR #142');
    expect(pr.tags, isEmpty);
    expect(pr.due, isNull);

    expect(parseSmartText('Buy 13pm thing', now).due, isNull);
    // With dates off only tags are read.
    final keep = parseSmartText('Plan for tomorrow #home', now, dates: false);
    expect(keep.title, 'Plan for tomorrow');
    expect(keep.due, isNull);
    expect(keep.tags, ['home']);
  });

  test('default due is the next whole hour', () {
    expect(defaultDue(now), DateTime(2026, 11, 25, 13));
  });

  test('buildTask keeps ids and ticks on edit, clears stale overdue', () {
    final original = Task(
      id: 'x',
      title: 'Old',
      description: '',
      dueDate: DateTime(2026, 11, 20),
      subtasks: [SubTask(id: 's1', title: 'Keep', isCompleted: true)],
    );
    final t = buildTask(
      original: original,
      title: 'New',
      note: '  hi ',
      due: DateTime(2026, 11, 26, 9),
      priority: TaskPriority.high,
      subtasks: ['Keep', ' ', 'Added'],
      tags: ['a'],
      remind: '1 hour',
      now: now,
    );
    expect(t.id, 'x');
    expect(t.description, 'hi');
    expect(t.completedAt, isNull);
    expect(t.remind, '1 hour');
    expect(t.subtasks.map((s) => s.title), ['Keep', 'Added']);
    expect(t.subtasks.first.id, 's1');
    expect(t.subtasks.first.isCompleted, isTrue);
    expect(t.subtasks.last.isCompleted, isFalse);
  });

  test('allTags merges and sorts', () {
    Task t(List<String> tags) =>
        Task(id: '1', title: 't', description: '', dueDate: now, tags: tags);
    expect(
      allTags([
        t(['work', 'home']),
        t(['home', 'finance']),
      ]),
      ['finance', 'home', 'work'],
    );
  });
}
