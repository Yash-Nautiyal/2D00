import 'package:flutter/material.dart';
import 'package:syncfusion_flutter_charts/charts.dart';
import 'package:task_app/core/common/components/animated_toggle_button.dart';
import 'package:task_app/core/theme/app_pallete.dart';
import 'package:task_app/view/dashboard/domain/entities/task_model.dart';

class TasksChart extends StatefulWidget {
  final ThemeData theme;

  const TasksChart({super.key, required this.theme});

  @override
  State<TasksChart> createState() => _TasksChartState();
}

class _TasksChartState extends State<TasksChart>
    with SingleTickerProviderStateMixin {
  bool showWeekView = true;

  @override
  Widget build(BuildContext context) {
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
                'Tasks This Month',
                style: widget.theme.textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
              const Spacer(),
              AnimatedToggleButton(
                values: const ["Week", "Month"],
                theme: widget.theme,
                initialIndex: showWeekView ? 0 : 1,
                onToggle: (value) {},
              ),
              const SizedBox(width: 10),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            'Breakdown by status (${showWeekView ? 'week' : 'month'})',
            style: widget.theme.textTheme.bodySmall?.copyWith(
              color: widget.theme.colorScheme.onSurface.withOpacity(0.6),
            ),
          ),
          SizedBox(
            height: 300,
            width: double.maxFinite,
            child: SfCircularChart(
              margin: EdgeInsets.zero,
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
                          color: series?.dataSource?[seriesIndex].color,
                          shape: BoxShape.circle,
                        ),
                      ),
                      const SizedBox(width: 4),
                      Text(
                        legendText.split(".")[1].substring(0, 1).toUpperCase() +
                            legendText.split(".")[1].substring(1).toLowerCase(),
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
                          style: widget.theme.textTheme.bodyLarge?.copyWith(
                            color: widget.theme.disabledColor,
                          ),
                        ),
                        Text(
                          "4",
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
                  selectionBehavior: SelectionBehavior(
                    enable: true,
                    selectedBorderWidth: 2,
                    unselectedOpacity: 0.5,
                  ),

                  explode: true,
                  explodeOffset: '5%',
                  dataSource: [
                    TaskData(
                      status: TaskStatus.todo,
                      value: 10,
                      color: AppPallete.infoMain,
                    ),
                    TaskData(
                      status: TaskStatus.inProgress,
                      value: 20,
                      color: AppPallete.warningMain,
                    ),
                    TaskData(
                      status: TaskStatus.completed,
                      value: 40,
                      color: AppPallete.successMain,
                    ),
                    TaskData(
                      status: TaskStatus.overdue,
                      value: 10,
                      color: AppPallete.errorMain,
                    ),
                  ],
                  xValueMapper: (TaskData data, _) => data.status.toString(),
                  yValueMapper: (TaskData data, _) => data.value,
                  pointColorMapper: (TaskData data, _) => data.color,
                  innerRadius: '70%',
                  animationDuration: 500,
                  cornerStyle: CornerStyle.bothFlat,
                  strokeColor: widget.theme.colorScheme.surface,
                  strokeWidth: 2,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
