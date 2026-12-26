import 'package:task_app/core/core.dart';
import 'package:task_app/core/actions/task_actions.dart' as actions;

/// Offline-first: reads and writes go to the phone; [SyncService] sends the
/// outbox and pulls server changes in the background.
class SyncTaskRepository implements TaskRepository {
  final _store = TaskStore.instance;
  late final _sync = SyncService(_store, TaskApi());

  @override
  Future<List<Task>> fetchAllTasks(String userId) async {
    _sync.start(userId);
    Reminders.instance.start(userId);
    final saved = await _store.loadAll(userId);
    if (saved != null) {
      _sync.syncQuietly(); // watch() delivers what it brings
      return saved;
    }
    // First launch on this phone: nothing to show until the first pull.
    await _sync.sync();
    return await _store.loadAll(userId) ?? [];
  }

  @override
  Future<List<Task>?> cachedTasks(String userId) => _store.loadAll(userId);

  @override
  Stream<List<Task>> watch(String userId) =>
      _store.changes
          .asyncMap((_) => _store.loadAll(userId))
          .where((tasks) => tasks != null)
          .cast<List<Task>>();

  @override
  Future<void> addTask(String userId, Task task) => _write(userId, task);

  @override
  Future<void> updateTask(String userId, Task task) => _write(userId, task);

  @override
  Future<void> deleteTask(String userId, String taskId) async {
    final tasks = await _store.loadAll(userId) ?? const <Task>[];
    final task = tasks.where((t) => t.id == taskId).firstOrNull;
    if (task != null) await _write(userId, task, deleted: true);
  }

  @override
  void dispose() => _sync.stop();

  Future<void> _write(String userId, Task task, {bool deleted = false}) async {
    await _store.write(userId, task, deleted: deleted);
    _sync.syncQuietly();
  }

  @override
  List<Task> filterTask(
    List<Task> tasks,
    FilterState filters, {
    int tabIndex = 0,
  }) => actions.applyFilters(tasks, filters, tabIndex: tabIndex);
}
