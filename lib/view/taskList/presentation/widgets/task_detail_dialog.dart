import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:task_app/core/data/models/task_model.dart';
import 'package:task_app/view/dashboard/presentation/bloc/dashboard_bloc.dart';

import 'detail/task_detail_footer.dart';
import 'detail/task_detail_header.dart';
import 'detail/task_detail_subtask.dart';
import 'detail/task_detail_title.dart';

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
      insetPadding: EdgeInsets.symmetric(horizontal: 16, vertical: 16),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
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
            constraints: BoxConstraints(maxWidth: 350, maxHeight: 650),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TaskDetailHeader(
                  isCompleted: isCompleted,
                  theme: theme,
                  task: latest,
                ),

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
                        TaskDetailTitle(
                          latest: latest,
                          theme: theme,
                          onCompleteTask: onCompleteTask,
                          isCompleted: isCompleted,
                        ),
                        if (latest.description.isNotEmpty) ...[
                          // use latest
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
                        ],
                        if (latest.subtasks.isNotEmpty) ...[
                          const SizedBox(height: 10),
                          TaskDetailSubtask(
                            latest: latest,
                            theme: theme,
                            onToggleSubtask: onToggleSubtask,
                          ),
                        ],
                      ],
                    ),
                  ),
                ),

                TaskDetailFooter(
                  theme: theme,
                  onEdit: onEdit,
                  onDelete: onDelete,
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}
