import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:task_app/core/actions/date_time_actions.dart'
    show formatDateTime;
import 'package:task_app/core/actions/task_actions.dart'
    show getPriorityColor, getStatusColor;
import 'package:task_app/core/data/models/task_model.dart';
import 'package:task_app/core/theme/app_pallete.dart';
import 'package:task_app/view/dashboard/presentation/bloc/dashboard_bloc.dart';
import 'package:task_app/view/dashboard/presentation/widgets/dialogs/delete_dialog.dart';
import 'package:task_app/view/taskList/presentation/widgets/task_grid_card.dart';

class TaskCard extends StatefulWidget {
  final Task task;
  final Function onCompleteTask;
  final Function onToggleSubtask;
  final VoidCallback onEdit;
  final VoidCallback onDelete;
  final bool isHighlighted;
  final Function onDeleteSubtask;
  final bool grid;

  const TaskCard({
    super.key,
    required this.task,
    required this.onDeleteSubtask,
    required this.onToggleSubtask,
    required this.onCompleteTask,
    required this.onEdit,
    required this.onDelete,
    this.grid = false,
    this.isHighlighted = false,
  });

  @override
  State<TaskCard> createState() => _TaskCardState();
}

class _TaskCardState extends State<TaskCard>
    with SingleTickerProviderStateMixin {
  late AnimationController _highlightController;
  late Animation<double> _highlightAnimation;

  @override
  void initState() {
    super.initState();

    _highlightController = AnimationController(
      duration: const Duration(milliseconds: 600),
      vsync: this,
    );

    _highlightAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _highlightController, curve: Curves.easeInOut),
    );

    _highlightController.addStatusListener((status) {
      if (status == AnimationStatus.completed) {
        _highlightController.reverse();
      }
    });

    if (widget.isHighlighted) {
      _highlightController.forward(from: 0.0);
    }
  }

  @override
  void dispose() {
    _highlightController.dispose();
    super.dispose();
  }

  void _deleteSubtask(String subtaskId) async {
    bool confirm = await showDeleteDialog(context, 'subtask');
    if (confirm) {
      widget.onDeleteSubtask.call(subtaskId, widget.task.id);
    }
  }

  void _deleteTask() async {
    bool confirm = await showDeleteDialog(context, 'task');
    if (confirm) {
      widget.onDelete.call();
    }
  }

  Widget _buildListLayout() {
    final theme = Theme.of(context);
    return AnimatedBuilder(
      key: ValueKey(widget.task.id),
      animation: _highlightController,
      builder: (context, child) {
        final value = _highlightAnimation.value;
        return Container(
          margin: const EdgeInsets.symmetric(vertical: 8, horizontal: 16),
          decoration: BoxDecoration(
            color:
                widget.isHighlighted
                    ? theme.primaryColor.withValues(alpha: 0.08 * value)
                    : null,
            border: Border.all(
              color:
                  widget.task.status == TaskStatus.completed
                      ? AppPallete.successMain
                      : theme.dividerColor.withAlpha(100),
              width: 1.5,
            ),
            boxShadow:
                widget.isHighlighted
                    ? [
                      BoxShadow(
                        color: theme.primaryColor.withValues(
                          alpha: 0.3 * value,
                        ),
                        blurRadius: 8 * value,
                        spreadRadius: 2 * value,
                      ),
                    ]
                    : null,
            borderRadius: BorderRadius.circular(16),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (widget.task.status == TaskStatus.overdue ||
                  widget.task.status == TaskStatus.completed)
                Padding(
                  padding: const EdgeInsets.all(8.0).copyWith(bottom: 0),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 2,
                    ),
                    decoration: BoxDecoration(
                      color: getStatusColor(
                        widget.task.status,
                      ).withValues(alpha: .15),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      widget.task.status.name[0].toUpperCase() +
                          widget.task.status.name.substring(1),
                      style: theme.textTheme.labelLarge?.copyWith(
                        color: getStatusColor(widget.task.status),
                        fontSize: 12,
                      ),
                    ),
                  ),
                ),

              //CheckBox
              Padding(
                padding: EdgeInsets.only(
                  right: 16.0,
                  top:
                      widget.task.status != TaskStatus.completed
                          ? widget.task.status != TaskStatus.overdue
                              ? 10
                              : 0
                          : 0,
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.start,
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    Checkbox(
                      value: widget.task.status == TaskStatus.completed,
                      activeColor: AppPallete.successMain,
                      checkColor: AppPallete.white,
                      onChanged: (value) {
                        widget.onCompleteTask.call(value!);
                      },
                    ),
                    Expanded(
                      child: Text(
                        widget.task.title,
                        overflow: TextOverflow.ellipsis,
                        maxLines: 3,
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w700,
                          decoration:
                              widget.task.status == TaskStatus.completed
                                  ? TextDecoration.lineThrough
                                  : null,
                          color:
                              widget.task.status == TaskStatus.completed
                                  ? AppPallete.successMain
                                  : null,
                        ),
                      ),
                    ),
                    const SizedBox(width: 5),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: getPriorityColor(widget.task.priority),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        widget.task.priority.name[0].toUpperCase() +
                            widget.task.priority.name.substring(1),
                        style: theme.textTheme.labelLarge?.copyWith(
                          color: AppPallete.white,
                          fontSize: 12,
                        ),
                      ),
                    ),
                  ],
                ),
              ),

              //Description
              if (widget.task.description.isNotEmpty) ...[
                Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16.0,
                  ).copyWith(bottom: 16),
                  child: Text(
                    widget.task.description,
                    style: theme.textTheme.bodyMedium,
                  ),
                ),
              ],

              //Subtasks
              if (widget.task.subtasks.isNotEmpty) ...[
                Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16.0,
                  ).copyWith(bottom: 4),
                  child: Text(
                    'Subtasks',
                    style: theme.textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w600,
                      color: theme.disabledColor,
                    ),
                  ),
                ),
                ...widget.task.subtasks.map(
                  (subtask) => Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 4,
                    ),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        Checkbox(
                          shape: const CircleBorder(),
                          value: subtask.isCompleted,
                          onChanged: (value) {
                            widget.onToggleSubtask.call(subtask.id, value);
                          },
                          activeColor: AppPallete.successMain,
                          checkColor: AppPallete.white,
                          materialTapTargetSize:
                              MaterialTapTargetSize.shrinkWrap,
                          visualDensity: VisualDensity.compact,
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            subtask.title,
                            style: theme.textTheme.bodyMedium?.copyWith(
                              fontWeight: FontWeight.w500,
                              decoration:
                                  subtask.isCompleted
                                      ? TextDecoration.lineThrough
                                      : null,
                              color:
                                  subtask.isCompleted
                                      ? AppPallete.successMain
                                      : null,
                            ),
                          ),
                        ),
                        IconButton(
                          icon: SvgPicture.asset(
                            'assets/icons/common/solid/ic-solar_pen-bold.svg',
                            colorFilter: ColorFilter.mode(
                              theme.colorScheme.primaryContainer,
                              BlendMode.srcIn,
                            ),
                            width: 20,
                          ),
                          onPressed: () => widget.onEdit.call(),
                        ),
                        IconButton(
                          icon: SvgPicture.asset(
                            'assets/icons/common/solid/ic-solar_trash-bin-trash-bold.svg',
                            colorFilter: ColorFilter.mode(
                              theme.colorScheme.error,
                              BlendMode.srcIn,
                            ),
                            width: 20,
                          ),
                          onPressed: () => _deleteSubtask(subtask.id),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
              Padding(
                padding: const EdgeInsets.all(16.0),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        if (widget.task.status == TaskStatus.completed)
                          Container(
                            decoration: BoxDecoration(
                              color: AppPallete.successLight.withValues(
                                alpha:
                                    theme.brightness == Brightness.dark
                                        ? 0.2
                                        : .3,
                              ),
                              borderRadius: BorderRadius.circular(13),
                            ),
                            padding: EdgeInsets.symmetric(
                              vertical: 5,
                              horizontal: 5,
                            ),
                            child: Row(
                              children: [
                                SvgPicture.asset(
                                  'assets/icons/arrow/ic-solid-check-one.svg',
                                  colorFilter: ColorFilter.mode(
                                    AppPallete.successMain,
                                    BlendMode.srcIn,
                                  ),
                                  width: 20,
                                ),
                                const SizedBox(width: 6),
                                Text(
                                  'Completed: ${widget.task.status == TaskStatus.completed
                                      ? widget.task.completedAt != null
                                          ? formatDateTime(widget.task.completedAt!)
                                          : "--"
                                      : 'Not completed'}',
                                  style: theme.textTheme.labelLarge?.copyWith(
                                    color: AppPallete.successMain,
                                    fontSize: 12,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        const SizedBox(height: 6),
                        Container(
                          decoration: BoxDecoration(
                            color: theme.dividerColor.withAlpha(30),
                            borderRadius: BorderRadius.circular(10),
                          ),
                          padding: EdgeInsets.symmetric(
                            vertical: 4,
                            horizontal: 7,
                          ),
                          child: Row(
                            children: [
                              SvgPicture.asset(
                                'assets/icons/ic-calender.svg',
                                color: theme.dividerColor,
                              ),
                              const SizedBox(width: 6),
                              Text(
                                'Due: ${formatDateTime(widget.task.dueDate)}',
                                style: theme.textTheme.bodySmall?.copyWith(
                                  color: theme.colorScheme.outline,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const Spacer(),
                    if (widget.task.status != TaskStatus.completed)
                      IconButton(
                        icon: SvgPicture.asset(
                          'assets/icons/common/solid/ic-solar_pen-bold.svg',
                          colorFilter: ColorFilter.mode(
                            theme.colorScheme.primaryContainer,
                            BlendMode.srcIn,
                          ),
                          width: 20,
                        ),
                        onPressed: () => widget.onEdit.call(),
                      ),
                    if (widget.task.status != TaskStatus.completed)
                      IconButton(
                        icon: SvgPicture.asset(
                          'assets/icons/common/solid/ic-solar_trash-bin-trash-bold.svg',
                          colorFilter: ColorFilter.mode(
                            theme.colorScheme.error,
                            BlendMode.srcIn,
                          ),
                          width: 20,
                        ),
                        onPressed: _deleteTask,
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

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return widget.grid
        ? TaskGridCard(
          dashboardBloc: context.read<DashboardBloc>(),
          theme: theme,
          task: widget.task,
          highlightController: _highlightController,
          isHighlighted: widget.isHighlighted,
          highlightAnimation: _highlightAnimation,
          onCompleteTask: widget.onCompleteTask,
          onToggleSubtask: widget.onToggleSubtask,
          onDelete: _deleteTask,
          onEdit: widget.onEdit,
        )
        : _buildListLayout();
  }
}
