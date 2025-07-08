import 'package:task_app/core/data/models/task_filter.dart' show FilterState;
import 'package:task_app/core/data/models/task_model.dart';
import 'package:task_app/core/data/repositories/task_respository.dart';
import 'package:task_app/core/actions/task_actions.dart' as actions;

class TaskRepositoryImpl implements TaskRepository {
  @override
  Future<List<Task>> fetchAllTasks(String userId) =>
      actions.fetchUserTasks(userId);

  @override
  Future<void> addTask(String userId, Task task) =>
      actions.createTaskOnServer(userId, task);

  @override
  Future<void> updateTask(String userId, Task task) =>
      actions.updateTaskOnServer(userId, task);

  @override
  Future<void> deleteTask(String userId, String taskId) =>
      actions.deleteTaskOnServer(userId, taskId);

  @override
  List<Task> filterTask(
    List<Task> tasks,
    FilterState filters, {
    int tabIndex = 0,
  }) => actions.applyFilters(tasks, filters, tabIndex: tabIndex);

  @override
  Future<void> deleteSubTask(String userId, String subTaskId) =>
      actions.deleteSubtaskOnServer(userId, subTaskId);

  @override
  Future<void> toggleSubTaskStatus(
    String userId,
    String subTaskId,
    bool completed,
  ) => actions.updateSubtaskStatusOnServer(userId, subTaskId, completed);

  @override
  Future<void> toggleTaskStatus(String userId, String taskId, String status) =>
      actions.updateTaskStatusOnServer(userId, taskId, status);
}
