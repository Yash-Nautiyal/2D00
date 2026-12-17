import 'dart:math';

import 'package:flutter/foundation.dart' show kDebugMode;
import 'package:task_app/core/core.dart';

/// `flutter run --dart-define=DEMO_TASKS=300` fills the app with that many
/// made-up tasks (0 = empty) kept in memory only, for testing screens
/// without touching the database. Debug builds only.
const _demoCount = int.fromEnvironment('DEMO_TASKS', defaultValue: -1);

TaskRepository appTaskRepository() =>
    kDebugMode && _demoCount >= 0
        ? DemoTaskRepository(_demoCount)
        : SyncTaskRepository();

class DemoTaskRepository implements TaskRepository {
  final List<Task> _tasks;

  DemoTaskRepository(int count) : _tasks = _make(count);

  static const _titles = [
    'Call the bank about the card',
    'Buy groceries',
    'Review pull request',
    'Plan the week',
    'Book dentist appointment',
    'Send invoice to the client and follow up if they have not paid yet',
    'Read 20 pages',
    'Go for a run',
    'Clean the kitchen',
    'Prepare slides for Monday',
    'Renew passport',
    'Water the plants',
  ];
  static const _tags = [
    'home',
    'work',
    'health',
    'family',
    'finance',
    'travel',
    'reading',
    'errands',
    'fitness',
    'learning',
    'side-project',
    'garden',
  ];

  static List<Task> _make(int count) {
    final r = Random(7);
    final now = DateTime.now();
    return List.generate(count, (i) {
      final due = DateTime(
        now.year,
        now.month,
        now.day + r.nextInt(90) - 30,
        7 + r.nextInt(15),
        r.nextBool() ? 0 : 30,
      );
      final done = due.isBefore(now) ? r.nextInt(3) > 0 : r.nextInt(8) == 0;
      return Task(
        id: 'demo-$i',
        title: '${_titles[i % _titles.length]} ${i ~/ _titles.length + 1}',
        description: i % 3 == 0 ? 'Note for task $i with some detail.' : '',
        dueDate: due,
        completedAt:
            done
                ? [
                  due.add(Duration(minutes: r.nextInt(600))),
                  now,
                ].reduce((a, b) => a.isBefore(b) ? a : b)
                : null,
        priority: TaskPriority.values[r.nextInt(3)],
        tags:
            {
              for (var k = r.nextInt(3); k > 0; k--)
                _tags[r.nextInt(_tags.length)],
            }.toList(),
        subtasks: [
          for (var k = 0; k < (i % 4 == 0 ? 3 : 0); k++)
            SubTask(
              id: 'demo-$i-$k',
              title: 'Step ${k + 1}',
              isCompleted: k == 0,
            ),
        ],
      );
    });
  }

  int _at(String id) => _tasks.indexWhere((t) => t.id == id);

  @override
  Future<List<Task>> fetchAllTasks(String userId) async => [..._tasks];

  @override
  Future<List<Task>?> cachedTasks(String userId) async => null;

  @override
  Future<void> addTask(String userId, Task task) async => _tasks.add(task);

  @override
  Future<void> updateTask(String userId, Task task) async {
    final i = _at(task.id);
    if (i >= 0) _tasks[i] = task;
  }

  @override
  Future<void> deleteTask(String userId, String taskId) async =>
      _tasks.removeWhere((t) => t.id == taskId);

  @override
  Stream<List<Task>> watch(String userId) => const Stream.empty();

  @override
  void dispose() {}

  @override
  List<Task> filterTask(
    List<Task> tasks,
    FilterState filters, {
    int tabIndex = 0,
  }) => applyFilters(tasks, filters, tabIndex: tabIndex);
}
