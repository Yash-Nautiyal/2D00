import 'package:confetti/confetti.dart';
import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:task_app/core/actions/task_actions.dart'
    show getPriorityTask, getSortedTasks, showAddTaskDialogWrapper;
import 'package:task_app/core/common/components/custom_loader.dart'
    show AnimatedLoader;
import 'package:task_app/core/common/components/dialog/snackbar_dialog.dart'
    show SnackbarType, showAnimatedSnackbar;
import 'package:task_app/core/data/models/task_model.dart';
import 'package:task_app/view/dashboard/presentation/bloc/dashboard_bloc.dart';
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
  final String userId;
  final User? user;
  const DashboardView({
    super.key,
    required this.onPageChanged,
    required this.user,
    required this.userId,
  });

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
  final _scrollController = ScrollController();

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
            DashboardUpdateTaskEvent(userId: widget.userId, task: createdTask),
          );
        } else {
          print('Adding new task: ${widget.userId}');
          // Tell the bloc to add a brand-new task
          context.read<DashboardBloc>().add(
            DashboardAddTaskEvent(userId: widget.userId, task: createdTask),
          );
        }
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

    final blocState = context.read<DashboardBloc>().state;
    int initialTabIndex = 0;
    if (blocState is DashboardDataLoadedState) {
      initialTabIndex = blocState.currentTaskIndex;
    }
    _tabController = TabController(
      length: tabs.length,
      vsync: this,
      initialIndex: initialTabIndex,
    );

    _confettiController = ConfettiController(
      duration: const Duration(milliseconds: 500),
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

  void _triggerConfetti() => _confettiController.play();
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return BlocListener<DashboardBloc, DashboardState>(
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
      child: Scaffold(
        extendBodyBehindAppBar: true,
        resizeToAvoidBottomInset: false,
        body: Stack(
          children: [
            BlocBuilder<DashboardBloc, DashboardState>(
              buildWhen:
                  (previous, current) => current is! DashboardListenState,
              builder: (context, state) {
                if (state is DashboardLoadingState) {
                  return Center(child: AnimatedLoader());
                }
                if (state is DashboardDataLoadedState) {
                  Task? priorityTask = getPriorityTask(state.filteredTasks);
                  List<Task> sortedTasks = getSortedTasks(state.filteredTasks);

                  return CustomScrollView(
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
                              DbHeader(
                                theme: theme,
                                controller: _controller,
                                userFirstName:
                                    widget.user != null
                                        ? '${widget.user?.userMetadata?['display_name'].toString().split(' ')[0].toString()}'
                                        : '',
                              ),
                              const SizedBox(height: 20),
                              DbFilters(
                                theme: theme,
                                allTasks: state.alltasks,
                                currentFilters: state.currentFilters,
                                onFiltersChanged: (newFilters) {
                                  context.read<DashboardBloc>().add(
                                    DashboardUpdateFiltersEvent(
                                      filters: newFilters,
                                    ),
                                  );
                                },
                              ),
                              DbAddButton(
                                theme: theme,
                                onPressed: _showAddTaskDialog,
                              ),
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
                            onTabSelected: (index) {
                              context.read<DashboardBloc>().add(
                                DashboardTabChangedEvent(tabIndex: index),
                              );
                              if (_showAllTasks) {
                                _expandController.reverse().then((_) {
                                  setState(() {
                                    _showAllTasks = false;
                                  });
                                });
                              }
                            },
                          ),
                        ),
                      ),

                      // Tasks Section (Affected by tabs and filters)
                      SliverToBoxAdapter(
                        child: AnimatedBuilder(
                          animation: _tabController,
                          builder: (context, child) {
                            return Padding(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 4.0,
                              ),
                              child: DbTaskList(
                                scrollController: _scrollController,
                                theme: theme,
                                filteredTasks: sortedTasks,
                                prioritytask: priorityTask,
                                showAllTasks: _showAllTasks,
                                toggleTaskList: _toggleTaskList,
                                expandController: _expandController,
                                showAddTaskDialog:
                                    (task) => _showAddTaskDialog(
                                      task: task,
                                      isEdit: true,
                                    ),
                                onDeleteTask: (taskId) async {
                                  context.read<DashboardBloc>().add(
                                    DashboardDeleteTaskEvent(
                                      taskId: taskId,
                                      userId: widget.userId,
                                    ),
                                  );
                                },
                                onCompleteTask: (taskId, value) {
                                  context.read<DashboardBloc>().add(
                                    DashboardUpdateTaskStatusEvent(
                                      taskId: taskId,
                                      userId: widget.userId,
                                      isCompleted: value,
                                    ),
                                  );
                                },
                                onCompleteSubtask: (
                                  taskId,
                                  subTaskId,
                                  isCompleted,
                                ) {
                                  context.read<DashboardBloc>().add(
                                    DashboardUpdateSubTaskStatusEvent(
                                      taskId: taskId,
                                      subtaskId: subTaskId,
                                      userId: widget.userId,
                                      isCompleted: isCompleted,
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
                              TasksCircularChart(
                                theme: theme,
                                tasks: state.alltasks,
                              ),
                              const SizedBox(height: 20),
                              TaskDistributionChart(
                                tasks: state.alltasks,
                                navigationToTaskList: widget.onPageChanged,
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  );
                }
                return Container();
              },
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
