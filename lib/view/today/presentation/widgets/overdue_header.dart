import 'package:task_app/view/today/today.dart';

/// Pinned overdue card shown when every open task is late. Full card at rest
/// (badge, "5 tasks overdue", oldest, two equal buttons); shrinks to a
/// one-line bar with the same actions as the timeline scrolls under it.
/// Both states keep even padding on every side.
class OverdueHeader extends SliverPersistentHeaderDelegate {
  final List<Task> late; // oldest first
  final DateTime now;
  final VoidCallback onMoveAll;
  final VoidCallback onPickDate;

  const OverdueHeader({
    required this.late,
    required this.now,
    required this.onMoveAll,
    required this.onPickDate,
  });

  @override
  double get maxExtent => 154;

  @override
  double get minExtent => 72;

  @override
  bool shouldRebuild(OverdueHeader old) => true;

  @override
  Widget build(
    BuildContext context,
    double shrinkOffset,
    bool overlapsContent,
  ) {
    final c = context.colors;
    final t = (shrinkOffset / (maxExtent - minExtent)).clamp(0.0, 1.0);
    final n = late.length;
    // Short lists can't scroll the card fully shut, so the compact row keeps
    // the same gap on every side at whatever height the card rests.
    final gap = ((lerpDouble(maxExtent, minExtent, t)! - 16 - 40) / 2).clamp(
      8.0,
      16.0,
    );
    const pill = StadiumBorder();
    const label = TextStyle(fontSize: 15, fontWeight: FontWeight.w700);
    final moveStyle = FilledButton.styleFrom(
      backgroundColor: AppPallete.errorDark,
      foregroundColor: Colors.white,
      shape: pill,
      textStyle: label,
      minimumSize: const Size(0, 44),
      padding: const EdgeInsets.symmetric(horizontal: 12),
    );
    final badge = Container(
      width: 40,
      height: 40,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: c.overdue.withValues(alpha: .14),
      ),
      child: Icon(Icons.schedule_rounded, size: 22, color: c.overdue),
    );

    final full = Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Row(
          children: [
            badge,
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '$n ${n == 1 ? 'task' : 'tasks'} overdue',
                    style: AppTypography.title(22, c.overdue),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    'Oldest: ${lateLabel(late.first.dueDate, now).toLowerCase()}',
                    style: TextStyle(fontSize: 14, color: c.overdue),
                  ),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),
        Row(
          children: [
            Expanded(
              child: FilledButton(
                onPressed: onMoveAll,
                style: moveStyle,
                child: const Text('Move to today'),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: FilledButton(
                onPressed: onPickDate,
                style: moveStyle.copyWith(
                  backgroundColor: WidgetStatePropertyAll(
                    c.overdue.withValues(alpha: .14),
                  ),
                  foregroundColor: WidgetStatePropertyAll(c.overdue),
                ),
                child: const Text('Pick a date'),
              ),
            ),
          ],
        ),
      ],
    );

    final compact = Row(
      children: [
        badge,
        const SizedBox(width: 10),
        Expanded(
          child: Text(
            '$n overdue',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w700,
              color: c.overdue,
            ),
          ),
        ),
        IconButton(
          onPressed: onPickDate,
          tooltip: 'Pick a date',
          padding: EdgeInsets.zero,
          constraints: BoxConstraints.tight(const Size.square(40)),
          icon: Icon(Icons.event_outlined, color: c.overdue),
        ),
        const SizedBox(width: 4),
        FilledButton(
          onPressed: onMoveAll,
          style: moveStyle.copyWith(
            minimumSize: const WidgetStatePropertyAll(Size(0, 40)),
            padding: const WidgetStatePropertyAll(
              EdgeInsets.symmetric(horizontal: 16),
            ),
            tapTargetSize: MaterialTapTargetSize.shrinkWrap,
          ),
          child: const Text('Move to today'),
        ),
      ],
    );

    return FrostedBar(
      t: t,
      padding: const EdgeInsets.fromLTRB(22, 8, 22, 8),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(lerpDouble(24, 28, t)!),
        child: ColoredBox(
          // Dark overdueBg is translucent; blend it so the list never shows through.
          color: Color.alphaBlend(
            c.overdueBg,
            Theme.of(context).scaffoldBackgroundColor,
          ),
          child: Stack(
            children: [
              Positioned.fill(
                child: IgnorePointer(
                  ignoring: t > .4,
                  child: Opacity(
                    opacity: (1 - t / .4).clamp(0.0, 1.0),
                    // Centered so the spare height splits evenly top/bottom.
                    child: OverflowBox(
                      maxHeight: double.infinity,
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: full,
                      ),
                    ),
                  ),
                ),
              ),
              Positioned.fill(
                child: IgnorePointer(
                  ignoring: t < .35,
                  child: Opacity(
                    opacity: ((t - .35) / .3).clamp(0.0, 1.0),
                    child: Padding(
                      padding: EdgeInsets.all(gap),
                      child: compact,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
