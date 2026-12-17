import 'package:task_app/core/core.dart';

abstract class TaskRepository {
  Future<List<Task>> fetchAllTasks(String userId);

  /// Tasks saved on the phone, or null when none are saved for [userId].
  Future<List<Task>?> cachedTasks(String userId);

  /// The full list again after every local write or pulled change.
  Stream<List<Task>> watch(String userId);

  /// Stops background work (sync, realtime) when the screen goes away.
  void dispose();
  Future<void> addTask(String userId, Task task);
  Future<void> updateTask(String userId, Task task);
  Future<void> deleteTask(String userId, String taskId);
  List<Task> filterTask(
    List<Task> tasks,
    FilterState filters, {
    int tabIndex = 0,
  });
}
