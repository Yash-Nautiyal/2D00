import 'package:task_app/core/data/models/task_model.dart';

abstract class TaskRepository {
  Future<List<Task>> fetchAllTasks(String userId);
  Future<void> addTask(String userId, Task task);
  Future<void> updateTask(String userId, Task task);
  Future<void> deleteTask(String userId, String taskId);
}
