import 'package:task_app/view/upcoming/upcoming.dart';

/// Upcoming tab: pick a day on the strip (past or future) and see just that
/// day's tasks. Starts on today.
class UpcomingView extends StatefulWidget {
  final String userId;
  final ValueChanged<Task> onOpenTask;
  final VoidCallback onAdd;
  final Future<void> Function() onRefresh;

  const UpcomingView({
    super.key,
    required this.userId,
    required this.onOpenTask,
    required this.onAdd,
    required this.onRefresh,
  });

  @override
  State<UpcomingView> createState() => _UpcomingViewState();
}

class _UpcomingViewState extends State<UpcomingView> {
  final _scroll = ScrollController();
  UpcomingFilter _filter = const UpcomingFilter();
  late DateTime _selected = dateOnly(DateTime.now());
  bool _forward = true;

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  void _select(DateTime day) {
    if (day == _selected) return;
    setState(() {
      _forward = day.isAfter(_selected);
      _selected = day;
    });
    if (_scroll.hasClients) _scroll.jumpTo(0);
  }

  void _setFilter(UpcomingFilter filter) {
    setState(() => _filter = filter);
    if (_scroll.hasClients) _scroll.jumpTo(0);
  }

  @override
  Widget build(BuildContext context) {
    final bloc = context.read<DashboardBloc>();
    final headerHeight =
        MediaQuery.paddingOf(context).top + UpcomingHeader.height;

    return VisibleBlocBuilder<DashboardBloc, DashboardState>(
      buildWhen: (_, s) => s is! DashboardListenState,
      builder: (context, state) {
        if (state is! DashboardDataLoadedState) {
          return const Center(child: CircularProgressIndicator());
        }
        final now = DateTime.now();
        final tasks = state.alltasks;
        final (first, last) = stripRange(tasks, now, _selected);
        final day = planDay(tasks, _selected, _filter);

        Future<void> filter() async {
          final picked = await pickUpcomingFilter(
            context,
            current: _filter,
            tags: allTags(tasks),
          );
          if (picked != null) _setFilter(picked);
        }

        final content =
            day.open.isEmpty && day.done.isEmpty
                ? _EmptyCard(
                  day: _selected,
                  now: now,
                  filtered: _filter.count > 0,
                  onAdd: widget.onAdd,
                  onClear: () => _setFilter(const UpcomingFilter()),
                )
                : DaySection(
                  key: ValueKey(_selected),
                  day: day,
                  now: now,
                  onOpen: widget.onOpenTask,
                  onToggle:
                      (t) => bloc.add(
                        DashboardUpdateTaskStatusEvent(
                          userId: widget.userId,
                          taskId: t.id,
                          isCompleted: !isDone(t),
                        ),
                      ),
                );

        return Stack(
          children: [
            EdgeFade(
              start: false,
              child: CustomScrollView(
                controller: _scroll,
                physics: const BouncingScrollPhysics(
                  parent: AlwaysScrollableScrollPhysics(),
                ),
                slivers: [
                  SliverToBoxAdapter(child: SizedBox(height: headerHeight)),
                  CupertinoSliverRefreshControl(onRefresh: widget.onRefresh),
                  SliverPadding(
                    // Clears the floating dock (it is part of the bottom padding).
                    padding: EdgeInsets.fromLTRB(
                      22,
                      0,
                      22,
                      24 + MediaQuery.paddingOf(context).bottom,
                    ),
                    sliver: SliverToBoxAdapter(
                      child: content
                          .animate(key: ValueKey((_selected, _filter)))
                          .fadeIn(duration: 280.ms, curve: Curves.easeOutCubic)
                          .slideX(
                            begin: _forward ? .04 : -.04,
                            duration: 380.ms,
                            curve: Curves.easeOutCubic,
                          ),
                    ),
                  ),
                ],
              ),
            ),
            ListenableBuilder(
              listenable: _scroll,
              builder:
                  (context, _) => UpcomingHeader(
                    t:
                        _scroll.hasClients
                            ? (_scroll.offset / 24).clamp(0.0, 1.0)
                            : 0,
                    now: now,
                    selected: _selected,
                    first: first,
                    last: last,
                    marks: dayMarks(tasks, now, _filter),
                    filterCount: _filter.count,
                    onFilter: filter,
                    onDay: _select,
                  ),
            ),
          ],
        );
      },
    );
  }
}

/// Shown when the picked day has no tasks (or none match the filter).
class _EmptyCard extends StatelessWidget {
  final DateTime day;
  final DateTime now;
  final bool filtered;
  final VoidCallback onAdd;
  final VoidCallback onClear;

  const _EmptyCard({
    required this.day,
    required this.now,
    required this.filtered,
    required this.onAdd,
    required this.onClear,
  });

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final past = day.isBefore(dateOnly(now));
    return Container(
      margin: const EdgeInsets.only(top: 24),
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        color: c.surface,
        borderRadius: BorderRadius.circular(24),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            filtered ? Icons.filter_alt_off_rounded : Icons.wb_sunny_outlined,
            color: c.today,
            size: 28,
          ),
          const SizedBox(height: 12),
          Text(
            filtered ? 'No tasks match' : dayHeading(day, now),
            style: AppTypography.title(22, c.ink),
          ),
          const SizedBox(height: 4),
          Text(
            filtered
                ? 'Nothing on this day matches your filters.'
                : past
                ? 'Nothing was planned for this day.'
                : 'Nothing planned yet. Enjoy the space or add something.',
            style: TextStyle(fontSize: 15, color: c.muted),
          ),
          if (filtered || !past) ...[
            const SizedBox(height: 16),
            FilledButton(
              onPressed: filtered ? onClear : onAdd,
              style: FilledButton.styleFrom(
                backgroundColor: c.fill,
                foregroundColor: Colors.white,
                shape: const StadiumBorder(),
              ),
              child: Text(filtered ? 'Clear filters' : 'Add a task'),
            ),
          ],
        ],
      ),
    );
  }
}
