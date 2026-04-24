import 'package:flutter/material.dart';
import '../../../../../core/data/models/task_model.dart' show Task;
import '../../../../../core/theme/app_pallete.dart';

class TaskDetailSubtask extends StatelessWidget {
  final Task latest;
  final ThemeData theme;
  final Function onToggleSubtask;
  const TaskDetailSubtask({
    super.key,
    required this.latest,
    required this.theme,
    required this.onToggleSubtask,
  });

  @override
  Widget build(BuildContext context) {
    final completed = latest.subtasks.where((s) => s.isCompleted).length;
    final total = latest.subtasks.length;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Text(
              'Subtasks',
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w600,
                color: theme.colorScheme.onSurface,
              ),
            ),
            const Spacer(),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              decoration: BoxDecoration(
                color: AppPallete.infoMain.withOpacity(0.1),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Text(
                '$completed / $total',
                style: theme.textTheme.labelSmall?.copyWith(
                  color: AppPallete.infoMain,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        Column(
          children:
              latest.subtasks.map((sub) {
                return Padding(
                  padding: const EdgeInsets.only(bottom: 8.0),
                  child: CheckboxListTile(
                    tileColor: theme.disabledColor.withAlpha(90),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                    dense: true,
                    checkboxShape: const CircleBorder(),
                    contentPadding: EdgeInsets.zero,
                    value: sub.isCompleted,
                    onChanged: (value) {
                      // delegate to parent callback (your bloc dispatch happens there)
                      onToggleSubtask.call(sub.id, value!);
                    },
                    title: Text(
                      sub.title,
                      style: theme.textTheme.bodyMedium?.copyWith(
                        fontWeight: FontWeight.w600,
                        decoration:
                            sub.isCompleted ? TextDecoration.lineThrough : null,
                        color: sub.isCompleted ? AppPallete.successMain : null,
                      ),
                    ),
                    activeColor: AppPallete.successMain,
                    checkColor: AppPallete.white,
                    controlAffinity: ListTileControlAffinity.leading,
                  ),
                );
              }).toList(),
        ),
      ],
    );
  }
}
