import 'package:flutter/material.dart';
import 'package:task_app/core/theme/app_pallete.dart';
import 'package:task_app/view/dashboard/domain/entities/task_model.dart';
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
  final weekEnd = today.add(const Duration(days: 7));
  final monthEnd = DateTime(now.year, now.month + 1, now.day);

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
        return task.dueDate.isBefore(weekEnd) &&
            task.dueDate.isAfter(today.subtract(const Duration(days: 1))) &&
            task.status != TaskStatus.completed;
      }).toList();
    case 3: // This Month
      return sortedTasks.where((task) {
        return task.dueDate.isBefore(monthEnd) &&
            task.dueDate.isAfter(today.subtract(const Duration(days: 1))) &&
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

            // Show success message
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text(
                  'Task "${task.title}" ${isEdit ? "updated" : "created"} successfully!',
                ),
                backgroundColor: Colors.green,
                behavior: SnackBarBehavior.floating,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
            );
          },
        ),
  );
}

