import 'package:task_app/view/upcoming/upcoming.dart';

/// One day: title with count, open tasks on the rail, and the day's done
/// tasks behind "Show n done".
class DaySection extends StatefulWidget {
  final UpcomingDay day;
  final DateTime now;
  final ValueChanged<Task> onOpen;
  final ValueChanged<Task> onToggle;

  const DaySection({
    super.key,
    required this.day,
    required this.now,
    required this.onOpen,
    required this.onToggle,
  });

  @override
  State<DaySection> createState() => _DaySectionState();
}

class _DaySectionState extends State<DaySection> {
  bool _showDone = false;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final DaySection(:day, :now, :onOpen, :onToggle) = widget;
    final isToday = isSameDay(day.date, now);

    Widget row(Task t) => RailRow(
      key: ValueKey(t.id),
      label: shortTime(t.dueDate),
      labelColor: isLate(t, now) ? c.overdue : c.muted,
      child: TaskTile(
        task: t,
        now: now,
        onTap: () => onOpen(t),
        onToggle: () => onToggle(t),
      ),
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SectionTitle(
          title: dayHeading(day.date, now),
          count: dayCount(day, now),
          color: isToday ? c.today : c.ink,
        ),
        ...day.open.map(row),
        if (day.done.isNotEmpty) ...[
          Align(
            alignment: Alignment.centerLeft,
            child: TextButton.icon(
              onPressed: () => setState(() => _showDone = !_showDone),
              style: TextButton.styleFrom(
                foregroundColor: c.muted,
                side: BorderSide.none,
                padding: const EdgeInsets.only(left: 70, right: 12),
              ),
              icon: AnimatedRotation(
                turns: _showDone ? .5 : 0,
                duration: const Duration(milliseconds: 220),
                child: const Icon(Icons.expand_more_rounded, size: 18),
              ),
              label: Text(
                _showDone ? 'Hide done' : 'Show ${day.done.length} done',
              ),
            ),
          ),
          AnimatedSize(
            duration: const Duration(milliseconds: 280),
            curve: Curves.easeOutCubic,
            alignment: Alignment.topCenter,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [if (_showDone) ...day.done.map(row)],
            ),
          ),
        ],
      ],
    );
  }
}
