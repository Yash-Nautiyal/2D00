import 'package:task_app/view/browse/browse.dart';

const _sortNames = {
  BrowseSort.date: 'Date',
  BrowseSort.priority: 'Priority',
  BrowseSort.title: 'Name',
};

/// A task on the rail: date (or time) on the left, task card on the right.
class BrowseRow extends StatelessWidget {
  final Task task;
  final DateTime now;
  final String label;
  final ValueChanged<Task> onOpen;
  final ValueChanged<Task> onToggle;

  const BrowseRow({
    super.key,
    required this.task,
    required this.now,
    required this.label,
    required this.onOpen,
    required this.onToggle,
  });

  @override
  Widget build(BuildContext context) => RailRow(
    label: label,
    labelColor:
        isLate(task, now) ? context.colors.overdue : context.colors.muted,
    child: TaskTile(
      task: task,
      now: now,
      onTap: () => onOpen(task),
      onToggle: () => onToggle(task),
    ),
  );
}

/// Tasks as a lazily built sliver, so long lists open without a stall.
class BrowseRows extends StatelessWidget {
  final List<Task> tasks;
  final DateTime now;
  final String Function(Task) label;
  final ValueChanged<Task> onOpen;
  final ValueChanged<Task> onToggle;

  const BrowseRows({
    super.key,
    required this.tasks,
    required this.now,
    required this.label,
    required this.onOpen,
    required this.onToggle,
  });

  @override
  Widget build(BuildContext context) => SliverList.builder(
    itemCount: tasks.length,
    findChildIndexCallback: (key) {
      final i = tasks.indexWhere((t) => ValueKey(t.id) == key);
      return i < 0 ? null : i;
    },
    itemBuilder:
        (_, i) => BrowseRow(
          key: ValueKey(tasks[i].id),
          task: tasks[i],
          now: now,
          label: label(tasks[i]),
          onOpen: onOpen,
          onToggle: onToggle,
        ),
  );
}

/// An opened list or tag, expanded in place (a sliver): title, count, sort
/// menu and its tasks.
class ListPanel extends StatelessWidget {
  final String title;
  final Color color;
  final List<Task> tasks; // already sorted
  final DateTime now;
  final BrowseSort sort;
  final ValueChanged<BrowseSort> onSort;
  final ValueChanged<Task> onOpen;
  final ValueChanged<Task> onToggle;

  const ListPanel({
    super.key,
    required this.title,
    required this.color,
    required this.tasks,
    required this.now,
    required this.sort,
    required this.onSort,
    required this.onOpen,
    required this.onToggle,
  });

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final header = Padding(
      padding: const EdgeInsets.only(top: 20, bottom: 6),
      child: Row(
        children: [
          Expanded(
            child: Text(
              title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w800,
                color: color,
              ),
            ),
          ),
          Text(
            tasks.length == 1 ? '1 task' : '${tasks.length} tasks',
            style: TextStyle(fontSize: 14, color: c.muted),
          ),
          if (tasks.length > 1)
            PopupMenuButton<BrowseSort>(
              tooltip: 'Sort',
              initialValue: sort,
              onSelected: onSort,
              color: c.surface,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
              ),
              itemBuilder:
                  (_) => [
                    for (final MapEntry(key: s, value: name)
                        in _sortNames.entries)
                      PopupMenuItem(
                        value: s,
                        child: Row(
                          children: [
                            Expanded(
                              child: Text(name, style: TextStyle(color: c.ink)),
                            ),
                            if (s == sort)
                              Icon(Icons.check_rounded, color: c.accent),
                          ],
                        ),
                      ),
                  ],
              child: Padding(
                padding: const EdgeInsets.fromLTRB(12, 8, 0, 8),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.swap_vert_rounded, size: 18, color: c.accent),
                    const SizedBox(width: 2),
                    Text(
                      _sortNames[sort]!,
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                        color: c.accent,
                      ),
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
    return SliverMainAxisGroup(
      slivers: [
        SliverToBoxAdapter(child: header),
        if (tasks.isEmpty)
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 12),
              child: Text(
                'Nothing here right now.',
                style: TextStyle(fontSize: 15, color: c.muted),
              ),
            ),
          )
        else
          BrowseRows(
            tasks: tasks,
            now: now,
            label: (t) => browseLabel(t, now),
            onOpen: onOpen,
            onToggle: onToggle,
          ),
      ],
    );
  }
}

/// Completed, expanded in place (a sliver): a 7-day bar chart, then
/// finished tasks grouped by the day they were done.
class DonePanel extends StatelessWidget {
  final List<Task> tasks;
  final DateTime now;
  final ValueChanged<Task> onOpen;
  final ValueChanged<Task> onToggle;

  const DonePanel({
    super.key,
    required this.tasks,
    required this.now,
    required this.onOpen,
    required this.onToggle,
  });

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final days = doneByDay(tasks);
    // Day headings and tasks in one flat list, built lazily.
    final items = [
      for (final (day, done) in days) ...[(day, done.length), ...done],
    ];
    return SliverMainAxisGroup(
      slivers: [
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.only(top: 20),
            child:
                days.isEmpty
                    ? Text(
                      'Nothing finished yet. Ticked-off tasks show up here.',
                      style: TextStyle(fontSize: 15, color: c.muted),
                    )
                    : _WeekChart(week: weekDone(tasks, now), now: now),
          ),
        ),
        SliverList.builder(
          itemCount: items.length,
          itemBuilder:
              (_, i) => switch (items[i]) {
                (DateTime day, int n) => SectionTitle(
                  title: dayHeading(day, now),
                  count: '$n done',
                  color: isSameDay(day, now) ? c.today : c.ink,
                ),
                final Task t => BrowseRow(
                  key: ValueKey(t.id),
                  task: t,
                  now: now,
                  label: t.completedAt == null ? '' : shortTime(t.completedAt!),
                  onOpen: onOpen,
                  onToggle: onToggle,
                ),
                _ => const SizedBox.shrink(),
              },
        ),
      ],
    );
  }
}

class _WeekChart extends StatelessWidget {
  final List<int> week; // oldest first, ends today
  final DateTime now;

  const _WeekChart({required this.week, required this.now});

  static const _barMax = 64.0;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final total = week.fold(0, (a, b) => a + b);
    final most = week.fold(1, (a, b) => b > a ? b : a);
    final today = dateOnly(now);
    DateTime day(int i) => DateTime(today.year, today.month, today.day - 6 + i);
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 12),
      decoration: BoxDecoration(
        color: c.surface,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.baseline,
            textBaseline: TextBaseline.alphabetic,
            children: [
              Expanded(
                child: Text(
                  'Last 7 days',
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    color: c.ink,
                  ),
                ),
              ),
              Text(
                '$total done',
                style: TextStyle(fontSize: 14, color: c.muted),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              for (final (i, n) in week.indexed)
                Expanded(
                  child: Semantics(
                    label: '${DateFormat('EEEE').format(day(i))}, $n done',
                    child: Column(
                      children: [
                        Text(
                          n == 0 ? '' : '$n',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: c.muted,
                          ),
                        ),
                        const SizedBox(height: 4),
                        TweenAnimationBuilder<double>(
                          tween: Tween(begin: 0, end: n / most),
                          duration: const Duration(milliseconds: 500),
                          curve: Curves.easeOutCubic,
                          builder:
                              (_, v, __) => Container(
                                width: 18,
                                height: 4 + (_barMax - 4) * v,
                                decoration: BoxDecoration(
                                  color: c.accent.withValues(
                                    alpha: i == 6 ? 1 : .45,
                                  ),
                                  borderRadius: BorderRadius.circular(6),
                                ),
                              ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          DateFormat('E').format(day(i)).substring(0, 1),
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight:
                                i == 6 ? FontWeight.w800 : FontWeight.w600,
                            color: i == 6 ? c.ink : c.muted,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}
