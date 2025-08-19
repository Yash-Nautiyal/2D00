import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_svg/svg.dart';
import 'package:task_app/core/actions/date_time_actions.dart'
    show formatDateTime, formatTime;
import 'package:task_app/core/actions/task_actions.dart'
    show getPriorityColor, getStatusColor;
import 'package:task_app/core/data/models/task_model.dart';
import 'package:task_app/core/theme/app_pallete.dart' show AppPallete;
import 'package:task_app/view/dashboard/presentation/bloc/dashboard_bloc.dart';

class TaskDetailDialog extends StatelessWidget {
  final Task task;
  final ThemeData theme;
  final Function(bool) onCompleteTask;
  final Function onToggleSubtask;
  final VoidCallback onEdit;
  final VoidCallback onDelete;
  final DashboardBloc dashboardBloc;

  const TaskDetailDialog({
    super.key,
    required this.task,
    required this.theme,
    required this.onToggleSubtask,
    required this.onCompleteTask,
    required this.onEdit,
    required this.onDelete,
    required this.dashboardBloc,
  });

  @override
  Widget build(BuildContext context) {
    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      elevation: 16,
      child: BlocBuilder<DashboardBloc, DashboardState>(
        bloc: dashboardBloc,
        buildWhen: (prev, curr) => curr is! DashboardListenState,
        builder: (context, state) {
          // 1) Find freshest copy of this task from bloc
          Task latest = task;
          if (state is DashboardDataLoadedState) {
            final idx = state.alltasks.indexWhere((t) => t.id == task.id);
            if (idx == -1) {
              // Task vanished (deleted) while dialog is open → close it
              WidgetsBinding.instance.addPostFrameCallback((_) {
                if (Navigator.of(context).canPop()) Navigator.of(context).pop();
              });
              return const SizedBox.shrink();
            }
            latest = state.alltasks[idx];
          }

          final isCompleted = latest.status == TaskStatus.completed;

          // 2) Your existing UI, but rendered from `latest` instead of `task`
          return Container(
            decoration: BoxDecoration(
              color: theme.scaffoldBackgroundColor.withAlpha(200),
              borderRadius: BorderRadius.circular(24),
            ),
            constraints: BoxConstraints(
              maxWidth: MediaQuery.of(context).size.width * .85,
              maxHeight: MediaQuery.of(context).size.height * .8,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                _buildHeader(context, isCompleted),

                Flexible(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 14,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // NOTE: inside these builders, use `latest` instead of `task`
                        _buildTitleSection(isCompleted),
                        if (latest.description.isNotEmpty) ...[
                          const SizedBox(height: 5),
                          // use latest
                          Divider(color: theme.dividerColor.withAlpha(100)),
                          Padding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10.0,
                              vertical: 5,
                            ),
                            child: Text(
                              latest.description,
                              style: theme.textTheme.bodyMedium,
                            ),
                          ),
                          Divider(color: theme.dividerColor.withAlpha(100)),
                        ],
                        if (latest.subtasks.isNotEmpty) ...[
                          const SizedBox(height: 10),
                          _buildSubtasksSectionWith(
                            latest,
                          ), // <- new helper below
                        ],
                      ],
                    ),
                  ),
                ),

                _buildActionButtons(context),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _buildHeader(BuildContext context, bool isCompleted) {
    return ClipRRect(
      borderRadius: const BorderRadius.only(
        topLeft: Radius.circular(24),
        topRight: Radius.circular(24),
      ),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 5, sigmaY: 5),
        child: Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color:
                isCompleted
                    // ignore: deprecated_member_use
                    ? AppPallete.successDark.withOpacity(0.1)
                    : theme.colorScheme.surfaceContainer.withOpacity(0.5),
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
                          color: getStatusColor(task.status).withOpacity(0.1),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            // ignore: deprecated_member_use
                            color: getStatusColor(task.status).withOpacity(0.3),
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
                      child: BackdropFilter(
                        filter: ImageFilter.blur(sigmaX: 5, sigmaY: 5),
                        child: Container(
                          decoration: BoxDecoration(
                            color: theme.dividerColor.withOpacity(.25),
                            borderRadius: BorderRadius.circular(10),
                          ),

                          padding: EdgeInsets.symmetric(
                            vertical: 4,
                            horizontal: 7,
                          ),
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
                              const SizedBox(width: 4),
                              Text(
                                formatTime(task.dueTime),
                                style: theme.textTheme.labelLarge?.copyWith(
                                  color: theme.dividerColor,
                                  fontSize: 12,
                                ),
                              ),
                              const SizedBox(width: 2),
                            ],
                          ),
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
      ),
    );
  }

  Widget _buildTitleSection(bool isCompleted) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Checkbox
        Checkbox(
          value: task.status == TaskStatus.completed,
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
            task.title,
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

  Widget _buildDescriptionSection() {
    return Column(
      children: [
        Divider(color: theme.dividerColor.withAlpha(100)),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 10.0, vertical: 5),
          child: Text(task.description, style: theme.textTheme.bodyMedium),
        ),
        Divider(color: theme.dividerColor.withAlpha(100)),
      ],
    );
  }

  Widget _buildSubtasksSectionWith(Task latest) {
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

  Widget _buildActionButtons(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        borderRadius: const BorderRadius.only(
          bottomLeft: Radius.circular(24),
          bottomRight: Radius.circular(24),
        ),
        border: Border(
          top: BorderSide(color: theme.dividerColor.withAlpha(100), width: 1),
        ),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.end,
        children: [
          // Edit Button
          TextButton.icon(
            onPressed: onEdit,
            icon: SvgPicture.asset(
              'assets/icons/common/solid/ic-solar_pen-bold.svg',
              width: 16,
              color: AppPallete.successMain,
            ),
            label: Text(
              'Edit',
              style: TextStyle(color: AppPallete.successMain),
            ),
            style: TextButton.styleFrom(
              side: BorderSide(color: AppPallete.successMain.withAlpha(50)),
              backgroundColor: AppPallete.successMain.withOpacity(0.1),
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(8),
              ),
            ),
          ),
          const SizedBox(width: 12),

          // Delete Button
          TextButton.icon(
            onPressed: onDelete,
            icon: SvgPicture.asset(
              'assets/icons/common/solid/ic-solar_trash-bin-trash-bold.svg',
              width: 16,
              color: theme.colorScheme.error,
            ),
            label: Text(
              'Delete',
              style: TextStyle(color: theme.colorScheme.error),
            ),
            style: TextButton.styleFrom(
              side: BorderSide(color: theme.colorScheme.error.withAlpha(50)),
              backgroundColor: theme.colorScheme.error.withOpacity(0.1),
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(8),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
