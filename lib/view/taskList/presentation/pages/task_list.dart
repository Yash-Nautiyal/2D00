import 'package:confetti/confetti.dart'
    show BlastDirectionality, ConfettiController, ConfettiWidget;
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:scrollview_observer/scrollview_observer.dart';
import 'package:task_app/core/actions/task_actions.dart'
    show getSortedTasks, showAddTaskDialogWrapper;
import 'package:task_app/core/data/models/task_filter.dart' show FilterState;
import 'package:task_app/core/data/models/task_model.dart';
import 'package:task_app/view/dashboard/presentation/bloc/dashboard_bloc.dart';
import 'package:task_app/view/dashboard/presentation/widgets/db_add_button.dart';
import 'package:task_app/view/dashboard/presentation/widgets/db_filters.dart';
import 'package:task_app/view/dashboard/presentation/widgets/empty_tasks.dart';
import 'package:task_app/view/dashboard/presentation/widgets/task_card.dart';

class TaskList extends StatefulWidget {
  final String userId;
  final String? highlightTaskId;

  const TaskList({super.key, this.highlightTaskId, required this.userId});

  @override
  State<TaskList> createState() => _TaskListState();
}

class _TaskListState extends State<TaskList> {
  final ScrollController _scrollController = ScrollController();

  late final ListObserverController observerController;
  late List<Task> tasks = [];
  late final ConfettiController _confettiController;

  bool _hasHighlighted = false;
  String? _highlightedTaskId;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final state = context.read<DashboardBloc>().state;
    if (state is DashboardDataLoadedState) {
      tasks = state.alltasks;
      _highlightedTaskId = widget.highlightTaskId;
    }
  }

  List<Task> get _sortedTasks => getSortedTasks(tasks);

  @override
  void initState() {
    super.initState();
    observerController = ListObserverController(controller: _scrollController);
    _confettiController = ConfettiController(
      duration: const Duration(seconds: 1),
    );
  }

  void _triggerConfetti() {
    _confettiController.play();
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
                      _hasHighlighted =
                          false; // Allow future highlights if needed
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
    _confettiController.dispose(); // Dispose confetti controller
    super.dispose();
  }

  FilterState _currentFilters = const FilterState();

  List<Task> get _filteredTasks {
    List<Task> filtered = _sortedTasks;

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
        userId: widget.userId,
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

    return Stack(
      children: [
        CustomScrollView(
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
            BlocBuilder<DashboardBloc, DashboardState>(
              builder: (context, state) {
                if (state is DashboardDataLoadedState) {
                  WidgetsBinding.instance.addPostFrameCallback((_) {
                    if (_highlightedTaskId != null && !_hasHighlighted) {
                      _hasHighlighted = true;
                      _highlightAndScrollToTask(_highlightedTaskId!);
                    }
                  });
                  return _filteredTasks.isEmpty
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
                                onCompleted: () => _triggerConfetti(),
                                onEdit:
                                    () => _showAddTaskDialog(
                                      task: task,
                                      isEdit: true,
                                    ),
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
                      );
                } else if (state is DashboardLoadingState) {
                  return SliverToBoxAdapter(
                    child: Center(child: CircularProgressIndicator()),
                  );
                } else if (state is DashboardDataErrorState) {
                  return SliverToBoxAdapter(
                    child: Center(
                      child: Text('Error loading tasks: ${state.error}'),
                    ),
                  );
                }
                return SliverToBoxAdapter(child: SizedBox.shrink());
              },
            ),
          ],
        ),
        Align(
          alignment: Alignment.topCenter,
          child: ConfettiWidget(
            confettiController: _confettiController,
            blastDirectionality: BlastDirectionality.explosive,
            shouldLoop: false,
            emissionFrequency: 0.03,
            numberOfParticles: 50,
            maxBlastForce: 20,
            minBlastForce: 10,
          ),
        ),
      ],
    );
  }
}
