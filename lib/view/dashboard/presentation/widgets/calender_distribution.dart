import 'package:flutter/material.dart';
import 'package:table_calendar/table_calendar.dart';
import 'package:task_app/view/dashboard/domain/entities/task_model.dart';

class CalenderDistribution extends StatefulWidget {
  final List<Task> tasks;

  const CalenderDistribution({super.key, required this.tasks});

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
              spacing: 2,
              runSpacing: 2,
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
                    Colors.red,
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
        style: const TextStyle(
          color: Colors.white,
          fontSize: 8,
          fontWeight: FontWeight.w600,
          height: 1.2,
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
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w500,
              color: color.withOpacity(0.9),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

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
              _buildModernLegendItem('Overdue', Colors.red),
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
                theme.colorScheme.outline.withOpacity(0.3),
                Colors.transparent,
              ],
            ),
          ),
        ),

        const SizedBox(height: 8),

        // Calendar - Removed AnimatedBuilder wrapper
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

            // Enhanced header style
            headerStyle: HeaderStyle(
              formatButtonVisible: false,
              titleCentered: true,
              leftChevronIcon: Icon(
                Icons.chevron_left_rounded,
                color: theme.colorScheme.primary,
                size: 28,
              ),
              rightChevronIcon: Icon(
                Icons.chevron_right_rounded,
                color: theme.colorScheme.primary,
                size: 28,
              ),
              titleTextStyle: theme.textTheme.titleLarge!.copyWith(
                fontWeight: FontWeight.w600,
                color: theme.colorScheme.onSurface,
              ),
              headerPadding: const EdgeInsets.symmetric(vertical: 8),
            ),

            // Enhanced day of week style
            daysOfWeekStyle: DaysOfWeekStyle(
              weekdayStyle: theme.textTheme.bodySmall!.copyWith(
                fontWeight: FontWeight.w600,
                color: theme.colorScheme.onSurface.withOpacity(0.7),
              ),
              weekendStyle: theme.textTheme.bodySmall!.copyWith(
                fontWeight: FontWeight.w600,
                color: theme.colorScheme.error.withOpacity(0.7),
              ),
            ),

            // Enhanced calendar style
            calendarStyle: CalendarStyle(
              outsideDaysVisible: false,
              cellMargin: const EdgeInsets.all(4),
              cellPadding: const EdgeInsets.all(0),

              // Default day style
              defaultTextStyle: theme.textTheme.bodyMedium!.copyWith(
                fontWeight: FontWeight.w500,
              ),

              // Weekend style
              weekendTextStyle: theme.textTheme.bodyMedium!.copyWith(
                color: theme.colorScheme.error.withOpacity(0.8),
                fontWeight: FontWeight.w500,
              ),

              // Today style - Simple, no animations
              todayDecoration: BoxDecoration(
                color: theme.colorScheme.primary.withOpacity(0.2),
                shape: BoxShape.circle,
                border: Border.all(
                  color: theme.colorScheme.primary.withOpacity(0.5),
                  width: 1,
                ),
              ),
              todayTextStyle: theme.textTheme.bodyMedium!.copyWith(
                color: theme.colorScheme.primary,
                fontWeight: FontWeight.w600,
              ),

              // Selected day style - Simple, no animations
              selectedDecoration: BoxDecoration(
                color: theme.colorScheme.primary,
                shape: BoxShape.circle,
              ),
              selectedTextStyle: const TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.w600,
              ),

              // Marker style
              markersMaxCount: 1,
              markerDecoration: const BoxDecoration(color: Colors.transparent),
            ),

            onDaySelected: (selectedDay, focusedDay) {
              // Simple state update without animations
              setState(() {
                _selectedDay = selectedDay;
                _focusedDay = focusedDay;
              });
              _selectedTasks.value = _getTasksForDay(selectedDay);
            },

            onPageChanged: (focusedDay) {
              // Animate only indicators on page change
              _indicatorAnimationController.reset();
              _indicatorAnimationController.forward();

              setState(() {
                _focusedDay = focusedDay;
              });
            },

            // Only use markerBuilder - remove custom builders to avoid duplicate indicators
            calendarBuilders: CalendarBuilders(
              markerBuilder: (context, day, tasks) {
                return _buildTaskIndicators(day);
              },
            ),
          ),
        ),
      ],
    );
  }
}
