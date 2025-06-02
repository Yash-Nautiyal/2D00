import 'package:flutter/material.dart';
import 'package:task_app/core/theme/app_pallete.dart';
import 'package:task_app/view/dashboard/domain/entities/task_model.dart';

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
          .toList();
    default:
      return sortedTasks;
  }
}
