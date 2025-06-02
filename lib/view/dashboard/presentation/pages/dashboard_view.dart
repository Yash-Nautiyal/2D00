import 'package:flutter/material.dart';
import 'package:task_app/core/common/components/home_appbar.dart';
import 'package:task_app/view/dashboard/domain/entities/task_model.dart';
import 'package:task_app/view/dashboard/presentation/widgets/add_task_dialog.dart';
import 'package:task_app/view/dashboard/presentation/widgets/db_add_button.dart';
import 'package:task_app/view/dashboard/presentation/widgets/db_filters.dart';
import 'package:task_app/view/dashboard/presentation/widgets/db_header.dart';
import 'package:task_app/view/dashboard/presentation/widgets/db_tab_bar.dart';
import 'package:task_app/view/dashboard/presentation/widgets/distribution_chart.dart';
import 'package:task_app/view/dashboard/presentation/widgets/empty_tasks.dart';
import 'package:task_app/view/dashboard/presentation/widgets/task_card.dart';
import 'package:task_app/view/dashboard/presentation/widgets/tasks_chart.dart';

class DashboardView extends StatefulWidget {
  const DashboardView({super.key});

  @override
  State<DashboardView> createState() => _DashboardViewState();
}

class _DashboardViewState extends State<DashboardView>
    with TickerProviderStateMixin {
  late AnimationController _controller;
  late TabController _tabController;
  late AnimationController _expandController;
  final tabs = ['Today', 'Tomorrow', 'This Week', 'This Month', 'Completed'];
  bool _showAllTasks = false;

  // Sample tasks
  final List<Task> _tasks = [
    Task(
      id: '1',
      title: 'Complete Project Documentation',
      description:
          'Write comprehensive documentation for the Flutter project including setup instructions and architecture overview.',
      dueDate: DateTime.now().add(const Duration(days: 2)),
      dueTime: const TimeOfDay(hour: 17, minute: 0),
      priority: TaskPriority.high,
      status: TaskStatus.inProgress,
      subtasks: [
        SubTask(id: '1.1', title: 'Write Setup Guide', isCompleted: true),
        SubTask(id: '1.2', title: 'Document Architecture'),
        SubTask(id: '1.3', title: 'Add API Documentation'),
      ],
      tags: ['documentation', 'project'],
    ),
    Task(
      id: '2',
      title: 'Design Review Meeting',
      description:
          'Review new UI designs with the design team and gather feedback.',
      dueDate: DateTime.now(),
      dueTime: const TimeOfDay(hour: 14, minute: 30),
      priority: TaskPriority.medium,
      status: TaskStatus.todo,
      tags: ['meeting', 'design'],
    ),
    Task(
      id: '3',
      title: 'Bug Fixes',
      description: 'Address reported bugs in the latest release.',
      dueDate: DateTime.now().add(const Duration(days: 1)),
      dueTime: const TimeOfDay(hour: 16, minute: 0),
      priority: TaskPriority.high,
      status: TaskStatus.overdue,
      subtasks: [
        SubTask(id: '3.1', title: 'Fix Navigation Issue'),
        SubTask(id: '3.2', title: 'Resolve State Management Bug'),
      ],
      tags: ['bug', 'urgent'],
    ),
    Task(
      id: '4',
      title: 'General Meeting',
      description: 'Weekly team sync meeting.',
      dueDate: DateTime.now().add(const Duration(days: 1)),
      dueTime: const TimeOfDay(hour: 9, minute: 0),
      priority: TaskPriority.medium,
      status: TaskStatus.completed,
      tags: ['meeting'],
    ),
    Task(
      id: '5',
      title: 'Plan Execution',
      description: 'Execute the quarterly plan.',
      dueDate: DateTime.now().add(const Duration(days: 3)),
      dueTime: const TimeOfDay(hour: 12, minute: 0),
      priority: TaskPriority.high,
      status: TaskStatus.todo,
      tags: ['planning'],
    ),
    Task(
      id: '6',
      title: 'Plan Execution 2',
      description: 'Execute the quarterly plan.',
      dueDate: DateTime.now().add(const Duration(days: 3)),
      dueTime: const TimeOfDay(hour: 12, minute: 0),
      priority: TaskPriority.high,
      status: TaskStatus.overdue,
      tags: ['planning'],
    ),
    Task(
      id: '7',
      title: 'Plan Execution 3',
      description: 'Execute the quarterly plan.',
      dueDate: DateTime.now().add(const Duration(days: 7)),
      dueTime: const TimeOfDay(hour: 12, minute: 0),
      priority: TaskPriority.high,
      status: TaskStatus.inProgress,
      tags: ['planning'],
    ),
  ];

  List<Task> get _sortedTasks {
    return List<Task>.from(_tasks)..sort((a, b) {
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
    if (_tasks.isEmpty) return null;
    return _sortedTasks.first;
  }

  // Get filtered tasks based on selected tab
  List<Task> _getFilteredTasks(int tabIndex) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final tomorrow = today.add(const Duration(days: 1));
    final weekEnd = today.add(const Duration(days: 7));
    final monthEnd = DateTime(now.year, now.month + 1, now.day);

    switch (tabIndex) {
      case 0: // Today
        return _sortedTasks.where((task) {
          final taskDate = DateTime(
            task.dueDate.year,
            task.dueDate.month,
            task.dueDate.day,
          );
          return taskDate == today && task.status != TaskStatus.completed;
        }).toList();
      case 1: // Tomorrow
        return _sortedTasks.where((task) {
          final taskDate = DateTime(
            task.dueDate.year,
            task.dueDate.month,
            task.dueDate.day,
          );
          return taskDate == tomorrow && task.status != TaskStatus.completed;
        }).toList();
      case 2: // This Week
        return _sortedTasks.where((task) {
          return task.dueDate.isBefore(weekEnd) &&
              task.dueDate.isAfter(today.subtract(const Duration(days: 1))) &&
              task.status != TaskStatus.completed;
        }).toList();
      case 3: // This Month
        return _sortedTasks.where((task) {
          return task.dueDate.isBefore(monthEnd) &&
              task.dueDate.isAfter(today.subtract(const Duration(days: 1))) &&
              task.status != TaskStatus.completed;
        }).toList();
      case 4: // Completed
        return _sortedTasks
            .where((task) => task.status == TaskStatus.completed)
            .toList();
      default:
        return _sortedTasks;
    }
  }

  void _showAddTaskDialog() {
    showDialog(
      context: context,
      barrierDismissible: false,

      builder:
          (context) => AddTaskDialog(
            theme: Theme.of(context),
            onTaskCreated: (task) {
              setState(() {
                _tasks.add(task);
              });

              // Optional: Show success message
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text('Task "${task.title}" created successfully!'),
                  backgroundColor: Colors.green,
                  behavior: SnackBarBehavior.floating,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
              );
            },
          ),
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
    super.dispose();
  }

  Widget _buildTasksList(List<Task> filteredTasks) {
    if (filteredTasks.isEmpty) {
      return const EmptyTasks();
    }

    final priorityTask = _priorityTask;

    return Column(
      children: [
        if (priorityTask != null)
          TaskCard(task: priorityTask, onEdit: () {}, onDelete: () {}),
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
                            task: task,
                            onEdit: () {},
                            onDelete: () {},
                          ),
                        )
                        .toList(),
              ),
            ),
          ),
        ),
        Container(
          margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          decoration: BoxDecoration(
            color: Theme.of(context).dividerColor.withAlpha(50),
            borderRadius: BorderRadius.circular(12),
          ),
          child: InkWell(
            onTap: _toggleTaskList,
            borderRadius: BorderRadius.circular(12),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    _showAllTasks ? 'Collapse' : 'View All Tasks',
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
        ),
        const SizedBox(height: 16),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      extendBodyBehindAppBar: true,
      appBar: HomeAppBar(theme: theme, dashboardPage: true),
      body: CustomScrollView(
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
              DbTabBar(theme: theme, tabController: _tabController, tabs: tabs),
            ),
          ),

          // Tasks Section (Affected by tabs)
          SliverToBoxAdapter(
            child: AnimatedBuilder(
              animation: _tabController,
              builder: (context, child) {
                final filteredTasks = _getFilteredTasks(_tabController.index);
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
                  TaskDistributionChart(tasks: _tasks),
                ],
              ),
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
