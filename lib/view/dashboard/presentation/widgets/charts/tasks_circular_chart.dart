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

  List<TaskData> _getChartData() {
    final now = DateTime.now();
    final today = DateUtils.dateOnly(now); // midnight local

    // Start of week = Monday 00:00 local
    final startOfWeek = today.subtract(
      Duration(days: today.weekday - DateTime.monday),
    );
    final endOfWeekExclusive = startOfWeek.add(const Duration(days: 7));

    // Start/End for month (end exclusive = 1st of next month 00:00)
    final startOfMonth = DateTime(today.year, today.month, 1);
    final endOfMonthExclusive = DateTime(today.year, today.month + 1, 1);

    final start = showWeekView ? startOfWeek : startOfMonth;
    final endExclusive =
        showWeekView ? endOfWeekExclusive : endOfMonthExclusive;

    final filteredTasks = widget.tasks.where((task) {
      final due = task.dueDate.toLocal(); // important if coming from UTC
      return !due.isBefore(start) && due.isBefore(endExclusive);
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
