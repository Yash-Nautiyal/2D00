import 'package:flutter/material.dart';
import 'package:confetti/confetti.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:task_app/core/actions/task_actions.dart'
    show
        applyFilters,
        getPriorityTask,
        getSortedTasks,
        showAddTaskDialogWrapper;
import 'package:task_app/core/common/components/custom_loader.dart'
    show AnimatedLoader;
import 'package:task_app/core/common/components/dialog/snackbar_dialog.dart'
    show SnackbarType, showAnimatedSnackbar;
import 'package:task_app/core/data/models/task_model.dart';

import '../widgets/db_tab_bar.dart';
import '../widgets/sections/chart_section.dart';
import '../widgets/sections/task_section.dart';
import '../widgets/sections/header_section.dart';
import '../../presentation/bloc/dashboard_bloc.dart';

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
          debugPrint('Adding new task: ${widget.userId}');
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
                  final tabCounts = List<int>.generate(
                    tabs.length,
                    (index) =>
                        applyFilters(
                          state.alltasks,
                          state.currentFilters,
                          tabIndex: index,
                        ).length,
                  );

                  return CustomScrollView(
                    controller: _scrollController,
                    slivers: [
                      // Header Section (Stationary)
                      HeaderSection(
                        theme: theme,
                        controller: _controller,
                        user: widget.user,
                        allTasks: state.alltasks,
                        currentFilters: state.currentFilters,
                        showAddTaskDialog: _showAddTaskDialog,
                      ),
                      // Persistent Tab Bar
                      SliverPersistentHeader(
                        pinned: true,
                        delegate: _SliverAppBarDelegate(
                          DbTabBar(
                            theme: theme,
                            tabController: _tabController,
                            tabs: tabs,
                            tabCounts: tabCounts,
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
                      TaskSection(
                        userId: widget.userId,
                        tabController: _tabController,
                        scrollController: _scrollController,
                        theme: theme,
                        sortedTasks: sortedTasks,
                        priorityTask: priorityTask,
                        showAllTasks: _showAllTasks,
                        toggleTaskList: _toggleTaskList,
                        showAddTaskDialog: _showAddTaskDialog,
                        expandController: _expandController,
                      ),
                      // Charts Section (Stationary)
                      ChartSection(
                        theme: theme,
                        tasks: state.alltasks,
                        onPageChanged: widget.onPageChanged,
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
    return oldDelegate._child != _child;
  }
}
