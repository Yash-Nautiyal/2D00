import 'package:flutter/material.dart';
import 'package:task_app/core/common/components/home_appbar.dart';
import 'package:task_app/view/dashboard/presentation/pages/dashboard_view.dart';

class Layout extends StatefulWidget {
  const Layout({super.key});

  @override
  State<Layout> createState() => _LayoutState();
}

class _LayoutState extends State<Layout> {
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      extendBodyBehindAppBar: true,
      appBar: HomeAppBar(theme: theme, dashboardPage: true),
      //
      body: DashboardView(),
    );
  }
}
