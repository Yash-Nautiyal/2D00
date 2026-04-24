import 'package:flutter/material.dart';

import '../../../../../core/data/models/task_model.dart' show Task, TaskStatus;
import '../../../../../core/theme/app_pallete.dart';

class TaskDetailTitle extends StatelessWidget {
  final Task latest;
  final ThemeData theme;
  final Function(bool) onCompleteTask;
  final bool isCompleted;
  const TaskDetailTitle({
    super.key,
    required this.latest,
    required this.theme,
    required this.onCompleteTask,
    required this.isCompleted,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Checkbox
        Checkbox(
          value: latest.status == TaskStatus.completed,
          activeColor: AppPallete.successMain,
          checkColor: AppPallete.white,
          materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
          visualDensity: VisualDensity.comfortable,
          onChanged: (value) {
            onCompleteTask.call(value!);
          },
        ),
        const SizedBox(width: 5),
        // Title
        Expanded(
          child: Text(
            latest.title,
            style: theme.textTheme.headlineSmall?.copyWith(
              fontWeight: FontWeight.w600,
              decoration: isCompleted ? TextDecoration.lineThrough : null,
              color:
                  isCompleted
                      ? AppPallete.successMain
                      : theme.colorScheme.onSurface,
            ),
          ),
        ),
      ],
    );
  }
}
