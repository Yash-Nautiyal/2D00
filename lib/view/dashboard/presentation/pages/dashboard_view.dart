import 'package:confetti/confetti.dart';
import 'package:flutter/material.dart';
import 'package:task_app/core/common/actions/task_actions.dart';
import 'package:task_app/core/common/test_tasks.dart';
import 'package:task_app/view/dashboard/domain/entities/task_model.dart';

import 'package:task_app/view/dashboard/presentation/widgets/db_add_button.dart';
import 'package:task_app/view/dashboard/presentation/widgets/db_filters.dart';
import 'package:task_app/view/dashboard/presentation/widgets/db_header.dart';
import 'package:task_app/view/dashboard/presentation/widgets/db_tab_bar.dart';
import 'package:task_app/view/dashboard/presentation/widgets/charts/task_distribution_chart.dart';
import 'package:task_app/view/dashboard/presentation/widgets/charts/tasks_circular_chart.dart';
import 'package:task_app/view/dashboard/presentation/widgets/task_list.dart';
import 'package:supabase_flutter/supabase_flutter.dart';     
import 'package:flutter_bloc/flutter_bloc.dart';             
import 'package:task_app/core/common/bloc/auth_cubit.dart';  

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
  // Sample tasks

    Future<List<Task>> _fetchUserTasks() async {
    final user = context.read<AuthCubit>().state;
    final userId = user?.id;
    if (userId == null) return [];

    final response = await Supabase.instance.client
        .rpc('get_user_tasks', params: {'uid': userId});

    if (response.error != null || response.data == null) return [];

    return (response.data as List)
        .map((t) => Task.fromJson(t as Map<String, dynamic>))
        .toList();
  }

  Future<void> _createTaskOnServer(Task task) async {
  final uid = context.read<AuthCubit>().state?.id;
  if (uid != null) {
    await Supabase.instance.client.rpc(
      'add_task',
      params: {'uid': uid, 't': task.toJson()},
    );
  }
}

Future<void> _updateTaskOnServer(Task task) async {
  final uid = context.read<AuthCubit>().state?.id;
  if (uid != null) {
    await Supabase.instance.client.rpc(
      'update_task',
      params: {'uid': uid, 't': task.toJson()},
    );
  }
}

Future<void> _deleteTaskOnServer(String taskId) async {
  final uid = context.read<AuthCubit>().state?.id;
  if (uid != null) {
    await Supabase.instance.client.rpc(
      'delete_task',
      params: {'uid': uid, 'tid': taskId},
    );
  }
}



  List<Task> get _sortedTasks {
    return List<Task>.from(tasks)..sort((a, b) {
      // First sort by priority
      int priorityCompare = b.priority.index.compareTo(a.priority.index);
      if (priorityCompare != 0) return priorityCompare;

      // Then sort by due date
      int dateCompare = a.dueDate.compareTo(b.dueDate);
      if (dateCompare != 0) return dateCompare;

      // Finally sort by due time
      return (a.dueTime.hour * 60 + a.dueTime.minute).compareTo(
        b.dueTime.hour * 60 + b.dueTime.minute,
      );
    });
  }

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

  Task? get _priorityTask {
    if (_filteredTasks.isEmpty) return null;
    return _filteredTasks.first;
  }

  // Get filtered tasks based on selected tab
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
              await _updateTaskOnServer(task);
              tasks[index] = task;
            }
          } else {
            await _createTaskOnServer(task);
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

    _fetchUserTasks().then((list) {
      setState(() {
        tasks = list;
        _loading = false;
      });
    });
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
          child: CircularProgressIndicator(
            color: theme.colorScheme.primary,
          ),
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
                      child: TaskList(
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
                        onDeleteTask: (task) async {
                          await _deleteTaskOnServer(task.id);
                          setState(() => tasks.removeWhere((t) => t.id == task.id));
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
                      TasksCircularChart(theme: theme),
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

Future<bool> showDeleteDialog(BuildContext context, String itemType) async {
  return await showDialog<bool>(
        context: context,
        barrierDismissible: true,
        builder: (BuildContext context) {
          final theme = Theme.of(context);

          return AlertDialog(
            backgroundColor: theme.dialogBackgroundColor,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(20),
            ),
            elevation: 10,
            title: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: Colors.red.shade100,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Icon(
                    Icons.warning_amber_rounded,
                    color: Colors.red.shade600,
                    size: 24,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    'Delete $itemType',
                    style: theme.textTheme.titleLarge?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ],
            ),
            content: Text(
              'Are you sure you want to delete this $itemType? This action cannot be undone.',
              style: theme.textTheme.bodyLarge?.copyWith(
                color: theme.colorScheme.onSurface.withOpacity(0.8),
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(context).pop(false),
                style: TextButton.styleFrom(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 20,
                    vertical: 12,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
                child: Text(
                  'Cancel',
                  style: TextStyle(
                    color: theme.colorScheme.onSurface.withOpacity(0.7),
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              ElevatedButton(
                onPressed: () => Navigator.of(context).pop(true),
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.red.shade500,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 20,
                    vertical: 12,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                  elevation: 2,
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.delete_outline, size: 18),
                    const SizedBox(width: 6),
                    Text(
                      'Delete',
                      style: TextStyle(fontWeight: FontWeight.w600),
                    ),
                  ],
                ),
              ),
            ],
          );
        },
      ) ??
      false;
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
