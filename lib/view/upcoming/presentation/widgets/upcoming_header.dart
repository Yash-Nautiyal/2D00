import 'package:task_app/view/upcoming/upcoming.dart';

/// Fixed top of Upcoming: title + filter, month label + Today pill, and an
/// endless day strip. Bubbles pop in at the strip's edges when days with
/// open tasks are out of view that way (red dot when some are overdue).
/// Turns frosted ([t] 0 → 1) as the list scrolls under it.
class UpcomingHeader extends StatefulWidget {
  final double t;
  final DateTime now;
  final DateTime selected;
  final DateTime first; // first day of the strip
  final DateTime last;
  final Map<DateTime, DayMark> marks;
  final int filterCount;
  final VoidCallback onFilter;
  final ValueChanged<DateTime> onDay;

  const UpcomingHeader({
    super.key,
    required this.t,
    required this.now,
    required this.selected,
    required this.first,
    required this.last,
    required this.marks,
    required this.filterCount,
    required this.onFilter,
    required this.onDay,
  });

  /// Height below the status bar.
  static const height = 176.0;

  @override
  State<UpcomingHeader> createState() => _UpcomingHeaderState();
}

class _UpcomingHeaderState extends State<UpcomingHeader> {
  static const _cell = 56.0, _width = 48.0, _pad = 22.0, _edge = 16.0;
  late final _strip = ScrollController(
    initialScrollOffset: _offsetFor(widget.selected),
  );

  int _index(DateTime d) => daysBetween(widget.first, d);

  DateTime _day(int i) =>
      DateTime(widget.first.year, widget.first.month, widget.first.day + i);

  /// Puts [d] second from the left, so one earlier day stays in view.
  double _offsetFor(DateTime d) =>
      ((_index(d) - 1) * _cell).clamp(0, double.infinity);

  @override
  void initState() {
    super.initState();
    // Bubbles need the strip's size, known only after the first layout.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) setState(() {});
    });
  }

  @override
  void didUpdateWidget(UpcomingHeader old) {
    super.didUpdateWidget(old);
    if (old.selected != widget.selected) _reveal(widget.selected);
  }

  @override
  void dispose() {
    _strip.dispose();
    super.dispose();
  }

  /// Scrolls the strip only if [d] is not already fully in view.
  void _reveal(DateTime d) {
    if (!_strip.hasClients) return;
    final p = _strip.position;
    final x = _pad + _index(d) * _cell;
    final inView =
        x >= p.pixels + _edge &&
        x + _width <= p.pixels + p.viewportDimension - _edge;
    if (inView) return;
    _strip.animateTo(
      _offsetFor(d).clamp(0, p.maxScrollExtent),
      duration: const Duration(milliseconds: 420),
      curve: Curves.easeOutCubic,
    );
  }

  /// First and last day whose cell centre is in view (outside the fades).
  (DateTime, DateTime) _visible() {
    if (!_strip.hasClients || !_strip.position.hasViewportDimension) {
      return (widget.selected, widget.selected);
    }
    final p = _strip.position;
    const centre = _pad + _width / 2;
    final first = ((p.pixels + _edge - centre) / _cell).ceil();
    final last =
        ((p.pixels + p.viewportDimension - _edge - centre) / _cell).floor();
    return (_day(first), _day(last));
  }

  Future<void> _pickDate() async {
    final day = await pickDay(
      context,
      now: widget.now,
      title: 'Go to a date',
      action: 'Go',
      allowPast: true,
    );
    if (day != null) widget.onDay(day);
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final today = dateOnly(widget.now);
    final filtered = widget.filterCount > 0;

    return FrostedBar(
      t: widget.t,
      padding: EdgeInsets.only(top: MediaQuery.paddingOf(context).top),
      child: SizedBox(
        height: UpcomingHeader.height,
        child: ListenableBuilder(
          listenable: _strip,
          builder: (context, _) {
            final (from, to) = _visible();
            final hints = edgeHints(widget.marks, from, to);
            void jump(bool forward) {
              final d = nearestMark(
                widget.marks,
                forward ? to : from,
                forward: forward,
              );
              if (d != null) widget.onDay(d);
            }

            return Column(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(22, 10, 22, 0),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          'Upcoming',
                          style: AppTypography.title(30, c.ink),
                        ),
                      ),
                      Badge(
                        isLabelVisible: filtered,
                        label: Text('${widget.filterCount}'),
                        backgroundColor: c.today,
                        child: IconButton(
                          onPressed: widget.onFilter,
                          tooltip: 'Filter',
                          style: IconButton.styleFrom(
                            backgroundColor: filtered ? c.todayBg : c.surface,
                            fixedSize: const Size.square(44),
                          ),
                          icon: Icon(
                            Icons.tune_rounded,
                            color: filtered ? c.today : c.ink,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                SizedBox(
                  height: 40,
                  child: Padding(
                    // Left 12 + the button's own 10 lines the label up at 22.
                    padding: const EdgeInsets.fromLTRB(12, 0, 22, 0),
                    child: Row(
                      children: [
                        TextButton.icon(
                          onPressed: _pickDate,
                          iconAlignment: IconAlignment.end,
                          icon: const Icon(Icons.expand_more_rounded),
                          label: Text(monthLabel(from)),
                          style: TextButton.styleFrom(
                            foregroundColor: c.muted,
                            side: BorderSide.none,
                            textStyle: const TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                        const Spacer(),
                        AnimatedScale(
                          // Shown once today is not picked or has scrolled out of view.
                          scale:
                              widget.selected == today &&
                                      !today.isBefore(from) &&
                                      !today.isAfter(to)
                                  ? 0
                                  : 1,
                          duration: const Duration(milliseconds: 260),
                          curve: Curves.easeOutBack,
                          child: TextButton(
                            onPressed: () {
                              widget.onDay(today);
                              _reveal(today);
                            },
                            style: TextButton.styleFrom(
                              foregroundColor: c.today,
                              backgroundColor: c.todayBg,
                              side: BorderSide.none,
                              shape: const StadiumBorder(),
                              visualDensity: VisualDensity.compact,
                              textStyle: const TextStyle(
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            child: const Text('Today'),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 6),
                SizedBox(
                  height: 72,
                  child: Stack(
                    children: [
                      EdgeFade(
                        child: ListView.builder(
                          controller: _strip,
                          scrollDirection: Axis.horizontal,
                          physics: const BouncingScrollPhysics(),
                          padding: const EdgeInsets.symmetric(horizontal: _pad),
                          itemExtent: _cell,
                          itemCount: _index(widget.last) + 1,
                          itemBuilder: (_, i) {
                            final day = _day(i);
                            return Padding(
                              padding: const EdgeInsets.only(
                                right: _cell - _width,
                              ),
                              child: _DayCell(
                                day: day,
                                isToday: day == today,
                                isPast: day.isBefore(today),
                                isSelected: day == widget.selected,
                                mark: widget.marks[day],
                                onTap: () => widget.onDay(day),
                              ),
                            );
                          },
                        ),
                      ),
                      _EdgeBubble(
                        forward: false,
                        mark: hints.before,
                        onTap: () => jump(false),
                      ),
                      _EdgeBubble(
                        forward: true,
                        mark: hints.after,
                        onTap: () => jump(true),
                      ),
                    ],
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _DayCell extends StatelessWidget {
  final DateTime day;
  final bool isToday;
  final bool isPast;
  final bool isSelected;
  final DayMark? mark;
  final VoidCallback onTap;

  const _DayCell({
    required this.day,
    required this.isToday,
    required this.isPast,
    required this.isSelected,
    required this.mark,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final fg = isSelected ? Colors.white : (isToday ? c.today : c.ink);
    final dot =
        mark == DayMark.overdue
            ? c.overdue
            : (isSelected ? Colors.white : c.today);
    return Semantics(
      button: true,
      selected: isSelected,
      label:
          '${DateFormat('EEEE d MMMM').format(day)}'
          '${mark == DayMark.overdue ? ', overdue tasks' : (mark != null ? ', has tasks' : '')}',
      child: GestureDetector(
        onTap: onTap,
        child: AnimatedOpacity(
          duration: const Duration(milliseconds: 220),
          opacity: isPast && !isSelected ? .55 : 1,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 220),
            curve: Curves.easeOutCubic,
            decoration: BoxDecoration(
              color: isSelected ? c.fill : c.surface,
              borderRadius: BorderRadius.circular(16),
              border:
                  isToday && !isSelected
                      ? Border.all(color: c.today, width: 1.5)
                      : null,
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  DateFormat('EEE').format(day),
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: isSelected ? Colors.white70 : c.muted,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  '${day.day}',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                    color: fg,
                  ),
                ),
                const SizedBox(height: 4),
                AnimatedOpacity(
                  duration: const Duration(milliseconds: 220),
                  opacity: mark == null ? 0 : 1,
                  child: Container(
                    width: 6,
                    height: 6,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: dot,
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

/// Round arrow that pops out of a strip edge when tasks are off-screen
/// that way; its dot is red if some of them are overdue.
class _EdgeBubble extends StatelessWidget {
  final bool forward;
  final DayMark? mark;
  final VoidCallback onTap;

  const _EdgeBubble({
    required this.forward,
    required this.mark,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final show = mark != null;
    return Positioned(
      top: 0,
      bottom: 0,
      left: forward ? null : 4,
      right: forward ? 4 : null,
      child: Center(
        child: IgnorePointer(
          ignoring: !show,
          child: AnimatedScale(
            scale: show ? 1 : 0,
            alignment: forward ? Alignment.centerRight : Alignment.centerLeft,
            duration: const Duration(milliseconds: 320),
            curve: show ? Curves.easeOutBack : Curves.easeInCubic,
            child: Badge(
              smallSize: 10,
              alignment: forward ? Alignment.topRight : Alignment.topLeft,
              backgroundColor: mark == DayMark.overdue ? c.overdue : c.today,
              child: Material(
                color: c.surface,
                elevation: 4,
                shadowColor: Colors.black54,
                shape: CircleBorder(side: BorderSide(color: c.line)),
                child: InkWell(
                  onTap: onTap,
                  customBorder: const CircleBorder(),
                  child: Tooltip(
                    message: forward ? 'Later tasks' : 'Earlier tasks',
                    child: SizedBox.square(
                      dimension: 34,
                      child: Icon(
                        forward
                            ? Icons.chevron_right_rounded
                            : Icons.chevron_left_rounded,
                        color: c.ink,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
