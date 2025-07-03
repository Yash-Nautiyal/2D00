import 'package:confetti/confetti.dart';
import 'package:flutter/material.dart';
import 'package:task_app/core/common/actions/task_actions.dart'
    show
        deleteTaskOnServer,
        fetchUserTasks,
        getFilteredTasks,
        getPriorityTask,
        getSortedTasks,
        showAddTaskDialogWrapper;

import 'package:task_app/view/auth/presentation/bloc/auth_bloc.dart';
import 'package:task_app/view/dashboard/domain/entities/task_model.dart';
import 'package:task_app/view/dashboard/presentation/widgets/db_add_button.dart';
import 'package:task_app/view/dashboard/presentation/widgets/db_filters.dart';
import 'package:task_app/view/dashboard/presentation/widgets/db_header.dart';
import 'package:task_app/view/dashboard/presentation/widgets/db_tab_bar.dart';
import 'package:task_app/view/dashboard/presentation/widgets/charts/task_distribution_chart.dart';
import 'package:task_app/view/dashboard/presentation/widgets/charts/tasks_circular_chart.dart';
import 'package:task_app/view/dashboard/presentation/widgets/db_task_list.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

class DashboardView extends StatefulWidget {
  final Function(int, String?) onPageChanged;
  const DashboardView({super.key, required this.onPageChanged});

  @override
  State<DashboardView> createState() => _DashboardViewState();
}

class _DashboardViewState extends State<DashboardView>
    with TickerProviderStateMixin {
  late AnimationController _controller;
  late TabController _tabController;
  late AnimationController _expandController;
  late ConfettiController _confettiController;
  bool allTasksCompleted = false;
  final tabs = ['Today', 'Tomorrow', 'This Week', 'This Month', 'Completed'];
  bool _showAllTasks = false;
  FilterState _currentFilters = const FilterState();
  final _scrollController = ScrollController();
  List<Task> tasks = [];
  bool _loading = true;
  late String userId = '';

  Future<void> _fetchTasks() async {
    final fetchedTasks = await fetchUserTasks(userId);
    setState(() {
      tasks = fetchedTasks;
      _loading = false;
    });
  }

  List<Task> get _sortedTasks => getSortedTasks(tasks);
  Task? get _priorityTask => getPriorityTask(_filteredTasks);

  List<Task> get _filteredTasks {
    List<Task> filtered = getFilteredTasks(_tabController.index, _sortedTasks);

    // Apply search filter
    if (_currentFilters.searchQuery.isNotEmpty) {
      filtered =
          filtered.where((task) {
            return task.title.toLowerCase().contains(
                  _currentFilters.searchQuery.toLowerCase(),
                ) ||
                task.description.toLowerCase().contains(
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

  void _onFiltersChanged(FilterState newFilters) {
    setState(() {
      _currentFilters = newFilters;
    });
  }

  @override
  void initState() {
    super.initState();
    final state = context.read<AuthBloc>().state;
    if (state is Authenticated) {
      userId = state.user.id;
    }
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 10),
      animationBehavior: AnimationBehavior.preserve,
    )..repeat(reverse: true);

    _expandController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 300),
    );

    _tabController = TabController(length: tabs.length, vsync: this);
    _confettiController = ConfettiController(
      duration: const Duration(seconds: 1),
    );

    _fetchTasks();
  }

  void _toggleTaskList() {
    if (_showAllTasks) {
      _expandController.reverse().then((_) {
        setState(() {
          _showAllTasks = false;
        });
      });
    } else {
      setState(() {
        _showAllTasks = true;
        _expandController.forward();
      });
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    _expandController.dispose();
    _tabController.dispose();
    _confettiController.dispose();

    super.dispose();
  }

  void checkAndTriggerConfetti() => _confettiController.play();
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    if (_loading) {
      return Scaffold(
        body: Center(
          child: CircularProgressIndicator(color: theme.colorScheme.primary),
        ),
      );
    }
    return Scaffold(
      extendBodyBehindAppBar: true,
      resizeToAvoidBottomInset: false,
      body: Stack(
        children: [
          CustomScrollView(
            controller: _scrollController,
            slivers: [
              // Header Section (Stationary)
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 20.0,
                  ).copyWith(top: 130),
                  child: Column(
                    children: [
                      const SizedBox(height: 10),
                      DbHeader(theme: theme, controller: _controller),
                      const SizedBox(height: 20),
                      DbFilters(
                        theme: theme,
                        allTasks: tasks,
                        onFiltersChanged: _onFiltersChanged,
                      ),
                      DbAddButton(theme: theme, onPressed: _showAddTaskDialog),
                    ],
                  ),
                ),
              ),

              // Persistent Tab Bar
              SliverPersistentHeader(
                pinned: true,
                delegate: _SliverAppBarDelegate(
                  DbTabBar(
                    theme: theme,
                    tabController: _tabController,
                    tabs: tabs,
                  ),
                ),
              ),

              // Tasks Section (Affected by tabs and filters)
              SliverToBoxAdapter(
                child: AnimatedBuilder(
                  animation: _tabController,
                  builder: (context, child) {
                    return Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 4.0),
                      child: DbTaskList(
                        scrollController: _scrollController,
                        theme: theme,
                        filteredTasks: _filteredTasks,
                        prioritytask: _priorityTask,
                        showAllTasks: _showAllTasks,
                        toggleTaskList: _toggleTaskList,
                        expandController: _expandController,
                        checkAndTriggerConfetti:
                            () => checkAndTriggerConfetti(),
                        showAddTaskDialog:
                            (task) =>
                                _showAddTaskDialog(task: task, isEdit: true),
                        onDeleteTask: (taskId) async {
                          await deleteTaskOnServer(userId, taskId);
                          setState(
                            () => tasks.removeWhere((t) => t.id == taskId),
                          );
                        },
                        onDeleteSubtask: (subtaskId, taskId) {
                          setState(() {
                            final index = tasks.indexWhere(
                              (t) => t.id == taskId,
                            );
                            if (index != -1) {
                              final task = tasks[index];
                              task.subtasks.removeWhere(
                                (s) => s.id == subtaskId,
                              );
                            }
                          });
                        },
                      ),
                    );
                  },
                ),
              ),

              // Charts Section (Stationary)
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 20.0,
                  ).copyWith(bottom: 20),
                  child: Column(
                    children: [
                      TasksCircularChart(theme: theme, tasks: tasks),
                      const SizedBox(height: 20),
                      TaskDistributionChart(
                        tasks: tasks,
                        navigationToTaskList: widget.onPageChanged,
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
          Align(
            alignment: Alignment.topCenter,
            child: ConfettiWidget(
              confettiController: _confettiController,
              blastDirectionality:
                  BlastDirectionality.explosive, // random direction
              shouldLoop: false,
              emissionFrequency: 0.03,
              numberOfParticles: 50,
              maxBlastForce: 20,
              minBlastForce: 10,
            ),
          ),
        ],
      ),
    );
  }
}

class _SliverAppBarDelegate extends SliverPersistentHeaderDelegate {
  _SliverAppBarDelegate(this._child);

  final Widget _child;

  @override
  double get minExtent => 48.0;
  @override
  double get maxExtent => 48.0;

  @override
  Widget build(
    BuildContext context,
    double shrinkOffset,
    bool overlapsContent,
  ) {
    return _child;
  }

  @override
  bool shouldRebuild(_SliverAppBarDelegate oldDelegate) {
    return false;
  }
}

// Widget _buildTasksList(List<Task> filteredTasks) {
//     if (filteredTasks.isEmpty) {
//       return const EmptyTasks();
//     }

//     final priorityTask = _priorityTask;
//     final remainingTasks =
//         filteredTasks.where((item) => item.id != priorityTask?.id).toList();

//     return Column(
//       children: [
//         if (priorityTask != null)
//           TaskCard(
//             task: priorityTask,
//             onCompleted: () => checkAndTriggerConfetti(),
//             onEdit: () => _showAddTaskDialog(task: priorityTask, isEdit: true),
//             onDelete: () {
//               setState(() {
//                 tasks.removeWhere((t) => t.id == priorityTask.id);
//               });
//             },
//           ),
//         AnimatedSlide(
//           offset: Offset(0, _showAllTasks ? 0 : 0.1),
//           duration: const Duration(milliseconds: 300),
//           curve: Curves.easeOutCubic,
//           child: AnimatedOpacity(
//             opacity: _showAllTasks ? 1.0 : 0.0,
//             duration: const Duration(milliseconds: 200),
//             curve: Curves.easeOut,
//             child: SizeTransition(
//               sizeFactor: _expandController,
//               child: Column(
//                 children:
//                     remainingTasks
//                         .map(
//                           (task) => TaskCard(
//                             onCompleted: () => checkAndTriggerConfetti(),
//                             task: task,
//                             onEdit:
//                                 () => _showAddTaskDialog(
//                                   task: task,
//                                   isEdit: true,
//                                 ),
//                             onDelete: () {
//                               setState(() {
//                                 tasks.removeWhere((t) => t.id == task.id);
//                               });
//                             },
//                           ),
//                         )
//                         .toList(),
//               ),
//             ),
//           ),
//         ),
//         remainingTasks.isNotEmpty
//             ? Container(
//               margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
//               decoration: BoxDecoration(
//                 color: Theme.of(context).dividerColor.withAlpha(50),
//                 borderRadius: BorderRadius.circular(12),
//               ),
//               child: InkWell(
//                 onTap: _toggleTaskList,
//                 borderRadius: BorderRadius.circular(12),
//                 child: Padding(
//                   padding: const EdgeInsets.symmetric(
//                     horizontal: 20,
//                     vertical: 12,
//                   ),
//                   child: Row(
//                     mainAxisAlignment: MainAxisAlignment.center,
//                     children: [
//                       Text(
//                         _showAllTasks
//                             ? 'Collapse'
//                             : 'View All Tasks (${remainingTasks.length})',
//                         style: Theme.of(context).textTheme.labelLarge,
//                       ),
//                       const SizedBox(width: 8),
//                       AnimatedRotation(
//                         turns: _showAllTasks ? 0.5 : 0,
//                         duration: const Duration(milliseconds: 300),
//                         child: Icon(
//                           Icons.expand_more,
//                           color: Theme.of(context).colorScheme.tertiary,
//                         ),
//                       ),
//                     ],
//                   ),
//                 ),
//               ),
//             )
//             : const SizedBox.shrink(),
//         const SizedBox(height: 16),
//       ],
//     );
//   }
