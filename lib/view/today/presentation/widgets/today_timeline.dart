import 'package:task_app/view/today/today.dart';

/// Stable key of a timeline row.
Object _keyOf(TimelineEntry e) => switch (e) {
  TaskEntry(:final task) => task.id,
  NowEntry() => 'now',
  FreeEntry(:final until) => 'free-$until',
};

/// The hour rail (a sliver): a time column on the left, tasks on a vertical
/// line, the green now line and free gaps. Rows are built only as they
/// scroll into view. The first screen of rows, and tasks added later, slide
/// in one after another; rows reached by scrolling just appear.
class TodayTimeline extends StatefulWidget {
  final List<TimelineEntry> entries;
  final DateTime now;
  final ValueChanged<Task> onOpen;
  final ValueChanged<Task> onToggle;

  const TodayTimeline({
    super.key,
    required this.entries,
    required this.now,
    required this.onOpen,
    required this.onToggle,
  });

  @override
  State<TodayTimeline> createState() => _TodayTimelineState();
}

class _TodayTimelineState extends State<TodayTimeline> {
  static const _labelWidth = 58.0;
  static const _intro = Duration(milliseconds: 1100); // longest delay + run

  late Set<Object> _known = widget.entries.map(_keyOf).toSet();
  // Rows that play the slide-in: the first screen, then newly added ones.
  late final Set<Object> _animate = widget.entries.take(8).map(_keyOf).toSet();
  Timer? _settle;

  @override
  void initState() {
    super.initState();
    _settleLater();
  }

  @override
  void didUpdateWidget(TodayTimeline old) {
    super.didUpdateWidget(old);
    final keys = widget.entries.map(_keyOf).toSet();
    final added = keys.difference(_known);
    _known = keys;
    if (added.isNotEmpty) {
      _animate.addAll(added);
      _settleLater();
    }
  }

  @override
  void dispose() {
    _settle?.cancel();
    super.dispose();
  }

  /// Once the slide-ins have played, rows stop animating, so a row rebuilt
  /// after scrolling back does not slide in again.
  void _settleLater() {
    _settle?.cancel();
    _settle = Timer(_intro * timeDilation, () {
      if (mounted) setState(_animate.clear);
    });
  }

  @override
  Widget build(BuildContext context) {
    final TodayTimeline(:entries, :now, :onOpen, :onToggle) = widget;
    final c = context.colors;
    final still = MediaQuery.disableAnimationsOf(context);

    Widget row(String label, Color labelColor, Widget child) =>
        RailRow(label: label, labelColor: labelColor, child: child);

    Widget nowLine() => Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(
        children: [
          SizedBox(
            width: _labelWidth + 4,
            child: Align(
              alignment: Alignment.centerRight,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
                decoration: BoxDecoration(
                  color: c.todayBg,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  clock(now),
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: c.today,
                  ),
                ),
              ),
            ),
          ),
          SizedBox.square(
            dimension: 12,
            child: Stack(
              clipBehavior: Clip.none,
              alignment: Alignment.center,
              children: [
                if (!still)
                  CircleAvatar(radius: 6, backgroundColor: c.accent)
                      .animate(onPlay: (a) => a.repeat())
                      .scaleXY(
                        end: 2.4,
                        duration: 1600.ms,
                        curve: Curves.easeOut,
                      )
                      .fadeOut(duration: 1600.ms),
                CircleAvatar(radius: 6, backgroundColor: c.accent),
              ],
            ),
          ),
          Expanded(child: Container(height: 2, color: c.accent)),
        ],
      ),
    );

    Widget entry(int i) {
      final e = entries[i];
      final key = _keyOf(e);
      final child = switch (e) {
        TaskEntry(:final task) => row(
          railLabel(task, now),
          isLate(task, now) ? c.overdue : c.muted,
          TaskTile(
            task: task,
            now: now,
            onTap: () => onOpen(task),
            onToggle: () => onToggle(task),
          ),
        ),
        NowEntry() => nowLine(),
        FreeEntry(:final until) => row(
          '',
          c.muted,
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 13),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: c.line, width: 1.5),
            ),
            child: Row(
              children: [
                Icon(Icons.wb_sunny_outlined, size: 16, color: c.muted),
                const SizedBox(width: 8),
                Text(
                  until == null
                      ? 'Rest of today is free'
                      : 'Free until ${shortTime(until)}',
                  style: TextStyle(fontSize: 14, color: c.muted),
                ),
              ],
            ),
          ),
        ),
      };
      if (!_animate.contains(key)) {
        return KeyedSubtree(key: ValueKey(key), child: child);
      }
      return child
          .animate(key: ValueKey(key))
          .fadeIn(
            duration: 500.ms,
            delay: (50 * (i < 8 ? i : 8)).ms,
            curve: Curves.easeOutCubic,
          )
          .slideY(begin: .06, duration: 600.ms, curve: Curves.easeOutQuart);
    }

    return SliverPadding(
      padding: const EdgeInsets.only(top: 18),
      sliver: SliverList.builder(
        itemCount: entries.length,
        findChildIndexCallback: (k) {
          final i = entries.indexWhere((e) => ValueKey(_keyOf(e)) == k);
          return i < 0 ? null : i;
        },
        itemBuilder: (_, i) => entry(i),
      ),
    );
  }
}
