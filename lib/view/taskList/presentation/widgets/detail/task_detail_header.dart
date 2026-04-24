import 'package:flutter/material.dart';
import 'package:flutter_svg/svg.dart';
import 'package:task_app/core/theme/app_pallete.dart';

import '../../../../../core/actions/date_time_actions.dart' show formatDateTime;
import '../../../../../core/actions/task_actions.dart'
    show getPriorityColor, getStatusColor;
import '../../../../../core/data/models/task_model.dart' show Task;

class TaskDetailHeader extends StatelessWidget {
  final bool isCompleted;
  final ThemeData theme;
  final Task task;
  const TaskDetailHeader({
    super.key,
    required this.isCompleted,
    required this.theme,
    required this.task,
  });

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: const BorderRadius.only(
        topLeft: Radius.circular(24),
        topRight: Radius.circular(24),
      ),
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color:
              isCompleted
                  // ignore: deprecated_member_use
                  ? const Color.fromARGB(255, 223, 246, 236)
                  : theme.colorScheme.surfaceContainer,
          borderRadius: const BorderRadius.only(
            topLeft: Radius.circular(24),
            topRight: Radius.circular(24),
          ),
        ),
        child: Row(
          children: [
            // Status and Priority Info
            Expanded(
              child: Wrap(
                runSpacing: 10,
                spacing: 10,
                children: [
                  // Status Badge
                  if (!isCompleted)
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        // ignore: deprecated_member_use
                        color: getStatusColor(
                          task.status,
                        ).withOpacity(0.1),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          // ignore: deprecated_member_use
                          color: getStatusColor(
                            task.status,
                          ).withOpacity(0.3),
                          width: 1,
                        ),
                      ),
                      child: Text(
                        task.status.name[0].toUpperCase() +
                            task.status.name.substring(1),
                        style: theme.textTheme.labelSmall?.copyWith(
                          color: getStatusColor(task.status),
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    )
                  else
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        // ignore: deprecated_member_use
                        color: AppPallete.successMain.withOpacity(0.1),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          // ignore: deprecated_member_use
                          color: AppPallete.successMain.withOpacity(0.3),
                          width: 1,
                        ),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.check_circle,
                            size: 16,
                            color: AppPallete.successMain,
                          ),
                          const SizedBox(width: 4),
                          Text(
                            'Completed',
                            style: theme.textTheme.labelSmall?.copyWith(
                              color: AppPallete.successMain,
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    ),

                  // Priority Badge
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: getPriorityColor(task.priority),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(
                      task.priority.name[0].toUpperCase() +
                          task.priority.name.substring(1),
                      style: theme.textTheme.labelSmall?.copyWith(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        color: AppPallete.white,
                      ),
                    ),
                  ),

                  ClipRRect(
                    borderRadius: BorderRadius.circular(10),
                    child: Container(
                      decoration: BoxDecoration(
                        color: theme.dividerColor.withOpacity(.25),
                        borderRadius: BorderRadius.circular(10),
                      ),

                      padding: EdgeInsets.symmetric(vertical: 4, horizontal: 7),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          SvgPicture.asset(
                            'assets/icons/ic-calender.svg',
                            // ignore: deprecated_member_use
                            color: theme.disabledColor.withAlpha(200),
                            width: 23,
                          ),
                          const SizedBox(width: 7),
                          Text(
                            'Due: ${formatDateTime(task.dueDate)}',
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: theme.colorScheme.outline,
                              fontWeight: FontWeight.w700,
                              fontSize: 13,
                            ),
                          ),

                          const SizedBox(width: 2),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),

            // Close Button
            IconButton(
              onPressed: () => Navigator.of(context).pop(),
              icon: const Icon(Icons.close),
            ),
          ],
        ),
      ),
    );
  }
}
