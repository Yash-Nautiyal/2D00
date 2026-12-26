import 'package:task_app/view/task_detail/task_detail.dart';

const _cardRadius = BorderRadius.all(Radius.circular(18));
const _quick = Duration(milliseconds: 280);

/// Flag pill showing the priority; tap to pick another.
class PriorityPill extends StatelessWidget {
  final TaskPriority priority;
  final ValueChanged<TaskPriority> onPick;

  const PriorityPill({super.key, required this.priority, required this.onPick});

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final color = priorityColor(priority, c);
    return PopupMenuButton<TaskPriority>(
      onSelected: onPick,
      tooltip: 'Change priority',
      color: c.surface,
      elevation: 8,
      position: PopupMenuPosition.under,
      shape: const RoundedRectangleBorder(borderRadius: _cardRadius),
      popUpAnimationStyle: const AnimationStyle(
        duration: Duration(milliseconds: 240),
        reverseDuration: Duration(milliseconds: 160),
        curve: Curves.easeOutCubic,
      ),
      itemBuilder:
          (_) => [
            for (final p in TaskPriority.values.reversed)
              PopupMenuItem(
                value: p,
                child: Row(
                  children: [
                    Icon(
                      Icons.flag_rounded,
                      size: 18,
                      color: priorityColor(p, c),
                    ),
                    const SizedBox(width: 10),
                    Text(
                      getPriorityText(p),
                      style: TextStyle(
                        color: c.ink,
                        fontWeight: p == priority ? FontWeight.w700 : null,
                      ),
                    ),
                  ],
                ),
              ),
          ],
      // Colour eases, width eases, and the label cross-fades: no jumps.
      child: AnimatedContainer(
        duration: _quick,
        curve: Curves.easeOutCubic,
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        decoration: ShapeDecoration(
          shape: const StadiumBorder(),
          color: color.withValues(alpha: .14),
        ),
        child: AnimatedSize(
          duration: _quick,
          curve: Curves.easeOutCubic,
          child: AnimatedSwitcher(
            duration: _quick,
            layoutBuilder:
                (current, previous) => Stack(
                  alignment: Alignment.centerLeft,
                  children: [...previous, if (current != null) current],
                ),
            child: Row(
              key: ValueKey(priority),
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.flag_rounded, size: 16, color: color),
                const SizedBox(width: 6),
                Text(
                  '${getPriorityText(priority)} priority',
                  style: TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w700,
                    color: color,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// When it's due: day on top, time and how late / how soon below, and a
/// Change button. Red tint only when overdue.
class TimeCard extends StatelessWidget {
  final Task task;
  final DateTime now;
  final VoidCallback onChange;

  const TimeCard({
    super.key,
    required this.task,
    required this.now,
    required this.onChange,
  });

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final late = isLate(task, now);
    return Container(
      padding: const EdgeInsets.fromLTRB(14, 14, 8, 14),
      decoration: BoxDecoration(color: c.surface, borderRadius: _cardRadius),
      child: Row(
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: late ? c.overdueBg : c.todayBg,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(
              late ? Icons.schedule_rounded : Icons.event_rounded,
              color: late ? c.overdue : c.today,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  dayHeading(task.dueDate, now),
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                    color: c.ink,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  dueLine(task, now),
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: late ? FontWeight.w600 : null,
                    color: late ? c.overdue : c.muted,
                  ),
                ),
              ],
            ),
          ),
          TextButton(
            onPressed: onChange,
            style: TextButton.styleFrom(
              foregroundColor: c.today,
              side: BorderSide.none,
              textStyle: const TextStyle(fontWeight: FontWeight.w700),
            ),
            child: const Text('Change'),
          ),
        ],
      ),
    );
  }
}

/// Collapsed "Subtasks · 1 of 2" row with a progress bar; opens to the list.
class SubtaskCard extends StatefulWidget {
  final Task task;
  final void Function(SubTask sub, bool done) onToggle;

  const SubtaskCard({super.key, required this.task, required this.onToggle});

  @override
  State<SubtaskCard> createState() => _SubtaskCardState();
}

class _SubtaskCardState extends State<SubtaskCard> {
  bool _open = false;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final subs = widget.task.subtasks;
    final done = subs.where((s) => s.isCompleted).length;

    return Material(
      color: c.surface,
      borderRadius: _cardRadius,
      clipBehavior: Clip.antiAlias,
      child: AnimatedSize(
        duration: _quick,
        curve: Curves.easeOutCubic,
        alignment: Alignment.topCenter,
        child: Column(
          children: [
            InkWell(
              onTap: () => setState(() => _open = !_open),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 14, 12, 14),
                child: Column(
                  children: [
                    Row(
                      children: [
                        Icon(Icons.checklist_rounded, color: c.muted),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Text(
                            'Subtasks',
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w600,
                              color: c.ink,
                            ),
                          ),
                        ),
                        Text(
                          subtaskProgress(widget.task),
                          style: TextStyle(fontSize: 14, color: c.muted),
                        ),
                        AnimatedRotation(
                          turns: _open ? .5 : 0,
                          duration: _quick,
                          child: Icon(
                            Icons.expand_more_rounded,
                            color: c.muted,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    TweenAnimationBuilder<double>(
                      tween: Tween(end: done / subs.length),
                      duration: _quick,
                      curve: Curves.easeOutCubic,
                      builder:
                          (_, v, __) => LinearProgressIndicator(
                            value: v,
                            minHeight: 4,
                            borderRadius: BorderRadius.circular(2),
                            backgroundColor: c.line,
                            color: c.accent,
                          ),
                    ),
                  ],
                ),
              ),
            ),
            if (_open)
              for (final s in subs)
                InkWell(
                  onTap: () => widget.onToggle(s, !s.isCompleted),
                  child: Padding(
                    padding: const EdgeInsets.only(left: 4, right: 16),
                    child: Row(
                      children: [
                        TaskRing(
                          done: s.isCompleted,
                          color: c.muted,
                          size: 20,
                          onTap: () => widget.onToggle(s, !s.isCompleted),
                        ),
                        const SizedBox(width: 4),
                        Expanded(
                          child: AnimatedDefaultTextStyle(
                            duration: _quick,
                            style: TextStyle(
                              fontSize: 15,
                              color: s.isCompleted ? c.muted : c.ink,
                              decoration:
                                  s.isCompleted
                                      ? TextDecoration.lineThrough
                                      : TextDecoration.none,
                              decorationColor: c.muted,
                            ),
                            child: Text(s.title),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
            if (_open) const SizedBox(height: 8),
          ],
        ),
      ),
    );
  }
}

/// The task's note in a card.
class NoteCard extends StatelessWidget {
  final String note;

  const NoteCard({super.key, required this.note});

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(color: c.surface, borderRadius: _cardRadius),
      child: Text(
        note,
        style: TextStyle(fontSize: 15, height: 1.45, color: c.ink),
      ),
    );
  }
}

/// The task's tags as loose chips, not inside a card.
class TagRow extends StatelessWidget {
  final List<String> tags;

  const TagRow({super.key, required this.tags});

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        for (final t in tags)
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            decoration: ShapeDecoration(
              shape: const StadiumBorder(),
              color: c.surface,
            ),
            child: Text(
              '#$t',
              style: TextStyle(
                fontSize: 13.5,
                fontWeight: FontWeight.w600,
                color: c.muted,
              ),
            ),
          ),
      ],
    );
  }
}
