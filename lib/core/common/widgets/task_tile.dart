import 'package:flutter/material.dart';
import 'package:task_app/core/core.dart';

/// The one task card used on Today and Upcoming: priority ring, title and a
/// meta line (lateness, tags, subtasks). Completing it animates the ring,
/// the strike-through and the fade.
class TaskTile extends StatelessWidget {
  final Task task;
  final DateTime now;
  final VoidCallback onTap;
  final VoidCallback onToggle;

  const TaskTile({
    super.key,
    required this.task,
    required this.now,
    required this.onTap,
    required this.onToggle,
  });

  static const _quick = Duration(milliseconds: 280);

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final done = isDone(task);
    final late = isLate(task, now);
    final subsDone = task.subtasks.where((s) => s.isCompleted).length;
    final meta = [
      ...task.tags.map((t) => '#$t'),
      if (task.subtasks.isNotEmpty)
        '$subsDone/${task.subtasks.length} subtasks',
    ].join(' · ');

    return AnimatedOpacity(
      opacity: done ? .6 : 1,
      duration: _quick,
      child: Material(
        color: c.surface,
        borderRadius: BorderRadius.circular(16),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(16),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(6, 6, 14, 6),
            child: Row(
              children: [
                TaskRing(
                  done: done,
                  color: priorityColor(task.priority, c),
                  onTap: onToggle,
                ),
                const SizedBox(width: 4),
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        AnimatedDefaultTextStyle(
                          duration: _quick,
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w600,
                            color: done ? c.muted : c.ink,
                            decoration:
                                done
                                    ? TextDecoration.lineThrough
                                    : TextDecoration.none,
                            decorationColor: c.muted,
                          ),
                          child: Text(
                            task.title,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        // Only the late label fades and slides in/out with
                        // the tick; the tags stay where they are.
                        AnimatedSize(
                          duration: _quick,
                          curve: Curves.easeOutCubic,
                          alignment: Alignment.topLeft,
                          child:
                              late || meta.isNotEmpty
                                  ? DefaultTextStyle.merge(
                                    style: TextStyle(
                                      fontSize: 13.5,
                                      color: c.muted,
                                    ),
                                    child: Row(
                                      children: [
                                        AnimatedSwitcher(
                                          duration: _quick,
                                          transitionBuilder:
                                              (child, a) => FadeTransition(
                                                opacity: a,
                                                child: SizeTransition(
                                                  sizeFactor: a,
                                                  axis: Axis.horizontal,
                                                  axisAlignment: -1,
                                                  child: child,
                                                ),
                                              ),
                                          child:
                                              late
                                                  ? Text(
                                                    meta.isEmpty
                                                        ? lateLabel(
                                                          task.dueDate,
                                                          now,
                                                        )
                                                        : '${lateLabel(task.dueDate, now)} · ',
                                                    style: TextStyle(
                                                      color: c.overdue,
                                                      fontWeight:
                                                          FontWeight.w700,
                                                    ),
                                                  )
                                                  : const SizedBox.shrink(),
                                        ),
                                        Flexible(
                                          child: Text(
                                            meta,
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                          ),
                                        ),
                                      ],
                                    ),
                                  )
                                  : const SizedBox(width: double.infinity),
                        ),
                      ],
                    ),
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
