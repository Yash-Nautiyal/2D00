import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:scrollview_observer/scrollview_observer.dart';
import 'package:task_app/core/common/actions/task_actions.dart'
    show fetchUserTasks, showAddTaskDialogWrapper;
import 'package:task_app/view/auth/presentation/bloc/auth_bloc.dart'
    show AuthBloc, Authenticated;
import 'package:task_app/view/dashboard/domain/entities/task_model.dart';
import 'package:task_app/view/dashboard/presentation/widgets/db_add_button.dart';
import 'package:task_app/view/dashboard/presentation/widgets/db_filters.dart';
import 'package:task_app/view/dashboard/presentation/widgets/empty_tasks.dart';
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
  late String userId = '';
  List<Task> tasks = [];

  bool _loading = true;

  String? _highlightedTaskId;

  Future<void> _fetchTasks() async {
    final fetchedTasks = await fetchUserTasks(userId);
    if (mounted) {
      setState(() {
        tasks = fetchedTasks;
        _loading = false;
      });
    }
  }

  @override
  void initState() {
    super.initState();
    final state = context.read<AuthBloc>().state;
    if (state is Authenticated) {
      userId = state.user.id;
    }
    observerController = ListObserverController(controller: _scrollController);
    if (widget.highlightTaskId != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _highlightAndScrollToTask(widget.highlightTaskId!);
      });
    }
    _fetchTasks();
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

  List<Task> get _filteredTasks {
    List<Task> filtered = tasks;

    // Apply search filter
    if (_currentFilters.searchQuery.isNotEmpty) {
      filtered =
          filtered.where((task) {
            return task.title.toLowerCase().contains(
              _currentFilters.searchQuery.toLowerCase(),
            );
          }).toList();
    }

    // Apply date range filter
    if (_currentFilters.startDate != null && _currentFilters.endDate != null) {
      filtered =
          filtered.where((task) {
            return task.dueDate.isAfter(
                  _currentFilters.startDate!.subtract(const Duration(days: 1)),
                ) &&
                task.dueDate.isBefore(
                  _currentFilters.endDate!.add(const Duration(days: 1)),
                );
          }).toList();
    }

    // Apply tag filter
    if (_currentFilters.selectedTags.isNotEmpty) {
      filtered =
          filtered.where((task) {
            return _currentFilters.selectedTags.every(
              (tag) => task.tags.contains(tag),
            );
          }).toList();
    }

    return filtered;
  }

  void _onFiltersChanged(FilterState newFilters) {
    setState(() {
      _currentFilters = newFilters;
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    // ignore: no_leading_underscores_for_local_identifiers
    void _showAddTaskDialog({Task? task, bool isEdit = false}) {
      showAddTaskDialogWrapper(
        context: context,
        userId: userId,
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
                DbAddButton(
                  theme: theme,
                  onPressed: () => _showAddTaskDialog(),
                ),
              ],
            ),
          ),
        ),
        _filteredTasks.isEmpty
            ? SliverToBoxAdapter(child: EmptyTasks())
            : ListViewObserver(
              controller: observerController,
              child: SliverList(
                delegate: SliverChildBuilderDelegate(
                  addAutomaticKeepAlives: false,
                  (context, index) {
                    final task = _filteredTasks[index];
                    return TaskCard(
                      key: ValueKey('task_${task.id}'),
                      task: task,
                      isHighlighted: task.id == _highlightedTaskId,
                      onEdit:
                          () => _showAddTaskDialog(task: task, isEdit: true),
                      onDelete: () {
                        setState(() {
                          tasks.removeAt(index);
                        });
                      },
                    );
                  },
                  childCount: _filteredTasks.length,
                ),
              ),
            ),
      ],
    );
  }
}
