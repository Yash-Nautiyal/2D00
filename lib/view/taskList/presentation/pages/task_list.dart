import 'package:flutter/material.dart';
import 'package:scrollview_observer/scrollview_observer.dart';
import 'package:task_app/core/common/actions/task_actions.dart';
import 'package:task_app/core/common/test_tasks.dart';
import 'package:task_app/view/dashboard/domain/entities/task_model.dart';
import 'package:task_app/view/dashboard/presentation/widgets/db_add_button.dart';
import 'package:task_app/view/dashboard/presentation/widgets/db_filters.dart';
import 'package:task_app/view/dashboard/presentation/widgets/task_card.dart';

class TaskList extends StatefulWidget {
  final String? highlightTaskId;

  const TaskList({super.key, this.highlightTaskId});

  @override
  State<TaskList> createState() => _TaskListState();
}

class _TaskListState extends State<TaskList> {
  final ScrollController _scrollController = ScrollController();
  late final ListObserverController observerController;

  String? _highlightedTaskId;
  @override
  void initState() {
    super.initState();
    observerController = ListObserverController(controller: _scrollController);
    if (widget.highlightTaskId != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _highlightAndScrollToTask(widget.highlightTaskId!);
      });
    }
  }

  void _highlightAndScrollToTask(String? taskId) {
    if (taskId == null) {
      setState(() {
        _highlightedTaskId = null;
      });
      return;
    }

    final taskIndex = tasks.indexWhere((task) => task.id == taskId);

    if (taskIndex != -1) {
      // First scroll to the position without highlight
      WidgetsBinding.instance.addPostFrameCallback((_) {
        observerController
            .animateTo(
              index: taskIndex,
              duration: const Duration(milliseconds: 500),
              curve: Curves.easeInOut,
              offset: (targetOffset) => 100, // Adjust offset as needed
            )
            .then((_) {
              // After scroll completes, show the highlight
              if (mounted) {
                setState(() {
                  _highlightedTaskId = taskId;
                });

                // Reset highlight after showing it for a while
                Future.delayed(const Duration(milliseconds: 1500), () {
                  if (mounted) {
                    setState(() {
                      _highlightedTaskId = null;
                    });
                  }
                });
              }
            });
      });
    }
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  FilterState _currentFilters = const FilterState();

  void _onFiltersChanged(FilterState newFilters) {
    setState(() {
      _currentFilters = newFilters;
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    void _showAddTaskDialog({Task? task, bool isEdit = false}) {
      showAddTaskDialog(
        context: context,
        task: task,
        isEdit: isEdit,
        onTaskCreated: (task) {
          setState(() {
            if (isEdit) {
              final index = tasks.indexWhere((t) => t.id == task.id);
              if (index != -1) {
                tasks[index] = task;
              }
            } else {
              tasks.add(task);
            }
          });
        },
      );
    }

    return CustomScrollView(
      controller: _scrollController,
      slivers: [
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.all(
              20,
            ).copyWith(top: MediaQuery.of(context).padding.top + 20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('All Tasks', style: theme.textTheme.displaySmall),
                DbFilters(
                  theme: theme,
                  allTasks: tasks,
                  onFiltersChanged: _onFiltersChanged,
                ),
                SizedBox(height: 20),
                DbAddButton(
                  theme: theme,
                  onPressed: () => _showAddTaskDialog(),
                ),
              ],
            ),
          ),
        ),
        ListViewObserver(
          controller: observerController,
          child: SliverList(
            delegate: SliverChildBuilderDelegate((context, index) {
              final task = tasks[index];
              return TaskCard(
                key: ValueKey('task_${task.id}'),
                task: task,
                isHighlighted: task.id == _highlightedTaskId,
                onEdit: () => _showAddTaskDialog(task: task, isEdit: true),
                onDelete: () {
                  setState(() {
                    tasks.removeAt(index);
                  });
                },
              );
            }, childCount: tasks.length),
          ),
        ),
      ],
    );
  }
}
