import 'package:confetti/confetti.dart'
    show BlastDirectionality, ConfettiController, ConfettiWidget;
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:scrollview_observer/scrollview_observer.dart';
import 'package:task_app/core/actions/task_actions.dart'
    show getSortedTasks, showAddTaskDialogWrapper;
import 'package:task_app/core/common/components/custom_loader.dart';
import 'package:task_app/core/common/components/dialog/snackbar_dialog.dart'
    show SnackbarType, showAnimatedSnackbar;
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
  bool grid = false;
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
      tasks = getSortedTasks(state.alltasks);
      _highlightedTaskId = widget.highlightTaskId;
    }
  }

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

  List<Task> getfilteredTasks(List<Task> sortedTasks) {
    List<Task> filtered = sortedTasks;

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
            return _currentFilters.selectedTags.any(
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
        onTaskCreated: (createdTask) {
          if (isEdit) {
            // Tell the bloc to update an existing task
            context.read<DashboardBloc>().add(
              DashboardUpdateTaskEvent(
                userId: widget.userId,
                task: createdTask,
              ),
            );
          } else {
            // Tell the bloc to add a brand-new task
            context.read<DashboardBloc>().add(
              DashboardAddTaskEvent(userId: widget.userId, task: createdTask),
            );
          }
        },
      );
    }

    return Stack(
      children: [
        BlocListener<DashboardBloc, DashboardState>(
          listenWhen: (previous, current) => current is DashboardListenState,
          listener: (context, state) {
            if (state is DashboardDataErrorState) {
              showAnimatedSnackbar(context, state.error, SnackbarType.error);
            }
            if (state is DashboardTaskCompletedState) {
              _triggerConfetti();
            }
            if (state is DashboardDataSucssfulState) {
              showAnimatedSnackbar(
                context,
                state.successMessage,
                SnackbarType.success,
              );
            }
          },
          child: CustomScrollView(
            controller: _scrollController,
            slivers: [
              SliverToBoxAdapter(
                child: BlocBuilder<DashboardBloc, DashboardState>(
                  buildWhen:
                      (previous, current) => current is! DashboardListenState,
                  builder: (context, state) {
                    if (state is DashboardDataLoadedState) {
                      final tasks = state.alltasks;
                      return Padding(
                        padding: const EdgeInsets.all(
                          20,
                        ).copyWith(top: MediaQuery.paddingOf(context).top + 20),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'All Tasks',
                              style: theme.textTheme.displaySmall,
                            ),
                            DbFilters(
                              theme: theme,
                              allTasks: tasks,
                              onFiltersChanged: _onFiltersChanged,
                              isGrid: grid,
                              onGridToggled: () {
                                setState(() {
                                  grid = !grid;
                                });
                              },
                            ),
                            DbAddButton(
                              theme: theme,
                              onPressed: () => _showAddTaskDialog(),
                            ),
                          ],
                        ),
                      );
                    }
                    return const SizedBox.shrink();
                  },
                ),
              ),
              SliverPadding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 7,
                ).copyWith(bottom: 20),
                sliver: BlocBuilder<DashboardBloc, DashboardState>(
                  buildWhen:
                      (previous, current) => current is! DashboardListenState,
                  builder: (context, state) {
                    if (state is DashboardDataLoadedState) {
                      final tasks = state.alltasks;
                      final sortedTasks = getSortedTasks(tasks);
                      final filterTasks = getfilteredTasks(sortedTasks);
                      if (_highlightedTaskId != null && !_hasHighlighted) {
                        _hasHighlighted = true;
                        WidgetsBinding.instance.addPostFrameCallback((_) {
                          if (!mounted || _highlightedTaskId == null) return;
                          _highlightAndScrollToTask(_highlightedTaskId!);
                        });
                      }
                      return filterTasks.isEmpty
                          ? SliverToBoxAdapter(child: EmptyTasks())
                          : ListViewObserver(
                            controller: observerController,
                            child:
                                grid
                                    ? SliverGrid.builder(
                                      itemCount: filterTasks.length,
                                      gridDelegate:
                                          SliverGridDelegateWithFixedCrossAxisCount(
                                            crossAxisCount: 2,
                                            crossAxisSpacing: 15,
                                            mainAxisSpacing: 15,
                                            childAspectRatio: .7,
                                          ),
                                      itemBuilder: (context, index) {
                                        final task = filterTasks[index];
                                        return TaskCard(
                                          grid: grid,
                                          key: ValueKey('task_${task.id}'),
                                          task: task,
                                          onToggleSubtask: (
                                            subtaskId,
                                            isCompleted,
                                          ) {
                                            context.read<DashboardBloc>().add(
                                              DashboardUpdateSubTaskStatusEvent(
                                                taskId: task.id,
                                                subtaskId: subtaskId,
                                                userId: widget.userId,
                                                isCompleted: isCompleted,
                                              ),
                                            );
                                          },
                                          isHighlighted:
                                              task.id == _highlightedTaskId,
                                          onCompleteTask: (value) {
                                            context.read<DashboardBloc>().add(
                                              DashboardUpdateTaskStatusEvent(
                                                taskId: task.id,
                                                userId: widget.userId,
                                                isCompleted: value,
                                              ),
                                            );
                                          },
                                          onEdit:
                                              () => _showAddTaskDialog(
                                                task: task,
                                                isEdit: true,
                                              ),
                                          onDelete: () {
                                            context.read<DashboardBloc>().add(
                                              DashboardDeleteTaskEvent(
                                                taskId: task.id,
                                                userId: widget.userId,
                                              ),
                                            );
                                          },
                                          onDeleteSubtask: (subtaskId, taskId) {
                                            context.read<DashboardBloc>().add(
                                              DashboardDeleteSubTaskEvent(
                                                taskId: taskId,
                                                subtaskId: subtaskId,
                                                userId: widget.userId,
                                              ),
                                            );
                                          },
                                        );
                                      },
                                    )
                                    : SliverList.builder(
                                      itemCount: filterTasks.length,
                                      itemBuilder: (context, index) {
                                        final task = filterTasks[index];
                                        return TaskCard(
                                          grid: grid,
                                          key: ValueKey('task_${task.id}'),
                                          task: task,
                                          onToggleSubtask: (
                                            subtaskId,
                                            isCompleted,
                                          ) {
                                            context.read<DashboardBloc>().add(
                                              DashboardUpdateSubTaskStatusEvent(
                                                taskId: task.id,
                                                subtaskId: subtaskId,
                                                userId: widget.userId,
                                                isCompleted: isCompleted,
                                              ),
                                            );
                                          },
                                          isHighlighted:
                                              task.id == _highlightedTaskId,
                                          onCompleteTask: (value) {
                                            context.read<DashboardBloc>().add(
                                              DashboardUpdateTaskStatusEvent(
                                                taskId: task.id,
                                                userId: widget.userId,
                                                isCompleted: value,
                                              ),
                                            );
                                          },
                                          onEdit:
                                              () => _showAddTaskDialog(
                                                task: task,
                                                isEdit: true,
                                              ),
                                          onDelete: () {
                                            context.read<DashboardBloc>().add(
                                              DashboardDeleteTaskEvent(
                                                taskId: task.id,
                                                userId: widget.userId,
                                              ),
                                            );
                                          },
                                          onDeleteSubtask: (subtaskId, taskId) {
                                            context.read<DashboardBloc>().add(
                                              DashboardDeleteSubTaskEvent(
                                                taskId: taskId,
                                                subtaskId: subtaskId,
                                                userId: widget.userId,
                                              ),
                                            );
                                          },
                                        );
                                      },
                                    ),
                          );
                    } else if (state is DashboardLoadingState) {
                      return SliverFillRemaining(
                        child: Center(child: AnimatedLoader()),
                      );
                    } else if (state is DashboardDataErrorState) {
                      return SliverFillRemaining(
                        child: Center(
                          child: Text('Error loading tasks: ${state.error}'),
                        ),
                      );
                    }
                    return SliverToBoxAdapter(child: SizedBox.shrink());
                  },
                ),
              ),
            ],
          ),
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
