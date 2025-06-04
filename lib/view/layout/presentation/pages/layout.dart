import 'package:flutter/material.dart';
import 'package:task_app/core/common/components/home_appbar.dart';
import 'package:task_app/view/dashboard/presentation/pages/dashboard_view.dart';
import 'package:task_app/view/taskList/presentation/pages/task_list.dart';

class Layout extends StatefulWidget {
  const Layout({super.key});

  @override
  State<Layout> createState() => _LayoutState();
}

class _LayoutState extends State<Layout> {
  int _currentIndex = 0;

  late final List<Widget> _pages;
  String? _highlightedTaskId;

  void _onPageChanged(int index, String? taskId) {
    print('$taskId taskId laypout.dart');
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
    _pages = [
      DashboardView(onPageChanged: _onPageChanged),
      const TaskList(highlightTaskId: null),
    ];
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    // Always update TaskList when page changes or highlight changes
    if (_currentIndex == 1) {
      _pages[1] = TaskList(highlightTaskId: _highlightedTaskId);
    }
    return Scaffold(
      extendBodyBehindAppBar: true,
      appBar: HomeAppBar(
        theme: theme,
        dashboardPage: true,
        currentIndex: _currentIndex,
        onPageChanged: _onPageChanged,
      ),
      body: _pages[_currentIndex],
    );
  }
}
