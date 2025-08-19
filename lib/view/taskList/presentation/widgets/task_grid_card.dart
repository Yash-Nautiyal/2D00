import 'package:flutter/material.dart';
import 'package:flutter_svg/svg.dart';
import 'package:task_app/core/actions/date_time_actions.dart'
    show formatDateTime, formatTime;
import 'package:task_app/core/actions/task_actions.dart'
    show getPriorityColor, getStatusColor;
import 'package:task_app/core/data/models/task_model.dart';
import 'package:task_app/core/theme/app_pallete.dart' show AppPallete;
import 'package:task_app/view/dashboard/presentation/bloc/dashboard_bloc.dart';
import 'package:task_app/view/taskList/presentation/widgets/task_detail_dialog.dart'
    show TaskDetailDialog;

class TaskGridCard extends StatelessWidget {
  final ThemeData theme;
  final Task task;
  final AnimationController highlightController;
  final bool isHighlighted;
  final Animation<double> highlightAnimation;
  final Function onToggleSubtask;
  final Function onCompleteTask;
  final VoidCallback onDelete;
  final VoidCallback onEdit;
  final DashboardBloc dashboardBloc;

  const TaskGridCard({
    super.key,
    required this.theme,
    required this.task,
    required this.highlightController,
    required this.isHighlighted,
    required this.highlightAnimation,
    required this.onToggleSubtask,
    required this.onCompleteTask,
    required this.onDelete,
    required this.onEdit,
    required this.dashboardBloc,
  });

  @override
  Widget build(BuildContext context) {
    void showTaskDetailDialog() {
      showDialog(
        context: context,
        barrierDismissible: true,
        builder: (BuildContext context) {
          return TaskDetailDialog(
            dashboardBloc: dashboardBloc,
            task: task,
            theme: theme,
            onToggleSubtask: (subTaskId, value) {
              onToggleSubtask.call(subTaskId, value);
            },
            onCompleteTask: (value) {
              Navigator.of(context).pop();
              onCompleteTask.call(value);
            },
            onEdit: () {
              Navigator.of(context).pop();
              onEdit.call();
            },
            onDelete: () {
              Navigator.of(context).pop();
              onDelete.call();
            },
          );
        },
      );
    }

    return AnimatedBuilder(
      key: ValueKey(task.id),
      animation: highlightController,
      builder: (context, child) {
        final value = highlightAnimation.value;
        return Container(
          decoration: BoxDecoration(
            color:
                isHighlighted
                    ? theme.primaryColor.withOpacity(0.08 * value)
                    : theme.scaffoldBackgroundColor,
            border: Border.all(
              color:
                  task.status == TaskStatus.completed
                      ? AppPallete.successMain
                      : theme.dividerColor.withAlpha(30),
              width: task.status == TaskStatus.completed ? 2 : 1.5,
            ),
            boxShadow:
                isHighlighted
                    ? [
                      BoxShadow(
                        color: theme.primaryColor.withOpacity(0.3 * value),
                        blurRadius: 8 * value,
                        spreadRadius: 2 * value,
                      ),
                    ]
                    : [
                      BoxShadow(
                        color: Colors.black26.withOpacity(.04),
                        blurRadius: 5,
                        spreadRadius: 1,
                        offset: Offset(.5, 0),
                      ),
                    ],
            borderRadius: BorderRadius.circular(16),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Status and Priority Row
              Padding(
                padding: const EdgeInsets.all(12.0),
                child: Wrap(
                  runSpacing: 5,
                  spacing: 5,
                  children: [
                    // Status Badge
                    if (task.status == TaskStatus.completed ||
                        task.status == TaskStatus.overdue)
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: getStatusColor(task.status).withOpacity(0.1),
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(
                            color: getStatusColor(task.status).withOpacity(0.3),
                            width: 1,
                          ),
                        ),
                        child: Text(
                          task.status.name[0].toUpperCase() +
                              task.status.name.substring(1),
                          style: theme.textTheme.labelSmall?.copyWith(
                            color: getStatusColor(task.status),
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                            letterSpacing: 0.5,
                          ),
                        ),
                      ),

                    // Priority Badge
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: getPriorityColor(task.priority),
                        borderRadius: BorderRadius.circular(8),
                        boxShadow: [
                          BoxShadow(
                            color: getPriorityColor(
                              task.priority,
                            ).withOpacity(0.3),
                            blurRadius: 4,
                            offset: const Offset(0, 2),
                          ),
                        ],
                      ),
                      child: Text(
                        task.priority.name[0].toUpperCase() +
                            task.priority.name.substring(1),
                        style: theme.textTheme.labelSmall?.copyWith(
                          color: AppPallete.white,
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                          letterSpacing: 0.5,
                        ),
                      ),
                    ),
                  ],
                ),
              ),

              // Checkbox and Title
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 5.0),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.start,
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    Checkbox(
                      value: task.status == TaskStatus.completed,
                      activeColor: AppPallete.successMain,
                      checkColor: AppPallete.white,
                      materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                      visualDensity: VisualDensity.compact,
                      onChanged: (value) {
                        onCompleteTask.call(value!);
                      },
                    ),
                    Expanded(
                      child: Text(
                        task.title,
                        style: theme.textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.w600,
                          decoration:
                              task.status == TaskStatus.completed
                                  ? TextDecoration.lineThrough
                                  : null,
                          color:
                              task.status == TaskStatus.completed
                                  ? AppPallete.successMain
                                  : null,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),
              ),

              // Description
              if (task.description.isNotEmpty) ...[
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 12.0),
                  child: Text(
                    task.description,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: theme.colorScheme.onSurface.withOpacity(0.7),
                    ),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
              const Spacer(),

              //Subtasks
              if (task.subtasks.isNotEmpty) ...[
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 12.0),
                  child: Text(
                    "Subtasks: ${task.subtasks.where((t) => t.isCompleted == true).length} / ${task.subtasks.length}",
                    style: theme.textTheme.bodySmall?.copyWith(
                      fontWeight: FontWeight.bold,
                      color: AppPallete.infoMain,
                    ),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
              Padding(
                padding: EdgeInsets.symmetric(
                  horizontal: 10.0,
                ).copyWith(top: 5),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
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
                            color: theme.dividerColor,
                            width: 19,
                          ),
                          const SizedBox(width: 5),
                          Flexible(
                            child: Text(
                              'Due: ${formatDateTime(task.dueDate)}',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: theme.textTheme.bodySmall?.copyWith(
                                color: theme.colorScheme.outline,
                                fontWeight: FontWeight.w700,
                                fontSize: 11,
                              ),
                            ),
                          ),
                          const SizedBox(width: 4),
                          Text(
                            formatTime(task.dueTime),
                            style: theme.textTheme.labelLarge?.copyWith(
                              color: theme.dividerColor,
                              fontSize: 10,
                            ),
                          ),
                          const SizedBox(width: 2),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              // Action Buttons
              Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 8.0,
                  vertical: 2,
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    IconButton(
                      icon: SvgPicture.asset(
                        'assets/icons/common/solid/ic-solar-eye-bold.svg',
                        color: AppPallete.infoMain,
                        width: 16,
                      ),
                      onPressed: () => showTaskDetailDialog(),
                      padding: EdgeInsets.zero,
                      constraints: const BoxConstraints(
                        minWidth: 32,
                        minHeight: 32,
                      ),
                    ),
                    IconButton(
                      icon: SvgPicture.asset(
                        'assets/icons/common/solid/ic-solar_pen-bold.svg',
                        color: theme.colorScheme.primaryContainer,
                        width: 16,
                      ),
                      onPressed: () => onEdit.call(),
                      padding: EdgeInsets.zero,
                      constraints: const BoxConstraints(
                        minWidth: 32,
                        minHeight: 32,
                      ),
                    ),
                    IconButton(
                      icon: SvgPicture.asset(
                        'assets/icons/common/solid/ic-solar_trash-bin-trash-bold.svg',
                        color: theme.colorScheme.error,
                        width: 16,
                      ),
                      onPressed: onDelete,
                      padding: EdgeInsets.zero,
                      constraints: const BoxConstraints(
                        minWidth: 32,
                        minHeight: 32,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}
