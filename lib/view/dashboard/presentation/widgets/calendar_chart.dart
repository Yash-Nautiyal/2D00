// import 'package:flutter/material.dart';
// import 'package:syncfusion_flutter_calendar/calendar.dart';
// import 'package:task_app/view/dashboard/domain/entities/task_model.dart';

// class TaskDataSource extends CalendarDataSource {
//   TaskDataSource(List<Task> tasks) {
//     appointments =
//         tasks
//             .map(
//               (task) => Appointment(
//                 startTime: DateTime(
//                   task.dueDate.year,
//                   task.dueDate.month,
//                   task.dueDate.day,
//                   task.dueTime.hour,
//                   task.dueTime.minute,
//                 ),
//                 endTime: DateTime(
//                   task.dueDate.year,
//                   task.dueDate.month,
//                   task.dueDate.day,
//                   task.dueTime.hour,
//                   task.dueTime.minute,
//                 ).add(const Duration(hours: 1)),
//                 subject: task.title,
//                 notes: task.description,
//                 color: _getStatusColor(task.status),
//                 id: task,
//               ),
//             )
//             .toList();
//   }

//   Color _getStatusColor(TaskStatus status) {
//     switch (status) {
//       case TaskStatus.completed:
//         return Colors.green;
//       case TaskStatus.inProgress:
//         return Colors.orange;
//       case TaskStatus.overdue:
//         return Colors.red;
//       case TaskStatus.todo:
//         return Colors.blue;
//     }
//   }
// }

// class CalendarChart extends StatefulWidget {
//   final List<Task> tasks;
//   final DateTime selectedDate;
//   final ThemeData theme;
//   final Function(DateTime) onDateSelected;

//   const CalendarChart({
//     super.key,
//     required this.tasks,
//     required this.selectedDate,
//     required this.theme,
//     required this.onDateSelected,
//   });

//   @override
//   State<CalendarChart> createState() => _CalendarChartState();
// }

// class _CalendarChartState extends State<CalendarChart> {
//   @override
//   Widget build(BuildContext context) {
//     return Column(
//       children: [
//         Container(
//           height: 400,
//           decoration: BoxDecoration(
//             color: widget.theme.colorScheme.surface,
//             borderRadius: BorderRadius.circular(12),
//             boxShadow: [
//               BoxShadow(
//                 color: Colors.black.withOpacity(0.05),
//                 blurRadius: 10,
//                 offset: const Offset(0, 2),
//               ),
//             ],
//           ),
//           child: SfCalendar(
//             view: CalendarView.month,
//             showTodayButton: true,
//             showNavigationArrow: true,
//             backgroundColor: widget.theme.colorScheme.surface,
//             headerStyle: CalendarHeaderStyle(
//               textStyle: widget.theme.textTheme.titleLarge?.copyWith(
//                 color: widget.theme.colorScheme.primary,
//                 fontWeight: FontWeight.bold,
//               ),
//             ),
//             cellBorderColor: widget.theme.colorScheme.outline.withOpacity(0.1),
//             todayHighlightColor: widget.theme.colorScheme.primary,
//             selectionDecoration: BoxDecoration(
//               color: widget.theme.colorScheme.primary.withOpacity(0.2),
//               shape: BoxShape.circle,
//             ),
//             monthViewSettings: MonthViewSettings(
//               showAgenda: false,
//               monthCellStyle: MonthCellStyle(
//                 textStyle: widget.theme.textTheme.bodyMedium?.copyWith(
//                   color: widget.theme.colorScheme.tertiary,
//                 ),
//                 leadingDatesTextStyle: widget.theme.textTheme.bodyMedium
//                     ?.copyWith(
//                       color: widget.theme.colorScheme.tertiary.withOpacity(0.5),
//                     ),
//                 trailingDatesTextStyle: widget.theme.textTheme.bodyMedium
//                     ?.copyWith(
//                       color: widget.theme.colorScheme.tertiary.withOpacity(0.5),
//                     ),
//               ),
//               appointmentDisplayMode: MonthAppointmentDisplayMode.indicator,
//             ),
//             dataSource: TaskDataSource(widget.tasks),
//             onTap: (CalendarTapDetails details) {
//               if (details.targetElement == CalendarElement.calendarCell) {
//                 widget.onDateSelected(details.date!);
//               }
//             },
//             monthCellBuilder: (context, details) {
//               return Container(
//                 decoration: BoxDecoration(
//                   border: Border.all(
//                     color: widget.theme.colorScheme.outline.withOpacity(0.1),
//                   ),
//                 ),
//                 child: Stack(
//                   children: [
//                     Center(
//                       child: Text(
//                         details.date.day.toString(),
//                         style: widget.theme.textTheme.bodyMedium?.copyWith(
//                           color:
//                               details.date.month == DateTime.now().month
//                                   ? widget.theme.colorScheme.tertiary
//                                   : widget.theme.colorScheme.tertiary
//                                       .withOpacity(0.5),
//                         ),
//                       ),
//                     ),
//                   ],
//                 ),
//               );
//             },
//           ),
//         ),
//         const SizedBox(height: 20),
//         EventsContainer(
//           selectedDate: widget.selectedDate,
//           tasks: widget.tasks,
//           theme: widget.theme,
//         ),
//       ],
//     );
//   }
// }

// class EventsContainer extends StatelessWidget {
//   final DateTime selectedDate;
//   final List<Task> tasks;
//   final ThemeData theme;

//   const EventsContainer({
//     Key? key,
//     required this.selectedDate,
//     required this.tasks,
//     required this.theme,
//   }) : super(key: key);

//   List<Task> get selectedDateTasks {
//     return tasks
//         .where(
//           (task) =>
//               task.dueDate.year == selectedDate.year &&
//               task.dueDate.month == selectedDate.month &&
//               task.dueDate.day == selectedDate.day,
//         )
//         .toList()
//       ..sort((a, b) {
//         return (a.dueTime.hour * 60 + a.dueTime.minute).compareTo(
//           b.dueTime.hour * 60 + b.dueTime.minute,
//         );
//       });
//   }

//   String _getMonthName(int month) {
//     const months = [
//       'January',
//       'February',
//       'March',
//       'April',
//       'May',
//       'June',
//       'July',
//       'August',
//       'September',
//       'October',
//       'November',
//       'December',
//     ];
//     return months[month - 1];
//   }

//   String _formatTime(TimeOfDay timeOfDay) {
//     final hour = timeOfDay.hourOfPeriod;
//     final minute = timeOfDay.minute.toString().padLeft(2, '0');
//     final period = timeOfDay.period == DayPeriod.am ? 'AM' : 'PM';
//     final displayHour = hour == 0 ? 12 : hour;
//     return '$displayHour:$minute $period';
//   }

//   Widget _buildEventCard(Task task) {
//     return Container(
//       margin: const EdgeInsets.only(bottom: 8),
//       padding: const EdgeInsets.all(12),
//       decoration: BoxDecoration(
//         color: _getStatusColor(task.status),
//         borderRadius: BorderRadius.circular(8),
//       ),
//       child: Column(
//         crossAxisAlignment: CrossAxisAlignment.start,
//         children: [
//           Text(
//             task.title,
//             style: theme.textTheme.titleSmall?.copyWith(
//               color: Colors.white,
//               fontWeight: FontWeight.bold,
//             ),
//           ),
//           const SizedBox(height: 4),
//           Text(
//             '${_formatTime(task.dueTime)} - ${_formatTime(TimeOfDay(hour: (task.dueTime.hour + 1) % 24, minute: task.dueTime.minute))}',
//             style: theme.textTheme.bodySmall?.copyWith(
//               color: Colors.white.withOpacity(0.9),
//             ),
//           ),
//         ],
//       ),
//     );
//   }

//   Color _getStatusColor(TaskStatus status) {
//     switch (status) {
//       case TaskStatus.completed:
//         return Colors.green;
//       case TaskStatus.inProgress:
//         return Colors.orange;
//       case TaskStatus.overdue:
//         return Colors.red;
//       case TaskStatus.todo:
//         return Colors.blue;
//     }
//   }

//   @override
//   Widget build(BuildContext context) {
//     return Container(
//       width: double.infinity,
//       padding: const EdgeInsets.all(16),
//       decoration: BoxDecoration(
//         color: theme.colorScheme.surface,
//         borderRadius: BorderRadius.circular(12),
//         boxShadow: [
//           BoxShadow(
//             color: Colors.black.withOpacity(0.05),
//             blurRadius: 10,
//             offset: const Offset(0, 2),
//           ),
//         ],
//       ),
//       child: Column(
//         crossAxisAlignment: CrossAxisAlignment.start,
//         children: [
//           Row(
//             children: [
//               Container(
//                 width: 4,
//                 height: 20,
//                 decoration: BoxDecoration(
//                   color: theme.colorScheme.primary,
//                   borderRadius: BorderRadius.circular(2),
//                 ),
//               ),
//               const SizedBox(width: 12),
//               Text(
//                 '${selectedDate.day} ${_getMonthName(selectedDate.month)}',
//                 style: theme.textTheme.titleMedium?.copyWith(
//                   fontWeight: FontWeight.bold,
//                 ),
//               ),
//             ],
//           ),
//           const SizedBox(height: 16),
//           if (selectedDateTasks.isEmpty)
//             Text(
//               'No events for this date',
//               style: theme.textTheme.bodyMedium?.copyWith(
//                 color: theme.colorScheme.tertiary.withOpacity(0.7),
//               ),
//             )
//           else
//             ...(selectedDateTasks
//                 .map((task) => _buildEventCard(task))
//                 .toList()),
//         ],
//       ),
//     );
//   }
// }
