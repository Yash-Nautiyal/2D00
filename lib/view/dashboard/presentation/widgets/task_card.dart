import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:task_app/core/common/actions/date_time_actions.dart'
    show formatDateTime, formatTime;
import 'package:task_app/core/common/actions/task_actions.dart'
    show getPriorityColor, getStatusColor;
import 'package:task_app/core/theme/app_pallete.dart';
import 'package:task_app/view/dashboard/domain/entities/task_model.dart';
import 'package:task_app/view/dashboard/presentation/widgets/dialogs/delete_dialog.dart';

class TaskCard extends StatefulWidget {
  final Task task;
  final VoidCallback? onCompleted;
  final VoidCallback? onEdit;
  final VoidCallback? onDelete;
  final bool isHighlighted;
  final Function(String)? onDeleteSubtask;

  const TaskCard({
    super.key,
    required this.task,
    this.onDeleteSubtask,
    this.onCompleted,
    this.onEdit,
    this.onDelete,
    this.isHighlighted = false,
  });

  @override
  State<TaskCard> createState() => _TaskCardState();
}

class _TaskCardState extends State<TaskCard>
    with SingleTickerProviderStateMixin {
  bool taskCompleted = false;
  late AnimationController _highlightController;
  late Animation<double> _highlightAnimation;

  @override
  void initState() {
    super.initState();
    taskCompleted =
        widget.task.subtasks.isNotEmpty &&
        widget.task.subtasks.every((subtask) => subtask.isCompleted);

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
  }

  @override
  void didUpdateWidget(TaskCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.isHighlighted && !oldWidget.isHighlighted) {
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
      widget.onDeleteSubtask?.call(subtaskId);
      setState(() {
        widget.task.subtasks.removeWhere((subtask) => subtask.id == subtaskId);
      });
    }
  }

  void _deleteTask() async {
    bool confirm = await showDeleteDialog(context, 'task');
    if (confirm) {
      widget.onDelete?.call();
    }
  }

  @override
  Widget build(BuildContext context) {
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
                    ? theme.primaryColor.withOpacity(0.08 * value)
                    : null,
            border: Border.all(
              color:
                  taskCompleted
                      ? AppPallete.successMain
                      : theme.dividerColor.withAlpha(100),
              width: 1.5,
            ),
            boxShadow:
                widget.isHighlighted
                    ? [
                      BoxShadow(
                        color: theme.primaryColor.withOpacity(0.3 * value),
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
              if (widget.task.status != TaskStatus.completed)
                Padding(
                  padding: const EdgeInsets.all(8.0).copyWith(bottom: 10),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 2,
                    ),
                    decoration: BoxDecoration(
                      color: getStatusColor(
                        widget.task.status,
                        // ignore: deprecated_member_use
                      ).withOpacity(.15),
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
                padding:
                    widget.task.status != TaskStatus.completed
                        ? const EdgeInsets.only(right: 16.0)
                        : const EdgeInsets.only(right: 16.0, top: 10),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.start,
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    Checkbox(
                      value: widget.task.status == TaskStatus.completed,
                      activeColor: AppPallete.successMain,
                      checkColor: AppPallete.white,
                      onChanged: (value) {
                        setState(() {
                          widget.task.status =
                              value!
                                  ? TaskStatus.completed
                                  : TaskStatus.inProgress;
                          // Update all subtasks when main task is checked/unchecked
                          for (var subtask in widget.task.subtasks) {
                            subtask.isCompleted = value;
                          }
                          taskCompleted =
                              value && widget.task.subtasks.isNotEmpty;
                          widget.onCompleted?.call();
                        });
                      },
                    ),
                    Expanded(
                      child: Text(
                        widget.task.title,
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
                  ).copyWith(bottom: 10, top: 5),
                  child: Text(
                    widget.task.description,
                    style: theme.textTheme.bodyMedium,
                  ),
                ),
              ],

              //Subtasks
              if (widget.task.subtasks.isNotEmpty) ...[
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16.0),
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
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    child: Row(
                      children: [
                        Expanded(
                          child: SingleChildScrollView(
                            child: CheckboxListTile(
                              dense: true,
                              checkboxShape: CircleBorder(),
                              contentPadding: EdgeInsets.zero,
                              value: subtask.isCompleted,
                              onChanged: (value) {
                                setState(() {
                                  subtask.isCompleted = value!;
                                  // Check if all subtasks are completed
                                  bool allSubtasksCompleted = widget
                                      .task
                                      .subtasks
                                      .every((s) => s.isCompleted);
                                  if (allSubtasksCompleted) {
                                    widget.task.status = TaskStatus.completed;
                                    taskCompleted = true;
                                    widget.onCompleted?.call();
                                  } else {
                                    widget.task.status = TaskStatus.inProgress;
                                    taskCompleted = false;
                                  }
                                });
                              },
                              title: Text(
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
                              activeColor: AppPallete.successMain,
                              checkColor: AppPallete.white,
                              controlAffinity: ListTileControlAffinity.leading,
                              secondary: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  IconButton(
                                    icon: SvgPicture.asset(
                                      'assets/icons/common/solid/ic-solar_pen-bold.svg',
                                      color: theme.colorScheme.primaryContainer,
                                      width: 20,
                                    ),
                                    onPressed: () => widget.onEdit?.call(),
                                  ),
                                  IconButton(
                                    icon: SvgPicture.asset(
                                      'assets/icons/common/solid/ic-solar_trash-bin-trash-bold.svg',
                                      color: theme.colorScheme.error,
                                      width: 20,
                                    ),
                                    onPressed: () => _deleteSubtask(subtask.id),
                                  ),
                                ],
                              ),
                            ),
                          ),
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
                              color: AppPallete.successLight.withOpacity(
                                theme.brightness == Brightness.dark ? 0.2 : .3,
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
                                  color: AppPallete.successMain,
                                  width: 20,
                                ),
                                const SizedBox(width: 6),
                                Text(
                                  'Completed: ${widget.task.status == TaskStatus.completed ? formatDateTime(widget.task.dueDate) : 'Not completed'}',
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
                              const SizedBox(width: 4),
                              Text(
                                formatTime(widget.task.dueTime),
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
                    const Spacer(),
                    if (widget.task.status != TaskStatus.completed)
                      IconButton(
                        icon: SvgPicture.asset(
                          'assets/icons/common/solid/ic-solar_pen-bold.svg',
                          color: theme.colorScheme.primaryContainer,
                          width: 20,
                        ),
                        onPressed: () => widget.onEdit?.call(),
                      ),
                    if (widget.task.status != TaskStatus.completed)
                      IconButton(
                        icon: SvgPicture.asset(
                          'assets/icons/common/solid/ic-solar_trash-bin-trash-bold.svg',
                          color: theme.colorScheme.error,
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
}
