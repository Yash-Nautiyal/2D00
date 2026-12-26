import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:task_app/core/core.dart';

void main() {
  sqfliteFfiInit();
  databaseFactory = databaseFactoryFfi;

  final task = Task(
    id: 'a1',
    title: 'Pack bags',
    description: 'For Goa',
    dueDate: DateTime(2026, 12, 20, 9, 30),
    priority: TaskPriority.high,
    subtasks: [SubTask(id: 's1', title: 'Shoes', isCompleted: true)],
    tags: ['travel', 'home'],
  );

  Map<String, dynamic> serverRow(
    String id, {
    String title = 'From server',
    bool deleted = false,
  }) => {
    'task_id': id,
    'title': title,
    'description': null,
    'due_date': '2026-12-21T04:00:00+00:00',
    'priority': 'low',
    'status': 'todo',
    'completed_at': null,
    'subtasks': [
      {'id': 'x', 'title': 'Sub', 'isCompleted': false},
    ],
    'tags': ['work'],
    'updated_at': '2026-12-12T00:00:00+00:00',
    'synced_at': '2026-12-12T00:00:01+00:00',
    'deleted_at': deleted ? '2026-12-12T00:00:00+00:00' : null,
  };

  late TaskStore store;
  var n = 0;
  // A fresh database per test.
  setUp(() => store = TaskStore(path: 'file:t${n++}?mode=memory&cache=shared'));

  test('nothing saved gives null', () async {
    expect(await store.loadAll('u1'), isNull);
  });

  test('write keeps every field and queues one change', () async {
    await store.write('u1', task);
    final got = (await store.loadAll('u1'))!.single;
    expect(got.toJson(), task.toJson());
    final change = (await store.pending()).single;
    expect(change['id'], 'a1');
    expect(change['deleted'], false);
    expect(change['completedAt'], isNull); // not completed
    expect(change['updatedAt'], isNotNull);
  });

  test('edits to one task collapse; delete hides it locally', () async {
    await store.write('u1', task);
    await store.write('u1', task.copyWith(title: 'Edited'));
    await store.write('u1', task, deleted: true);
    final pending = await store.pending();
    expect(pending, hasLength(1));
    expect(pending.single['deleted'], true);
    expect(await store.loadAll('u1'), isEmpty);
  });

  test('completed task sends completedAt', () async {
    await store.write('u1', task.withCompleted(true));
    expect((await store.pending()).single['completedAt'], isNotNull);
  });

  test('un-tick clears completedAt; done drives status', () async {
    final done = task.withCompleted(true);
    expect(done.status, TaskStatus.completed);
    final undone = done.withCompleted(false);
    expect(undone.completedAt, isNull);
    expect(undone.status, isNot(TaskStatus.completed));
    await store.write('u1', undone);
    expect((await store.pending()).single['completedAt'], isNull);
  });

  test('markSent keeps a newer edit made during the push', () async {
    await store.write('u1', task);
    final sent = await store.pending();
    await Future.delayed(const Duration(milliseconds: 2));
    await store.write('u1', task.copyWith(title: 'Newer'));
    await store.markSent(sent);
    expect((await store.pending()).single['title'], 'Newer');
  });

  test('pull adds, updates and deletes, but skips queued tasks', () async {
    await store.write('u1', task); // queued: pull must not overwrite it
    await store.applyPulled('u1', [
      serverRow('a1', title: 'Server copy'),
      serverRow('b2'),
    ]);
    var tasks = await store.loadAll('u1');
    expect(
      tasks!.map((t) => t.title),
      containsAll(['Pack bags', 'From server']),
    );
    final b2 = tasks.firstWhere((t) => t.id == 'b2');
    expect(b2.subtasks.single.title, 'Sub');
    expect(b2.tags, ['work']);

    await store.applyPulled('u1', [serverRow('b2', deleted: true)]);
    tasks = await store.loadAll('u1');
    expect(tasks!.map((t) => t.id), ['a1']);
  });

  test('another user gets null and everything is cleared', () async {
    await store.write('u1', task);
    expect(await store.loadAll('u2'), isNull);
    expect(await store.pending(), isEmpty);
    expect(await store.loadAll('u1'), isNull);
  });

  test('changes stream fires on write', () async {
    final fired = store.changes.first;
    await store.write('u1', task);
    await fired;
  });
}
