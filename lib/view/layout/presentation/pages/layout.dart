import 'dart:async';

import 'package:custom_refresh_indicator/custom_refresh_indicator.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart' show BlocProvider, ReadContext;
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:task_app/core/common/components/home_appbar.dart';
import 'package:task_app/core/data/models/task_filter.dart';
import 'package:task_app/core/data/repositories/task_repository_impl.dart';
import 'package:task_app/view/auth/presentation/bloc/auth_bloc.dart';
import 'package:task_app/view/dashboard/presentation/bloc/dashboard_bloc.dart';
import 'package:task_app/view/dashboard/presentation/pages/dashboard_view.dart';
import 'package:task_app/view/taskList/presentation/pages/task_list.dart';

class Layout extends StatefulWidget {
  final int initialIndex;
  final String? initialHighlightTaskId;

  const Layout({
    super.key,
    this.initialIndex = 0,
    this.initialHighlightTaskId,
  });

  @override
  State<Layout> createState() => _LayoutState();
}

class _LayoutState extends State<Layout> {
  final _taskRepository = TaskRepositoryImpl();
  late int _currentIndex;
  late final List<Widget> _pages;
  String? _highlightedTaskId;
  late String userId = '';
  User? user;
  late DashboardBloc _dashboardBloc;
  void _onPageChanged(int index, String? taskId) {
    setState(() {
      if (taskId != null) {
        _highlightedTaskId = taskId;
      } else {
        _highlightedTaskId = null;
      }
      _currentIndex = index;
    });
  }

  @override
  void initState() {
    super.initState();
    _currentIndex = widget.initialIndex;
    _highlightedTaskId = widget.initialHighlightTaskId;
    _dashboardBloc = DashboardBloc(taskRepository: _taskRepository);
    _pages = [
      DashboardView(onPageChanged: _onPageChanged, userId: userId, user: user),
      TaskList(highlightTaskId: null, userId: userId),
    ];
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final auth = context.read<AuthBloc>().state;
      if (auth is Authenticated) {
        user = auth.user;
        userId = auth.user.id;
        setState(() {
          _pages[0] = DashboardView(
            onPageChanged: _onPageChanged,
            userId: userId,
            user: user,
          );
          _pages[1] = TaskList(highlightTaskId: null, userId: userId);
        });
        _dashboardBloc.add(DashboardLoadTasksEvent(userId: userId));
      }
    });
  }

  // @override
  // void didChangeDependencies() {
  //   super.didChangeDependencies();
  //   final authState = context.read<AuthBloc>().state;
  //   if (authState is Authenticated) {
  //     userId = authState.user.id;
  //     _pages[0] = DashboardView(onPageChanged: _onPageChanged, userId: userId);
  //     _dashboardBloc.add(DashboardLoadTasksEvent(userId: userId));
  //   }
  // }

  @override
  void dispose() {
    _dashboardBloc.close();
    super.dispose();
  }

  Future<void> _refreshTasks() async {
    if (userId.isEmpty) return;

    final completer = Completer<void>();
    late final StreamSubscription<DashboardState> subscription;

    subscription = _dashboardBloc.stream.listen((state) {
      if (state is DashboardDataLoadedState ||
          state is DashboardDataErrorState) {
        if (!completer.isCompleted) {
          completer.complete();
        }
        subscription.cancel();
      }
    });

    _dashboardBloc.add(DashboardUpdateFiltersEvent(filters: FilterState()));
    _dashboardBloc.add(DashboardLoadTasksEvent(userId: userId));

    await completer.future.timeout(
      const Duration(seconds: 10),
      onTimeout: () {
        subscription.cancel();
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    // Always update TaskList when page changes or highlight changes
    if (_currentIndex == 1) {
      _pages[1] = TaskList(highlightTaskId: _highlightedTaskId, userId: userId);
    } else if (_currentIndex == 0) {
      _pages[0] = DashboardView(
        onPageChanged: _onPageChanged,
        userId: userId,
        user: user,
      );
    }
    return BlocProvider.value(
      value: _dashboardBloc,
      child: ScrollConfiguration(
        behavior: const MaterialScrollBehavior().copyWith(overscroll: false),
        child: CustomMaterialIndicator(
          onRefresh: _refreshTasks,
          child: Scaffold(
            extendBodyBehindAppBar: true,
            appBar: HomeAppBar(
              theme: theme,
              dashboardPage: true,
              currentIndex: _currentIndex,
              onPageChanged: _onPageChanged,
            ),
            body: _pages[_currentIndex],
          ),
        ),
      ),
    );
  }
}
