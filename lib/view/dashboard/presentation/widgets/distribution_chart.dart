import 'dart:math' show max, min;

import 'package:flutter/material.dart';
import 'package:intl/intl.dart' as intl;
import 'package:syncfusion_flutter_charts/charts.dart';
import 'package:task_app/core/common/components/animated_toggle_button.dart';
import 'package:task_app/view/dashboard/domain/entities/task_model.dart';
import 'package:task_app/view/dashboard/presentation/widgets/calender_distribution.dart';

// Chart Data Model
class ChartData {
  ChartData(
    this.period,
    this.todo,
    this.inProgress,
    this.completed,
    this.overdue,
    this.date, // Add date field for better data handling
  );

  final String period;
  final double todo;
  final double inProgress;
  final double completed;
  final double overdue;
  final DateTime date;
}

enum ChartViewType { week, month }

class TaskDistributionChart extends StatefulWidget {
  final List<Task> tasks;
  final ChartViewType initialView;
  final EdgeInsetsGeometry? padding;
  final bool showToggle;
  final String? customTitle;
  final String? customSubtitle;

  const TaskDistributionChart({
    super.key,
    required this.tasks,
    this.initialView = ChartViewType.week,
    this.padding,
    this.showToggle = true,
    this.customTitle,
    this.customSubtitle,
  });

  @override
  State<TaskDistributionChart> createState() => _TaskDistributionChartState();
}

class _TaskDistributionChartState extends State<TaskDistributionChart>
    with TickerProviderStateMixin {
  late ChartViewType currentView;
  int _startIndex = 0;
  late AnimationController _viewTransitionController;
  late AnimationController _legendAnimationController;
  late Animation<double> _fadeAnimation;
  late Animation<Offset> _slideAnimation;

  // Track series visibility for smooth animations
  final Map<String, bool> _seriesVisibility = {
    'To Do': true,
    'In Progress': true,
    'Completed': true,
    'Overdue': true,
  };

  @override
  void initState() {
    super.initState();
    currentView = widget.initialView;

    // Initialize animation controllers
    _viewTransitionController = AnimationController(
      duration: const Duration(milliseconds: 800),
      vsync: this,
    );

    _legendAnimationController = AnimationController(
      duration: const Duration(milliseconds: 400),
      vsync: this,
    );

    _fadeAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(
        parent: _viewTransitionController,
        curve: Curves.easeInOutCubic,
      ),
    );

    _slideAnimation = Tween<Offset>(
      begin: const Offset(0, 0.1),
      end: Offset.zero,
    ).animate(
      CurvedAnimation(
        parent: _viewTransitionController,
        curve: Curves.easeOutCubic,
      ),
    );

    _viewTransitionController.forward();
  }

  @override
  void dispose() {
    _viewTransitionController.dispose();
    _legendAnimationController.dispose();
    super.dispose();
  }

  // Get window size based on screen width
  int get _windowSize {
    final w = MediaQuery.of(context).size.width;
    return currentView == ChartViewType.week
        ? (w < 360 ? 3 : 7)
        : (w < 360 ? 3 : 7); // Can adjust for monthly view as needed
  }

  // Get Chart Data based on view type
  List<ChartData> _getChartData() {
    switch (currentView) {
      case ChartViewType.week:
        return _getWeeklyChartData();
      case ChartViewType.month:
        return _getDailyChartData();
    }
  }

  List<ChartData> _getWeeklyChartData() {
    final now = DateTime.now();
    final weekStart = now.subtract(Duration(days: now.weekday - 1));

    List<ChartData> chartData = [];

    for (int i = 0; i < 7; i++) {
      final date = weekStart.add(Duration(days: i));
      final dayTasks =
          widget.tasks
              .where(
                (task) =>
                    task.dueDate.year == date.year &&
                    task.dueDate.month == date.month &&
                    task.dueDate.day == date.day,
              )
              .toList();

      // Format: "21\nFri"
      final dayName = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'][i];
      final dateLabel = '${date.day}\n$dayName';

      chartData.add(
        ChartData(
          dateLabel,
          dayTasks.where((t) => t.status == TaskStatus.todo).length.toDouble(),
          dayTasks
              .where((t) => t.status == TaskStatus.inProgress)
              .length
              .toDouble(),
          dayTasks
              .where((t) => t.status == TaskStatus.completed)
              .length
              .toDouble(),
          dayTasks
              .where((t) => t.status == TaskStatus.overdue)
              .length
              .toDouble(),
          date,
        ),
      );
    }

    return chartData;
  }

  List<ChartData> _getDailyChartData() {
    final now = DateTime.now();
    final daysInMonth = DateTime(now.year, now.month + 1, 0).day;

    return List.generate(daysInMonth, (i) {
      final date = DateTime(now.year, now.month, i + 1);
      final dayTasks =
          widget.tasks
              .where(
                (t) =>
                    t.dueDate.year == date.year &&
                    t.dueDate.month == date.month &&
                    t.dueDate.day == date.day,
              )
              .toList();

      // For monthly view, show date with abbreviated weekday
      final weekdays = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
      final dayName = weekdays[date.weekday - 1];
      final dateLabel = '${date.day}\n$dayName';

      return ChartData(
        dateLabel,
        dayTasks.where((t) => t.status == TaskStatus.todo).length.toDouble(),
        dayTasks
            .where((t) => t.status == TaskStatus.inProgress)
            .length
            .toDouble(),
        dayTasks
            .where((t) => t.status == TaskStatus.completed)
            .length
            .toDouble(),
        dayTasks.where((t) => t.status == TaskStatus.overdue).length.toDouble(),
        date,
      );
    });
  }

  String _getTitle() {
    if (widget.customTitle != null) return widget.customTitle!;

    switch (currentView) {
      case ChartViewType.week:
        return 'Weekly Task Distribution';
      case ChartViewType.month:
        return 'Monthly Task Distribution';
    }
  }

  String _getSubtitle() {
    if (widget.customSubtitle != null) return widget.customSubtitle!;

    switch (currentView) {
      case ChartViewType.week:
        return 'Tasks by status for the current week';
      case ChartViewType.month:
        return 'Tasks by status for the current month';
    }
  }

  // Custom legend builder with animations
  Widget _buildCustomLegend(ThemeData theme) {
    final legendItems = [
      {'name': 'To Do', 'color': Colors.blue},
      {'name': 'In Progress', 'color': Colors.orange},
      {'name': 'Completed', 'color': Colors.green},
      {'name': 'Overdue', 'color': Colors.red},
    ];

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      child: Wrap(
        alignment: WrapAlignment.center,
        spacing: 24,
        runSpacing: 8,
        children:
            legendItems.map((item) {
              final isVisible = _seriesVisibility[item['name']] ?? true;
              return GestureDetector(
                onTap: () {
                  setState(() {
                    _seriesVisibility[item['name'] as String] = !isVisible;
                  });
                },
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 300),
                  curve: Curves.easeInOutCubic,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(12),
                    color:
                        isVisible
                            ? Colors.transparent
                            : theme.colorScheme.surface.withOpacity(0.5),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      AnimatedContainer(
                        duration: const Duration(milliseconds: 300),
                        curve: Curves.easeInOutCubic,
                        width: 12,
                        height: 12,
                        decoration: BoxDecoration(
                          color:
                              isVisible
                                  ? item['color'] as Color
                                  : (item['color'] as Color).withOpacity(0.3),
                          shape: BoxShape.circle,
                          border: Border.all(
                            color:
                                isVisible
                                    ? Colors.transparent
                                    : theme.colorScheme.outline.withOpacity(
                                      0.3,
                                    ),
                            width: 1,
                          ),
                        ),
                      ),
                      const SizedBox(width: 6),
                      AnimatedDefaultTextStyle(
                        duration: const Duration(milliseconds: 300),
                        curve: Curves.easeInOutCubic,
                        style: theme.textTheme.bodySmall!.copyWith(
                          color:
                              isVisible
                                  ? theme.textTheme.bodySmall!.color
                                  : theme.disabledColor,
                          fontWeight:
                              isVisible ? FontWeight.w500 : FontWeight.normal,
                        ),
                        child: Text(item['name'] as String),
                      ),
                    ],
                  ),
                ),
              );
            }).toList(),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final chartData = _getChartData();

    return Container(
      padding: const EdgeInsets.symmetric(vertical: 16),
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Container(
                width: 5,
                height: 35,
                decoration: BoxDecoration(
                  color: theme.primaryColor,
                  borderRadius: const BorderRadius.only(
                    topRight: Radius.circular(2),
                    bottomRight: Radius.circular(2),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: AnimatedSwitcher(
                  duration: const Duration(milliseconds: 400),
                  transitionBuilder: (child, animation) {
                    return FadeTransition(
                      opacity: animation,
                      child: SlideTransition(
                        position: Tween<Offset>(
                          begin: const Offset(0, 0.1),
                          end: Offset.zero,
                        ).animate(animation),
                        child: child,
                      ),
                    );
                  },
                  child: Text(
                    _getTitle(),
                    key: ValueKey(currentView),
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ),
              if (widget.showToggle) ...[
                const SizedBox(width: 8),
                AnimatedToggleButton(
                  values: ["Week", "Month"],
                  onToggle: (value) async {
                    // Start fade out animation
                    await _viewTransitionController.reverse();

                    setState(() {
                      currentView = ChartViewType.values[value];
                      _startIndex = 0; // Reset position when switching views
                    });

                    // Start fade in animation
                    _viewTransitionController.forward();
                  },
                  theme: theme,
                ),
                const SizedBox(width: 8),
              ],
            ],
          ),

          // Subtitle
          Padding(
            padding: const EdgeInsets.all(16.0),
            child: AnimatedSwitcher(
              duration: const Duration(milliseconds: 300),
              child: Text(
                _getSubtitle(),
                key: ValueKey(currentView),
                style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.tertiary.withOpacity(0.7),
                ),
              ),
            ),
          ),

          // Legend positioned at the top for both views
          if (currentView == ChartViewType.week) _buildCustomLegend(theme),

          // Chart content with smooth transitions
          AnimatedContainer(
            duration: const Duration(milliseconds: 600),
            curve: Curves.easeInOutCubic,
            width: double.infinity,
            height: currentView == ChartViewType.week ? 400 : 500,
            child: FadeTransition(
              opacity: _fadeAnimation,
              child: SlideTransition(
                position: _slideAnimation,
                child:
                    currentView == ChartViewType.month
                        ? CalenderDistribution(tasks: widget.tasks)
                        : SfCartesianChart(
                          legend: const Legend(
                            isVisible: false,
                          ), // Hide default legend
                          plotAreaBorderWidth: 0,
                          enableAxisAnimation: true,

                          primaryXAxis: CategoryAxis(
                            minimum: _startIndex.toDouble(),
                            maximum: (_startIndex + _windowSize - 1).toDouble(),
                            interval: 1,
                            majorGridLines: const MajorGridLines(width: 0),
                            axisLine: const AxisLine(width: 0),
                            labelStyle: theme.textTheme.bodySmall?.copyWith(
                              fontSize: 10,
                            ),
                            multiLevelLabelStyle: const MultiLevelLabelStyle(
                              borderType:
                                  MultiLevelBorderType.withoutTopAndBottom,
                            ),
                          ),
                          primaryYAxis: NumericAxis(
                            majorGridLines: MajorGridLines(
                              width: 1,
                              color: theme.colorScheme.outline.withOpacity(0.1),
                            ),
                            axisLine: const AxisLine(width: 0),
                            labelStyle: theme.textTheme.bodySmall,
                            numberFormat: intl.NumberFormat('##,##0'),
                            interval: 1,
                            minimum: 0,
                          ),

                          zoomPanBehavior: ZoomPanBehavior(
                            enablePanning: true,
                            zoomMode: ZoomMode.x,
                          ),

                          series: <CartesianSeries>[
                            // Animate series visibility
                            if (_seriesVisibility['To Do'] ?? true)
                              StackedColumnSeries<ChartData, String>(
                                dataSource: chartData,
                                animationDuration: 800,
                                animationDelay: 0,
                                xValueMapper: (d, _) => d.period,
                                yValueMapper: (ChartData data, _) => data.todo,
                                name: 'To Do',
                                color: Colors.blue,
                                borderRadius: BorderRadius.circular(4),
                              ),
                            if (_seriesVisibility['In Progress'] ?? true)
                              StackedColumnSeries<ChartData, String>(
                                dataSource: chartData,
                                animationDuration: 800,
                                animationDelay: 100,
                                xValueMapper: (d, _) => d.period,
                                yValueMapper:
                                    (ChartData data, _) => data.inProgress,
                                name: 'In Progress',
                                color: Colors.orange,
                                borderRadius: BorderRadius.circular(4),
                              ),
                            if (_seriesVisibility['Completed'] ?? true)
                              StackedColumnSeries<ChartData, String>(
                                dataSource: chartData,
                                animationDuration: 800,
                                animationDelay: 200,
                                xValueMapper: (d, _) => d.period,
                                yValueMapper:
                                    (ChartData data, _) => data.completed,
                                name: 'Completed',
                                color: Colors.green,
                                borderRadius: BorderRadius.circular(4),
                              ),
                            if (_seriesVisibility['Overdue'] ?? true)
                              StackedColumnSeries<ChartData, String>(
                                dataSource: chartData,
                                animationDuration: 800,
                                animationDelay: 300,
                                xValueMapper: (d, _) => d.period,
                                yValueMapper:
                                    (ChartData data, _) => data.overdue,
                                name: 'Overdue',
                                color: Colors.red,
                                borderRadius: BorderRadius.circular(4),
                              ),
                          ],
                          tooltipBehavior: TooltipBehavior(
                            enable: true,
                            format: 'point.x: point.y tasks',
                            animationDuration: 300,
                          ),
                        ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
