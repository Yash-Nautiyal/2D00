import 'package:flutter/material.dart';
import 'package:task_app/view/dashboard/domain/entities/task_model.dart';
import 'package:task_app/view/dashboard/presentation/widgets/calendar_chart.dart';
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
  DateTime _selectedDate = DateTime.now();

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
      id: '5',
      title: 'Plan Execution',
      description: 'Execute the quarterly plan.',
      dueDate: DateTime.now().add(const Duration(days: 3)),
      dueTime: const TimeOfDay(hour: 12, minute: 0),
      priority: TaskPriority.high,
      status: TaskStatus.overdue,
      tags: ['planning'],
    ),
    Task(
      id: '5',
      title: 'Plan Execution',
      description: 'Execute the quarterly plan.',
      dueDate: DateTime.now().add(const Duration(days: 3)),
      dueTime: const TimeOfDay(hour: 12, minute: 0),
      priority: TaskPriority.high,
      status: TaskStatus.completed,
      tags: ['planning'],
    ),
    Task(
      id: '5',
      title: 'Plan Execution',
      description: 'Execute the quarterly plan.',
      dueDate: DateTime.now().add(const Duration(days: 3)),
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

  List<Task> get _selectedDateTasks {
    return _tasks
        .where(
          (task) =>
              task.dueDate.year == _selectedDate.year &&
              task.dueDate.month == _selectedDate.month &&
              task.dueDate.day == _selectedDate.day,
        )
        .toList()
      ..sort((a, b) {
        return (a.dueTime.hour * 60 + a.dueTime.minute).compareTo(
          b.dueTime.hour * 60 + b.dueTime.minute,
        );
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

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return NestedScrollView(
      headerSliverBuilder:
          (context, innerBoxIsScrolled) => [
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
                    DbAddButton(theme: theme),
                  ],
                ),
              ),
            ),
            SliverOverlapAbsorber(
              handle: NestedScrollView.sliverOverlapAbsorberHandleFor(context),
              sliver: SliverPersistentHeader(
                pinned: true,
                delegate: _SliverAppBarDelegate(
                  DbTabBar(
                    theme: theme,
                    tabController: _tabController,
                    tabs: tabs,
                  ),
                ),
              ),
            ),
          ],
      body: TabBarView(
        controller: _tabController,
        children: [
          // ignore: unused_local_variable
          for (final tab in tabs)
            Builder(
              builder: (BuildContext context) {
                return CustomScrollView(
                  slivers: [
                    SliverOverlapInjector(
                      handle: NestedScrollView.sliverOverlapAbsorberHandleFor(
                        context,
                      ),
                    ),
                    SliverToBoxAdapter(
                      child:
                          _tasks.isEmpty
                              ? const EmptyTasks()
                              : Column(
                                children: [
                                  if (_priorityTask != null)
                                    TaskCard(
                                      task: _priorityTask!,
                                      onEdit: () {},
                                      onDelete: () {},
                                    ),
                                  AnimatedSlide(
                                    offset: Offset(0, _showAllTasks ? 0 : 0.1),
                                    duration: const Duration(milliseconds: 300),
                                    curve: Curves.easeOutCubic,
                                    child: AnimatedOpacity(
                                      opacity: _showAllTasks ? 1.0 : 0.0,
                                      duration: const Duration(
                                        milliseconds: 200,
                                      ),
                                      curve: Curves.easeOut,
                                      child: SizeTransition(
                                        sizeFactor: _expandController,
                                        child: Column(
                                          children:
                                              _sortedTasks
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
                                    margin: const EdgeInsets.symmetric(
                                      horizontal: 16,
                                      vertical: 8,
                                    ),
                                    decoration: BoxDecoration(
                                      color: theme.dividerColor.withAlpha(50),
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
                                          mainAxisAlignment:
                                              MainAxisAlignment.center,
                                          children: [
                                            Text(
                                              _showAllTasks
                                                  ? 'Collapse'
                                                  : 'View All Tasks',
                                              style: theme.textTheme.labelLarge,
                                            ),
                                            const SizedBox(width: 8),
                                            AnimatedRotation(
                                              turns: _showAllTasks ? 0.5 : 0,
                                              duration: const Duration(
                                                milliseconds: 300,
                                              ),
                                              child: Icon(
                                                Icons.expand_more,
                                                color:
                                                    theme.colorScheme.tertiary,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ),
                                  ),
                                  const SizedBox(height: 16),
                                ],
                              ),
                    ),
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
                );
              },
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
