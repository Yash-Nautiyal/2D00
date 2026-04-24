import 'package:flutter/material.dart';
import 'package:syncfusion_flutter_charts/charts.dart';
import 'package:task_app/core/common/components/animated_toggle_button.dart';
import 'package:task_app/core/theme/app_pallete.dart';
import 'package:task_app/core/data/models/task_model.dart';

class TasksCircularChart extends StatefulWidget {
  final ThemeData theme;
  final List<Task> tasks;
  const TasksCircularChart({
    super.key,
    required this.theme,
    required this.tasks,
  });

  @override
  State<TasksCircularChart> createState() => _TasksCircularChartState();
}

class _TasksCircularChartState extends State<TasksCircularChart>
    with SingleTickerProviderStateMixin {
  bool showWeekView = true;
  int _weekOffset = 0;
  int _monthOffset = 0;

  DateTime _startOfWeek(DateTime date) {
    final day = DateUtils.dateOnly(date);
    return day.subtract(Duration(days: day.weekday - DateTime.monday));
  }

  DateTime _startOfMonth(DateTime date) => DateTime(date.year, date.month, 1);

  ({DateTime start, DateTime endExclusive}) _getCurrentRange() {
    final now = DateTime.now();
    if (showWeekView) {
      final start = _startOfWeek(now).add(Duration(days: _weekOffset * 7));
      return (start: start, endExclusive: start.add(const Duration(days: 7)));
    }

    final currentMonthStart = _startOfMonth(now);
    final shiftedMonthStart = DateTime(
      currentMonthStart.year,
      currentMonthStart.month + _monthOffset,
      1,
    );
    return (
      start: shiftedMonthStart,
      endExclusive: DateTime(
        shiftedMonthStart.year,
        shiftedMonthStart.month + 1,
        1,
      ),
    );
  }

  bool _hasIncompleteTasksInDirection(bool isPrevious) {
    final range = _getCurrentRange();
    return widget.tasks.any((task) {
      if (task.status == TaskStatus.completed) return false;
      final dueDate = DateUtils.dateOnly(task.dueDate.toLocal());
      return isPrevious
          ? dueDate.isBefore(range.start)
          : !dueDate.isBefore(range.endExclusive);
    });
  }

  String _getPeriodLabel() {
    if (showWeekView) {
      if (_weekOffset == 0) return 'This Week';
      if (_weekOffset == -1) return 'Last Week';
      if (_weekOffset == 1) return 'Next Week';
      return _weekOffset < 0
          ? '${_weekOffset.abs()} weeks ago'
          : '$_weekOffset weeks ahead';
    }

    if (_monthOffset == 0) return 'This Month';
    if (_monthOffset == -1) return 'Last Month';
    if (_monthOffset == 1) return 'Next Month';
    return _monthOffset < 0
        ? '${_monthOffset.abs()} months ago'
        : '$_monthOffset months ahead';
  }

  Widget _buildPeriodNavigation(ThemeData theme) {
    final hasPreviousIncompleteTasks = _hasIncompleteTasksInDirection(true);
    final hasNextIncompleteTasks = _hasIncompleteTasksInDirection(false);
    final periodLabel = _getPeriodLabel();

    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Stack(
          children: [
            IconButton(
              onPressed: () {
                setState(() {
                  if (showWeekView) {
                    _weekOffset--;
                  } else {
                    _monthOffset--;
                  }
                });
              },
              icon: Icon(
                Icons.chevron_left,
                color: theme.colorScheme.primaryContainer,
              ),
              tooltip: showWeekView ? 'Previous Week' : 'Previous Month',
            ),
            if (hasPreviousIncompleteTasks)
              Positioned(
                top: 8,
                left: 8,
                child: Container(
                  width: 8,
                  height: 8,
                  decoration: BoxDecoration(
                    color: theme.colorScheme.error,
                    shape: BoxShape.circle,
                  ),
                ),
              ),
          ],
        ),
        Text(
          periodLabel,
          style: theme.textTheme.bodyMedium?.copyWith(
            fontWeight: FontWeight.w500,
          ),
        ),
        Stack(
          children: [
            IconButton(
              onPressed: () {
                setState(() {
                  if (showWeekView) {
                    _weekOffset++;
                  } else {
                    _monthOffset++;
                  }
                });
              },
              icon: Icon(
                Icons.chevron_right,
                color: theme.colorScheme.primaryContainer,
              ),
              tooltip: showWeekView ? 'Next Week' : 'Next Month',
            ),
            if (hasNextIncompleteTasks)
              Positioned(
                top: 8,
                right: 8,
                child: Container(
                  width: 8,
                  height: 8,
                  decoration: BoxDecoration(
                    color: theme.colorScheme.error,
                    shape: BoxShape.circle,
                  ),
                ),
              ),
          ],
        ),
      ],
    );
  }

  List<TaskData> _getChartData() {
    final range = _getCurrentRange();

    final filteredTasks = widget.tasks.where((task) {
      final due = DateUtils.dateOnly(task.dueDate.toLocal());
      return !due.isBefore(range.start) && due.isBefore(range.endExclusive);
    });

    final Map<TaskStatus, int> statusCount = {
      for (var s in TaskStatus.values) s: 0,
    };
    for (final t in filteredTasks) {
      statusCount[t.status] = (statusCount[t.status] ?? 0) + 1;
    }

    return [
      TaskData(
        status: TaskStatus.todo,
        value: statusCount[TaskStatus.todo]!,
        color: AppPallete.infoMain,
      ),
      TaskData(
        status: TaskStatus.inProgress,
        value: statusCount[TaskStatus.inProgress]!,
        color: AppPallete.warningMain,
      ),
      TaskData(
        status: TaskStatus.completed,
        value: statusCount[TaskStatus.completed]!,
        color: AppPallete.successMain,
      ),
      TaskData(
        status: TaskStatus.overdue,
        value: statusCount[TaskStatus.overdue]!,
        color: AppPallete.errorMain,
      ),
    ];
  }

  @override
  Widget build(BuildContext context) {
    final chartData = _getChartData();
    final total = chartData.fold(0, (sum, item) => sum + item.value);

    return Container(
      padding: const EdgeInsets.symmetric(vertical: 15),
      decoration: BoxDecoration(
        color: widget.theme.colorScheme.surface,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        children: [
          Row(
            children: [
              Container(
                width: 5,
                height: 35,
                decoration: BoxDecoration(
                  color: widget.theme.primaryColor,
                  borderRadius: BorderRadius.only(
                    topRight: Radius.circular(5),
                    bottomRight: Radius.circular(5),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Text(
                'Tasks This ${showWeekView ? 'Week' : 'Month'}',
                style: widget.theme.textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
              const Spacer(),
              AnimatedToggleButton(
                values: const ["Week", "Month"],
                theme: widget.theme,
                initialIndex: showWeekView ? 0 : 1,
                onToggle: (value) {
                  setState(() {
                    showWeekView = value == 0;
                  });
                },
              ),
              const SizedBox(width: 10),
            ],
          ),
          _buildPeriodNavigation(widget.theme),
          const SizedBox(height: 8),
          Text(
            'Breakdown by status',
            style: widget.theme.textTheme.bodySmall?.copyWith(
              color: widget.theme.colorScheme.onSurface.withOpacity(0.6),
            ),
          ),
          SizedBox(
            height: 300,
            width: double.maxFinite,
            child: SfCircularChart(
              margin: EdgeInsets.zero,
              tooltipBehavior: TooltipBehavior(enable: true, duration: 500),
              legend: Legend(
                isVisible: true,
                overflowMode: LegendItemOverflowMode.wrap,
                position: LegendPosition.bottom,
                isResponsive: true,
                shouldAlwaysShowScrollbar: false,
                toggleSeriesVisibility: true,
                textStyle: widget.theme.textTheme.bodySmall?.copyWith(
                  color: widget.theme.disabledColor,
                ),

                legendItemBuilder: (legendText, series, point, seriesIndex) {
                  return Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        width: 10,
                        height: 10,
                        decoration: BoxDecoration(
                          color: chartData[seriesIndex].color,
                          shape: BoxShape.circle,
                        ),
                      ),
                      const SizedBox(width: 4),
                      Text(
                        legendText,
                        style: widget.theme.textTheme.bodySmall?.copyWith(
                          color: widget.theme.disabledColor,
                        ),
                      ),
                    ],
                  );
                },
              ),
              annotations: [
                CircularChartAnnotation(
                  widget: Container(
                    width: 100,
                    height: 100,
                    decoration: BoxDecoration(
                      color: widget.theme.colorScheme.surface,
                      shape: BoxShape.circle,
                    ),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(
                          "Total",
                          style: widget.theme.textTheme.titleMedium?.copyWith(
                            color: widget.theme.disabledColor,
                          ),
                        ),
                        Text(
                          total.toString(),
                          style: widget.theme.textTheme.titleLarge?.copyWith(
                            color: widget.theme.disabledColor,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
              series: <CircularSeries>[
                DoughnutSeries<TaskData, String>(
                  enableTooltip: true,

                  radius: "80%",
                  dataSource: chartData,
                  xValueMapper:
                      (TaskData data, _) =>
                          data.status.toString().split('.').last,
                  yValueMapper: (TaskData data, _) => data.value,
                  pointColorMapper: (TaskData data, _) => data.color,
                  innerRadius: '70%',
                  animationDuration: 500,
                  cornerStyle: CornerStyle.bothFlat,
                  strokeColor: widget.theme.colorScheme.surface,
                  strokeWidth: 2,
                  dataLabelSettings: DataLabelSettings(
                    isVisible: true,
                    showZeroValue: false,

                    labelPosition: ChartDataLabelPosition.outside,
                    textStyle: widget.theme.textTheme.bodySmall,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
