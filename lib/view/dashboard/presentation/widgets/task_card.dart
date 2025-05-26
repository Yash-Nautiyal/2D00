import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:task_app/core/theme/app_pallete.dart';
import 'package:task_app/view/dashboard/domain/entities/task_model.dart';

class TaskCard extends StatelessWidget {
  final Task task;
  final VoidCallback? onEdit;
  final VoidCallback? onDelete;

  const TaskCard({super.key, required this.task, this.onEdit, this.onDelete});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      margin: const EdgeInsets.symmetric(vertical: 8, horizontal: 16),
      decoration: BoxDecoration(
        border: Border.all(color: theme.dividerColor.withAlpha(100), width: 1),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(
                  task.status == TaskStatus.completed
                      ? Icons.check_circle_rounded
                      : Icons.radio_button_unchecked,
                  color:
                      task.status == TaskStatus.completed
                          ? theme.primaryColor
                          : theme.colorScheme.tertiary,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    task.title,
                    style: theme.textTheme.titleMedium?.copyWith(
                      decoration:
                          task.status == TaskStatus.completed
                              ? TextDecoration.lineThrough
                              : null,
                      color:
                          task.status == TaskStatus.completed
                              ? theme.colorScheme.primary
                              : null,
                    ),
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: _getPriorityColor(task.priority, theme),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    task.priority.name[0].toUpperCase() +
                        task.priority.name.substring(1),
                    style: theme.textTheme.labelLarge?.copyWith(
                      color: AppPallete.white,
                      fontSize: 12,
                    ),
                  ),
                ),
              ],
            ),
            if (task.description.isNotEmpty) ...[
              const SizedBox(height: 8),
              Text(
                task.description,
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: theme.colorScheme.tertiary,
                ),
              ),
            ],
            if (task.subtasks.isNotEmpty) ...[
              const SizedBox(height: 16),
              Text('Subtasks', style: theme.textTheme.titleSmall),
              const SizedBox(height: 8),
              ...task.subtasks.map(
                (subtask) => Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Row(
                    children: [
                      Icon(
                        subtask.isCompleted
                            ? Icons.check_circle_rounded
                            : Icons.radio_button_unchecked,
                        size: 20,
                        color:
                            subtask.isCompleted
                                ? theme.primaryColor
                                : theme.colorScheme.tertiary,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          subtask.title,
                          style: theme.textTheme.bodyMedium?.copyWith(
                            decoration:
                                subtask.isCompleted
                                    ? TextDecoration.lineThrough
                                    : null,
                            color:
                                subtask.isCompleted ? theme.primaryColor : null,
                          ),
                        ),
                      ),
                      IconButton(
                        icon: const Icon(Icons.edit, size: 20),
                        onPressed: onEdit,
                        color: theme.primaryColor,
                      ),
                      IconButton(
                        icon: const Icon(Icons.delete, size: 20),
                        onPressed: onDelete,
                        color: theme.colorScheme.error,
                      ),
                    ],
                  ),
                ),
              ),
            ],
            const SizedBox(height: 16),
            Row(
              children: [
                const SizedBox(width: 4),
                if (task.status == TaskStatus.completed)
                  Text(
                    'Completed: ${task.status == TaskStatus.completed ? _formatDateTime(task.dueDate) : 'Not completed'}',
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: theme.colorScheme.outline,
                    ),
                  ),
                Container(
                  decoration: BoxDecoration(
                    color: theme.dividerColor.withAlpha(30),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  padding: EdgeInsets.symmetric(vertical: 4, horizontal: 7),
                  child: Row(
                    children: [
                      SvgPicture.asset(
                        'assets/icons/ic-calender.svg',
                        color: theme.disabledColor,
                      ),
                      const SizedBox(width: 6),
                      Text(
                        'Due: ${_formatDateTime(task.dueDate)}',
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: theme.colorScheme.outline,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(width: 4),
                      Text(
                        _formatTime(task.dueTime),
                        style: theme.textTheme.labelLarge?.copyWith(
                          color: theme.dividerColor,
                          fontSize: 11,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Color _getPriorityColor(TaskPriority priority, ThemeData theme) {
    switch (priority) {
      case TaskPriority.low:
        return AppPallete.successMain;
      case TaskPriority.medium:
        return AppPallete.warningMain;
      case TaskPriority.high:
        return AppPallete.errorMain;
    }
  }

  String _formatDateTime(DateTime dateTime) {
    return '${dateTime.day}-${dateTime.month}-${dateTime.year}';
  }

  String _formatTime(TimeOfDay timeOfDay) {
    final hour = timeOfDay.hour.toString().padLeft(2, '0');
    final minute = timeOfDay.minute.toString().padLeft(2, '0');
    return '$hour:$minute';
  }
}
