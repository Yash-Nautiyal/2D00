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
import 'package:task_app/view/dashboard/presentation/widgets/empty_tasks.dart';
import 'package:task_app/view/dashboard/presentation/widgets/task_card.dart';
import 'package:task_app/view/dashboard/presentation/widgets/charts/tasks_chart.dart';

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

  // Sample tasks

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

  Task? get _priorityTask {
    if (tasks.isEmpty) return null;
    final filteredTasks = getFilteredTasks(_tabController.index, _sortedTasks);
    if (filteredTasks.isEmpty) return null;
    return filteredTasks.first;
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
              tasks[index] = task;
            }
          } else {
            tasks.add(task);
          }
        });
      },
    );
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

  Widget _buildTasksList(List<Task> filteredTasks) {
    if (filteredTasks.isEmpty) {
      return const EmptyTasks();
    }

    final priorityTask = _priorityTask;
    filteredTasks.removeWhere((item) => item.id == priorityTask?.id);
    return Column(
      children: [
        if (priorityTask != null)
          TaskCard(
            task: priorityTask,
            onCompleted: () => checkAndTriggerConfetti(),
            onEdit: () => _showAddTaskDialog(task: priorityTask, isEdit: true),
            onDelete: () {},
          ),
        AnimatedSlide(
          offset: Offset(0, _showAllTasks ? 0 : 0.1),
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOutCubic,
          child: AnimatedOpacity(
            opacity: _showAllTasks ? 1.0 : 0.0,
            duration: const Duration(milliseconds: 200),
            curve: Curves.easeOut,
            child: SizeTransition(
              sizeFactor: _expandController,
              child: Column(
                children:
                    filteredTasks
                        .map(
                          (task) => TaskCard(
                            onCompleted: () => checkAndTriggerConfetti(),
                            task: task,
                            onEdit:
                                () => _showAddTaskDialog(
                                  task: priorityTask,
                                  isEdit: true,
                                ),
                            onDelete: () {},
                          ),
                        )
                        .toList(),
              ),
            ),
          ),
        ),
        filteredTasks.isNotEmpty
            ? Container(
              margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              decoration: BoxDecoration(
                color: Theme.of(context).dividerColor.withAlpha(50),
                borderRadius: BorderRadius.circular(12),
              ),
              child: InkWell(
                onTap: _toggleTaskList,
                borderRadius: BorderRadius.circular(12),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 20,
                    vertical: 12,
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        _showAllTasks
                            ? 'Collapse'
                            : 'View All Tasks (${filteredTasks.length})',
                        style: Theme.of(context).textTheme.labelLarge,
                      ),
                      const SizedBox(width: 8),
                      AnimatedRotation(
                        turns: _showAllTasks ? 0.5 : 0,
                        duration: const Duration(milliseconds: 300),
                        child: Icon(
                          Icons.expand_more,
                          color: Theme.of(context).colorScheme.tertiary,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            )
            : const SizedBox.shrink(),
        const SizedBox(height: 16),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      extendBodyBehindAppBar: true,
      body: Stack(
        children: [
          CustomScrollView(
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
                      DbFilters(theme: theme),
                      const SizedBox(height: 20),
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

              // Tasks Section (Affected by tabs)
              SliverToBoxAdapter(
                child: AnimatedBuilder(
                  animation: _tabController,
                  builder: (context, child) {
                    final filteredTasks = getFilteredTasks(
                      _tabController.index,
                      _sortedTasks,
                    );
                    return Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 4.0),
                      child: _buildTasksList(filteredTasks),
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
                      TasksChart(theme: theme),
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
