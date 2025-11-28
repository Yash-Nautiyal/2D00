import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart' show Supabase;
import 'package:task_app/core/data/models/task_filter.dart';
import 'package:task_app/core/theme/app_pallete.dart';
import 'package:task_app/core/data/models/task_model.dart';
import 'package:task_app/view/dashboard/presentation/widgets/dialogs/add_task_dialog.dart';

Color getPriorityColor(TaskPriority priority) {
  switch (priority) {
    case TaskPriority.low:
      return AppPallete.successMain;
    case TaskPriority.medium:
      return AppPallete.warningMain;
    case TaskPriority.high:
      return AppPallete.errorMain;
  }
}

String getPriorityText(TaskPriority priority) {
  switch (priority) {
    case TaskPriority.low:
      return 'Low';
    case TaskPriority.medium:
      return 'Medium';
    case TaskPriority.high:
      return 'High';
  }
}

String getStatusText(TaskStatus status) {
  switch (status) {
    case TaskStatus.todo:
      return 'To Do';
    case TaskStatus.inProgress:
      return 'In Progress';
    case TaskStatus.completed:
      return 'Completed';
    case TaskStatus.overdue:
      return 'Overdue';
  }
}

Color getStatusColor(TaskStatus status) {
  switch (status) {
    case TaskStatus.todo:
      return AppPallete.primaryMain;
    case TaskStatus.inProgress:
      return AppPallete.warningMain;
    case TaskStatus.completed:
      return AppPallete.successMain;
    case TaskStatus.overdue:
      return AppPallete.errorMain;
  }
}

List<Task> getFilteredTasks(int tabIndex, List<Task> sortedTasks) {
  final now = DateTime.now();
  final today = DateTime(now.year, now.month, now.day);
  final tomorrow = today.add(const Duration(days: 1));
  final weekStart = today.subtract(Duration(days: today.weekday - 1));
  final weekEnd = weekStart.add(const Duration(days: 7));
  final monthStart = DateTime(now.year, now.month, 1);
  final monthEnd = DateTime(now.year, now.month + 1, 1);

  switch (tabIndex) {
    case 0: // Today
      return sortedTasks.where((task) {
        final taskDate = DateTime(
          task.dueDate.year,
          task.dueDate.month,
          task.dueDate.day,
        );
        return taskDate == today && task.status != TaskStatus.completed;
      }).toList();
    case 1: // Tomorrow
      return sortedTasks.where((task) {
        final taskDate = DateTime(
          task.dueDate.year,
          task.dueDate.month,
          task.dueDate.day,
        );
        return taskDate == tomorrow && task.status != TaskStatus.completed;
      }).toList();
    case 2: // This Week
      return sortedTasks.where((task) {
        final taskDate = DateTime(
          task.dueDate.year,
          task.dueDate.month,
          task.dueDate.day,
        );
        return taskDate.isAfter(weekStart.subtract(const Duration(days: 1))) &&
            taskDate.isBefore(weekEnd) &&
            task.status != TaskStatus.completed;
      }).toList();
    case 3: // This Month
      return sortedTasks.where((task) {
        final taskDate = DateTime(
          task.dueDate.year,
          task.dueDate.month,
          task.dueDate.day,
        );
        return taskDate.isAfter(monthStart.subtract(const Duration(days: 1))) &&
            taskDate.isBefore(monthEnd) &&
            task.status != TaskStatus.completed;
      }).toList();
    case 4: // Completed
      return sortedTasks
          .where((task) => task.status == TaskStatus.completed)
          .toList()
        ..sort((a, b) {
          // Sort completed tasks by most recent due date first
          return b.dueDate.compareTo(a.dueDate);
        });
    default:
      return sortedTasks;
  }
}

void showAddTaskDialog({
  required BuildContext context,
  Task? task,
  bool isEdit = false,
  required Function(Task) onTaskCreated,
}) {
  showDialog(
    context: context,
    barrierDismissible: false,
    builder:
        (context) => AddTaskDialog(
          isEdit: isEdit,
          task: task,
          theme: Theme.of(context),
          onTaskCreated: (task) {
            onTaskCreated(task);
          },
        ),
  );
}

// Add these functions after the existing functions in task_actions.dart

Future<List<Task>> fetchUserTasks(String userId) async {
  try {
    final response = await Supabase.instance.client.rpc(
      'get_user_tasks',
      params: {'uid': userId},
    );
    if (response == null || (response is List && response.isEmpty)) return [];
    return (response as List)
        .map((t) => Task.fromJson(t as Map<String, dynamic>))
        .toList();
  } catch (e) {
    // ignore: avoid_print
    print('Error fetching tasks: $e');
    return []; // Return an empty list in case of error
  }
}

Future<void> createTaskOnServer(String userId, Task task) async {
  print(task.toJson());
  try {
    await Supabase.instance.client.rpc(
      'add_task',
      params: {'uid': userId, 't': task.toJson()},
    );
  } catch (e) {
    // ignore: avoid_print
    print('Error creating task: $e');
    throw Exception('Failed to create task');
  }
}

Future<void> updateTaskOnServer(String userId, Task task) async {
  // ignore: avoid_print
  print(task.toJson());
  try {
    await Supabase.instance.client.rpc(
      'update_task',
      params: {'uid': userId, 't': task.toJson(), 'delete_missing': true},
    );
  } catch (e) {
    // ignore: avoid_print
    print('Error updating task: $e');
    throw Exception('Failed to update task');
  }
}

Future<void> deleteTaskOnServer(String userId, String taskId) async {
  try {
    await Supabase.instance.client.rpc(
      'delete_task',
      params: {'uid': userId, 'tid': taskId},
    );
  } catch (e) {
    // ignore: avoid_print
    print('Error deleting task: $e');
    throw Exception('Failed to delete task');
  }
}

List<Task> getSortedTasks(List<Task> tasks) {
  return List<Task>.from(tasks)..sort((a, b) {
    // First put completed tasks at the end
    if (a.status == TaskStatus.completed && b.status != TaskStatus.completed) {
      return 1;
    }
    if (b.status == TaskStatus.completed && a.status != TaskStatus.completed) {
      return -1;
    }

    // Then compare by priority for non-completed tasks
    int priorityCompare = b.priority.index.compareTo(a.priority.index);
    if (priorityCompare != 0) return priorityCompare;

    // Finally compare by date and time
    return a.dueDate.compareTo(b.dueDate);
  });
}

Task? getPriorityTask(List<Task> filteredTasks) {
  return filteredTasks.isNotEmpty ? filteredTasks.first : null;
}

void showAddTaskDialogWrapper({
  required BuildContext context,
  required String userId,
  Task? task,
  bool isEdit = false,
  required Function(Task) onTaskCreated,
}) {
  showAddTaskDialog(
    context: context,
    task: task,
    isEdit: isEdit,
    onTaskCreated: (task) {
      onTaskCreated(task);
    },
  );
}

List<Task> applyFilters(
  List<Task> tasks,
  FilterState filters, {
  int tabIndex = 0,
}) {
  List<Task> filtered = getFilteredTasks(tabIndex, tasks);

  if (filters.searchQuery.isNotEmpty) {
    filtered =
        filtered
            .where(
              (task) =>
                  task.title.toLowerCase().contains(
                    filters.searchQuery.toLowerCase(),
                  ) ||
                  task.description.toLowerCase().contains(
                    filters.searchQuery.toLowerCase(),
                  ),
            )
            .toList();
  }

  if (filters.startDate != null && filters.endDate != null) {
    filtered =
        filtered
            .where(
              (task) =>
                  task.dueDate.isAfter(
                    filters.startDate!.subtract(const Duration(days: 1)),
                  ) &&
                  task.dueDate.isBefore(
                    filters.endDate!.add(const Duration(days: 1)),
                  ),
            )
            .toList();
  }

  if (filters.selectedTags.isNotEmpty) {
    filtered =
        filtered
            .where(
              (task) =>
                  filters.selectedTags.every((tag) => task.tags.contains(tag)),
            )
            .toList();
  }

  return filtered;
}

TaskStatus getTaskStatus(Task task, bool isCompleted) {
  DateTime now = DateTime.now();

  if (isCompleted) {
    return TaskStatus.completed;
  } else if (task.dueDate.isBefore(now)) {
    return TaskStatus.overdue;
  } else if (task.subtasks.any((s) => s.isCompleted)) {
    return TaskStatus.inProgress;
  } else {
    return TaskStatus.inProgress;
  }
}

String getTaskStatusString(TaskStatus status) {
  switch (status) {
    case TaskStatus.completed:
      return "completed";
    case TaskStatus.inProgress:
      return "in-progress";
    case TaskStatus.overdue:
      return "pending";
    case TaskStatus.todo:
      return "todo";
  }
}

// Mark a task as completed or in progress
Future<void> updateTaskStatusOnServer(String taskId, String status) async {
  try {
    await Supabase.instance.client.rpc(
      'update_task_status',
      params: {'tid': taskId, 'new_status': status},
    );
  } catch (e) {
    print('Error updating task status: $e');
    throw Exception('Failed to update task status');
  }
}

// Mark a subtask as completed or not
Future<void> updateSubtaskStatusOnServer(
  String subtaskId,
  bool isCompleted,
) async {
  try {
    final up = await Supabase.instance.client.rpc(
      'set_subtask_status',
      params: {'p_sid': subtaskId.trim(), 'p_completed': isCompleted},
    );
    print('rows affected: ${up}');
    print(
      " Subtask status updated: $isCompleted for subtask with ID $subtaskId",
    );
  } catch (e) {
    print('Error updating subtask status: $e');
    throw Exception('Failed to update subtask status');
  }
}

Future<void> deleteSubtaskOnServer(String subtaskId) async {
  try {
    await Supabase.instance.client.rpc(
      'delete_subtask',
      params: {'sid': subtaskId},
    );
  } catch (e) {
    print('Error deleting subtask: $e');
    throw Exception('Failed to delete subtask');
  }
}
