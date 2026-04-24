import 'package:flutter/material.dart';
import 'package:flutter_svg/svg.dart';
import 'package:task_app/core/common/components/custom_textbutton.dart';
import 'package:task_app/core/theme/app_pallete.dart';

class TaskDetailFooter extends StatelessWidget {
  final ThemeData theme;
  final VoidCallback onEdit;
  final VoidCallback onDelete;
  const TaskDetailFooter({
    super.key,
    required this.theme,
    required this.onEdit,
    required this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        borderRadius: const BorderRadius.only(
          bottomLeft: Radius.circular(24),
          bottomRight: Radius.circular(24),
        ),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.end,
        children: [
          // Edit Button
          CustomTextButton(
            onClick: onEdit,
            padding: 0,
            backgroundColor: AppPallete.successMain.withOpacity(0.2),
            child: Row(
              children: [
                SvgPicture.asset(
                  'assets/icons/common/solid/ic-solar_pen-bold.svg',
                  width: 16,
                  color: AppPallete.successMain,
                ),
                const SizedBox(width: 4),
                Text(
                  'Edit',
                  style: theme.textTheme.labelLarge?.copyWith(
                    color: AppPallete.successMain,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 12),

          // Delete Button
          CustomTextButton(
            onClick: onDelete,
            backgroundColor: theme.colorScheme.errorContainer.withOpacity(0.4),
            padding: 0,
            child: Row(
              children: [
                SvgPicture.asset(
                  'assets/icons/common/solid/ic-solar_trash-bin-trash-bold.svg',
                  width: 16,
                  color: theme.colorScheme.error,
                ),
                const SizedBox(width: 4),
                Text(
                  'Delete',
                  style: theme.textTheme.labelLarge?.copyWith(
                    color: theme.colorScheme.error,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
