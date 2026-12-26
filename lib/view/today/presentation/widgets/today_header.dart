import 'package:task_app/view/today/today.dart';

/// Pinned Today header. Sits under the status bar, collapses from a big title
/// with the date to a compact frosted bar, and the progress ring animates.
class TodayHeader extends SliverPersistentHeaderDelegate {
  final double topInset;
  final bool divider;
  final DateTime now;
  final int done;
  final int total;
  final String initials;
  final VoidCallback onAvatar;

  const TodayHeader({
    required this.topInset,
    required this.divider,
    required this.now,
    required this.done,
    required this.total,
    required this.initials,
    required this.onAvatar,
  });

  @override
  double get maxExtent => topInset + 92;

  @override
  double get minExtent => topInset + 58;

  // Always rebuild: it also follows theme changes and is cheap to draw.
  @override
  bool shouldRebuild(TodayHeader old) => true;

  @override
  Widget build(
    BuildContext context,
    double shrinkOffset,
    bool overlapsContent,
  ) {
    final c = context.colors;
    final t = (shrinkOffset / (maxExtent - minExtent)).clamp(0.0, 1.0);
    final ring = lerpDouble(44, 34, t)!;

    return FrostedBar(
      t: t,
      divider: divider,
      padding: EdgeInsets.fromLTRB(22, topInset, 22, 0),
      child: Row(
        children: [
          Expanded(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Today',
                  style: AppTypography.title(lerpDouble(34, 22, t)!, c.ink),
                ),
                ClipRect(
                  child: Align(
                    alignment: Alignment.topLeft,
                    heightFactor: 1 - t,
                    child: Opacity(
                      opacity: (1 - t * 1.6).clamp(0.0, 1.0),
                      child: Padding(
                        padding: const EdgeInsets.only(top: 4),
                        child: Text(
                          longDate(now),
                          style: TextStyle(fontSize: 15, color: c.muted),
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
          if (total > 0)
            Semantics(
              label: '$done of $total done today',
              child: SizedBox.square(
                dimension: ring,
                child: TweenAnimationBuilder<double>(
                  tween: Tween(begin: 0, end: done / total),
                  duration: const Duration(milliseconds: 900),
                  curve: Curves.easeOutQuart,
                  builder:
                      (_, value, __) => Stack(
                        fit: StackFit.expand,
                        children: [
                          CircularProgressIndicator(
                            value: value,
                            strokeWidth: 4,
                            strokeCap: StrokeCap.round,
                            backgroundColor: c.surface,
                            color: c.accent,
                          ),
                          Center(
                            child: Text(
                              '$done/$total',
                              style: TextStyle(
                                fontSize: lerpDouble(12, 10.5, t),
                                fontWeight: FontWeight.w700,
                                color: c.ink,
                              ),
                            ),
                          ),
                        ],
                      ),
                ),
              ),
            ),
          if (total > 0) const SizedBox(width: 12),
          // Same size as the ring so the pair lines up.
          Tooltip(
            message: 'Settings',
            child: InkResponse(
              onTap: onAvatar,
              radius: ring / 2 + 4,
              child: CircleAvatar(
                radius: ring / 2,
                backgroundColor: c.todayBg,
                child: Text(
                  initials,
                  style: TextStyle(
                    color: c.today,
                    fontWeight: FontWeight.w700,
                    fontSize: lerpDouble(14, 12, t),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
