import 'package:flutter/material.dart';
import 'package:table_calendar/table_calendar.dart';
import 'package:task_app/core/theme/app_pallete.dart';
import 'package:task_app/view/dashboard/domain/entities/task_model.dart';

class CalenderDistribution extends StatefulWidget {
  final List<Task> tasks;
  final ThemeData theme;
  const CalenderDistribution({
    super.key,
    required this.tasks,
    required this.theme,
  });

  @override
  State<CalenderDistribution> createState() => _CalenderDistributionState();
}

class _CalenderDistributionState extends State<CalenderDistribution>
    with TickerProviderStateMixin {
  late DateTime _focusedDay;
  DateTime? _selectedDay;
  late final ValueNotifier<List<Task>> _selectedTasks;
  CalendarFormat _calendarFormat = CalendarFormat.month;
  late AnimationController _indicatorAnimationController;

  @override
  void initState() {
    super.initState();
    final now = DateTime.now();
    _focusedDay = now;
    _selectedDay = now;
    _selectedTasks = ValueNotifier(_getTasksForDay(_selectedDay!));

    // Only keep indicator animation controller
    _indicatorAnimationController = AnimationController(
      duration: const Duration(milliseconds: 300),
      vsync: this,
    );

    _indicatorAnimationController.forward();
  }

  @override
  void dispose() {
    _selectedTasks.dispose();
    _indicatorAnimationController.dispose();
    super.dispose();
  }

  List<Task> _getTasksForDay(DateTime day) {
    return widget.tasks.where((task) {
      return isSameDay(task.dueDate, day);
    }).toList();
  }

  Map<TaskStatus, int> _getTaskCountsByStatus(List<Task> tasks) {
    final counts = <TaskStatus, int>{
      TaskStatus.todo: 0,
      TaskStatus.inProgress: 0,
      TaskStatus.completed: 0,
      TaskStatus.overdue: 0,
    };

    for (final task in tasks) {
      counts[task.status] = (counts[task.status] ?? 0) + 1;
    }

    return counts;
  }

  Widget _buildTaskIndicators(DateTime day) {
    final tasks = _getTasksForDay(day);
    final counts = _getTaskCountsByStatus(tasks);

    if (tasks.isEmpty) return const SizedBox.shrink();

    return AnimatedBuilder(
      animation: _indicatorAnimationController,
      builder: (context, child) {
        return Transform.scale(
          scale: _indicatorAnimationController.value,
          child: Padding(
            padding: const EdgeInsets.only(top: 2),
            child: Wrap(
              alignment: WrapAlignment.center,
              spacing: 10,
              runSpacing: 25,
              children: [
                if (counts[TaskStatus.todo]! > 0)
                  _buildModernIndicator(
                    Colors.blue,
                    counts[TaskStatus.todo]!,
                    TaskStatus.todo,
                  ),
                if (counts[TaskStatus.inProgress]! > 0)
                  _buildModernIndicator(
                    Colors.orange,
                    counts[TaskStatus.inProgress]!,
                    TaskStatus.inProgress,
                  ),
                if (counts[TaskStatus.completed]! > 0)
                  _buildModernIndicator(
                    Colors.green,
                    counts[TaskStatus.completed]!,
                    TaskStatus.completed,
                  ),
                if (counts[TaskStatus.overdue]! > 0)
                  _buildModernIndicator(
                    AppPallete.errorMain,
                    counts[TaskStatus.overdue]!,
                    TaskStatus.overdue,
                  ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildModernIndicator(Color color, int count, TaskStatus status) {
    return Container(
      constraints: const BoxConstraints(minWidth: 16),
      padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 1),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [color, color.withOpacity(0.8)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(10),
        boxShadow: [
          BoxShadow(
            color: color.withOpacity(0.3),
            blurRadius: 2,
            offset: const Offset(0, 1),
          ),
        ],
      ),
      child: Text(
        count.toString(),
        textAlign: TextAlign.center,
        style: widget.theme.textTheme.bodySmall!.copyWith(
          color: Colors.white,
          fontSize: 8.5,
          fontWeight: FontWeight.w900,
        ),
      ),
    );
  }

  Widget _buildModernLegendItem(String label, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: color.withOpacity(0.3), width: 1),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 8,
            height: 8,
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [color, color.withOpacity(0.8)],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              shape: BoxShape.circle,
              boxShadow: [
                BoxShadow(
                  color: color.withOpacity(0.3),
                  blurRadius: 2,
                  offset: const Offset(0, 1),
                ),
              ],
            ),
          ),
          const SizedBox(width: 6),
          Text(
            label,
            style: widget.theme.textTheme.bodySmall!.copyWith(
              fontWeight: FontWeight.w600,
              color: color,
              fontSize: 11,
            ),
          ),
        ],
      ),
    );
  }

  bool _hasIncompleteTasks(DateTime month) {
    final previousMonthTasks = widget.tasks.where(
      (task) =>
          (task.dueDate.year < month.year ||
              (task.dueDate.year == month.year &&
                  task.dueDate.month < month.month)) &&
          task.status != TaskStatus.completed,
    );
    return previousMonthTasks.isNotEmpty;
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        // Legend at the top
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          child: Wrap(
            alignment: WrapAlignment.center,
            spacing: 12,
            runSpacing: 8,
            children: [
              _buildModernLegendItem('To Do', Colors.blue),
              _buildModernLegendItem('In Progress', Colors.orange),
              _buildModernLegendItem('Completed', Colors.green),
              _buildModernLegendItem('Overdue', AppPallete.errorMain),
            ],
          ),
        ),

        // Modern divider
        Container(
          margin: const EdgeInsets.symmetric(horizontal: 16),
          height: 1,
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: [
                Colors.transparent,
                widget.theme.colorScheme.outline.withOpacity(0.3),
                Colors.transparent,
              ],
            ),
          ),
        ),

        const SizedBox(height: 8),

        // Calendar
        Flexible(
          child: TableCalendar<Task>(
            firstDay: DateTime.utc(2010, 10, 16),
            lastDay: DateTime.utc(2030, 3, 14),
            focusedDay: _focusedDay,
            selectedDayPredicate: (day) => isSameDay(_selectedDay, day),
            calendarFormat: _calendarFormat,
            availableCalendarFormats: const {CalendarFormat.month: 'Month'},
            onFormatChanged: (format) {
              setState(() {
                _calendarFormat = format;
              });
            },
            startingDayOfWeek: StartingDayOfWeek.monday,

            headerStyle: HeaderStyle(
              formatButtonVisible: false,
              titleCentered: true,
              leftChevronIcon: Stack(
                children: [
                  Icon(
                    Icons.chevron_left_rounded,
                    color: widget.theme.colorScheme.primary,
                    size: 28,
                  ),
                  if (_hasIncompleteTasks(_focusedDay))
                    Positioned(
                      right: 0,
                      top: 0,
                      child: Container(
                        width: 8,
                        height: 8,
                        decoration: BoxDecoration(
                          color: AppPallete.errorMain,
                          shape: BoxShape.circle,
                        ),
                      ),
                    ),
                ],
              ),
              rightChevronIcon: Icon(
                Icons.chevron_right_rounded,
                color: widget.theme.colorScheme.primary,
                size: 28,
              ),
              titleTextStyle: widget.theme.textTheme.titleLarge!.copyWith(
                fontWeight: FontWeight.w600,
                color: widget.theme.colorScheme.onSurface,
              ),
              headerPadding: const EdgeInsets.symmetric(vertical: 8),
            ),

            daysOfWeekStyle: DaysOfWeekStyle(
              weekdayStyle: widget.theme.textTheme.bodySmall!.copyWith(
                fontWeight: FontWeight.w600,
                color: widget.theme.colorScheme.onSurface.withOpacity(0.7),
              ),
              weekendStyle: widget.theme.textTheme.bodySmall!.copyWith(
                fontWeight: FontWeight.w600,
                color: widget.theme.colorScheme.error.withOpacity(0.7),
              ),
            ),

            calendarStyle: CalendarStyle(
              outsideDaysVisible: false,
              cellMargin: const EdgeInsets.all(4),
              cellPadding: const EdgeInsets.all(0),
              defaultTextStyle: widget.theme.textTheme.bodyMedium!.copyWith(
                fontWeight: FontWeight.w500,
              ),
              weekendTextStyle: widget.theme.textTheme.bodyMedium!.copyWith(
                color: widget.theme.colorScheme.error.withOpacity(0.8),
                fontWeight: FontWeight.w500,
              ),
              todayDecoration: BoxDecoration(
                color: widget.theme.colorScheme.primary.withOpacity(0.2),
                shape: BoxShape.circle,
                border: Border.all(
                  color: widget.theme.colorScheme.primary.withOpacity(0.5),
                  width: 1,
                ),
              ),
              todayTextStyle: widget.theme.textTheme.bodyMedium!.copyWith(
                color: widget.theme.primaryColor,
                fontWeight: FontWeight.w600,
              ),
              selectedDecoration: BoxDecoration(
                color: widget.theme.colorScheme.primary,
                shape: BoxShape.circle,
              ),
              selectedTextStyle: const TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.w600,
              ),
            ),

            onDaySelected: (selectedDay, focusedDay) {
              setState(() {
                _selectedDay = selectedDay;
                _focusedDay = focusedDay;
              });
              _selectedTasks.value = _getTasksForDay(selectedDay);
            },

            onPageChanged: (focusedDay) {
              _indicatorAnimationController.reset();
              _indicatorAnimationController.forward();

              setState(() {
                _focusedDay = focusedDay;
              });
            },

            eventLoader: (day) => _getTasksForDay(day),

            calendarBuilders: CalendarBuilders(
              markerBuilder: (context, day, tasks) {
                return _buildTaskIndicators(day);
              },
              defaultBuilder: (context, day, focusedDay) {
                final dayTasks =
                    widget.tasks
                        .where(
                          (t) =>
                              t.dueDate.year == day.year &&
                              t.dueDate.month == day.month &&
                              t.dueDate.day == day.day,
                        )
                        .toList();

                if (dayTasks.isEmpty) {
                  return Center(child: Text('${day.day}'));
                }

                Color borderColor;

                if (dayTasks.any((t) => t.status == TaskStatus.overdue)) {
                  borderColor = AppPallete.errorMain;
                } else if (dayTasks.any(
                  (t) => t.status == TaskStatus.inProgress,
                )) {
                  borderColor = AppPallete.warningMain;
                } else if (dayTasks.any((t) => t.status == TaskStatus.todo)) {
                  borderColor = AppPallete.infoMain;
                } else {
                  borderColor = AppPallete.successMain;
                }

                return Container(
                  margin: const EdgeInsets.all(4),
                  decoration: BoxDecoration(
                    border: Border.all(
                      color: borderColor.withAlpha(200),
                      width: 1,
                    ),
                    shape: BoxShape.circle,
                  ),
                  alignment: Alignment.center,
                  child: Text(
                    '${day.day}',
                    style: TextStyle(fontWeight: FontWeight.w700),
                  ),
                );
              },
            ),
          ),
        ),
      ],
    );
  }
}
