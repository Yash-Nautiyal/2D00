import 'package:flutter/material.dart';
import 'package:task_app/core/core.dart';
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
  final weekEnd = today
      .subtract(Duration(days: today.weekday - 1))
      .add(const Duration(days: 7));
  final monthEnd = DateTime(now.year, now.month + 1, 1);

  switch (tabIndex) {
    case 0: // Today
      return sortedTasks.where((task) {
        final taskDate = DateTime(
          task.dueDate.year,
          task.dueDate.month,
          task.dueDate.day,
        );
        return taskDate.isBefore(today.add(const Duration(days: 1))) &&
            task.status != TaskStatus.completed;
      }).toList();
    case 1: // Tomorrow
      return sortedTasks.where((task) {
        final taskDate = DateTime(
          task.dueDate.year,
          task.dueDate.month,
          task.dueDate.day,
        );
        return taskDate.isBefore(tomorrow.add(const Duration(days: 1))) &&
            task.status != TaskStatus.completed;
      }).toList();
    case 2: // This Week
      return sortedTasks.where((task) {
        final taskDate = DateTime(
          task.dueDate.year,
          task.dueDate.month,
          task.dueDate.day,
        );
        return taskDate.isBefore(weekEnd) &&
            task.status != TaskStatus.completed;
      }).toList();
    case 3: // This Month
      return sortedTasks.where((task) {
        final taskDate = DateTime(
          task.dueDate.year,
          task.dueDate.month,
          task.dueDate.day,
        );
        return taskDate.isBefore(monthEnd) &&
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
                  filters.selectedTags.any((tag) => task.tags.contains(tag)),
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
    return TaskStatus.todo;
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
