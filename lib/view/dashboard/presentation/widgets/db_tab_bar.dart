import 'package:flutter/material.dart';

class DbTabBar extends StatelessWidget {
  const DbTabBar({
    super.key,
    required this.theme,
    required this.tabController,
    required this.tabs,
  });

  final ThemeData theme;
  final TabController tabController;
  final List<String> tabs;

  @override
  Widget build(BuildContext context) {
    return Container(
      color: theme.scaffoldBackgroundColor,
      child: TabBar(
        controller: tabController,
        isScrollable: true,
        tabAlignment: TabAlignment.center,
        labelStyle: theme.textTheme.labelLarge?.copyWith(
          color: theme.colorScheme.tertiary,
        ),
        unselectedLabelColor: theme.disabledColor,
        indicatorSize: TabBarIndicatorSize.label,
        dividerColor: Colors.transparent,
        indicator: UnderlineTabIndicator(
          borderSide: BorderSide(width: 2, color: theme.colorScheme.tertiary),
          insets: const EdgeInsets.symmetric(horizontal: 4),
        ),
        tabs: [
          ...tabs.map(
            (e) => Padding(
              padding: const EdgeInsets.symmetric(horizontal: 4),
              child: Tab(text: e),
            ),
          ),
        ],
      ),
    );
  }
}
