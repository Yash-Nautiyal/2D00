import 'package:flutter/material.dart';
import 'package:task_app/core/common/components/custom_textfield.dart';

class SubtasksField extends StatelessWidget {
  final ThemeData theme;
  final bool addSubtasks;
  final List<TextEditingController> subtaskControllers;
  final Function(bool) onSubtasksToggled;
  final VoidCallback onAddSubtask;
  final Function(int) onRemoveSubtask;

  const SubtasksField({
    super.key,
    required this.theme,
    required this.addSubtasks,
    required this.subtaskControllers,
    required this.onSubtasksToggled,
    required this.onAddSubtask,
    required this.onRemoveSubtask,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Add Subtasks Toggle
        Row(
          mainAxisAlignment: MainAxisAlignment.start,
          children: [
            Transform.scale(
              scale: .65,
              child: Switch(
                value: addSubtasks,
                activeTrackColor: theme.primaryColor,
                onChanged: onSubtasksToggled,
              ),
            ),
            Text('Add Subtasks', style: theme.textTheme.bodyMedium),
          ],
        ),

        // Subtasks Section
        if (addSubtasks) ...[
          Card(
            elevation: 4,
            shadowColor: theme.dividerColor,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
              side: BorderSide(color: theme.dividerColor.withAlpha(10)),
            ),
            color: theme.scaffoldBackgroundColor,
            child: Padding(
              padding: const EdgeInsets.all(10.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    "Subtasks",
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: theme.colorScheme.tertiary,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 8),
                  ...subtaskControllers.asMap().entries.map((entry) {
                    final idx = entry.key;
                    final controller = entry.value;
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 8.0),
                      child: CustomTextfield(
                        controller: controller,
                        keyboardType: TextInputType.text,
                        theme: theme,
                        onchange: (value) {
                          // Controller is already updated by TextFormField
                          // No need to set it again to avoid cursor jumping
                        },
                        hintText: 'Enter subtask',
                        labelText: 'Subtask',
                        close: true,
                        onClose: () => onRemoveSubtask(idx),
                      ),
                    );
                  }),
                  GestureDetector(
                    onTap: onAddSubtask,
                    child: Row(
                      children: [
                        Text(
                          "+",
                          style: theme.textTheme.labelLarge?.copyWith(
                            color: theme.colorScheme.tertiary,
                            fontSize: 20,
                          ),
                        ),
                        const SizedBox(width: 8),
                        Text(
                          "Add Subtasks",
                          style: theme.textTheme.labelLarge?.copyWith(
                            color: theme.colorScheme.tertiary,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ],
    );
  }
}
