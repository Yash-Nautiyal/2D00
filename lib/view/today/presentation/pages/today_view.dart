import 'package:task_app/view/today/today.dart';

/// Today tab: frosted pinned header, a pinned overdue card when everything is
/// late, the state cards and the hour rail. Scrolls with iOS bounce and
/// pull-to-refresh, fades out at the bottom edge, and redraws every minute so
/// the now line and lateness stay current.
class TodayView extends StatefulWidget {
  final String userId;
  final User? user;
  final VoidCallback onAvatar;
  final ValueChanged<Task> onOpenTask;
  final Future<void> Function() onRefresh;

  const TodayView({
    super.key,
    required this.userId,
    required this.user,
    required this.onAvatar,
    required this.onOpenTask,
    required this.onRefresh,
  });

  @override
  State<TodayView> createState() => _TodayViewState();
}

class _TodayViewState extends State<TodayView> {
  late final Timer _tick;

  @override
  void initState() {
    super.initState();
    _tick = Timer.periodic(const Duration(minutes: 1), (_) => setState(() {}));
  }

  @override
  void dispose() {
    _tick.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final TodayView(:userId, :user, :onAvatar, :onOpenTask, :onRefresh) =
        widget;
    return VisibleBlocBuilder<DashboardBloc, DashboardState>(
      buildWhen: (_, s) => s is! DashboardListenState,
      builder: (context, state) {
        if (state is! DashboardDataLoadedState) {
          return const Center(child: CircularProgressIndicator());
        }
        final bloc = context.read<DashboardBloc>();
        final c = context.colors;
        final now = DateTime.now();
        final plan = planToday(state.alltasks, now);
        final allLate = plan.late.isNotEmpty && plan.ahead.isEmpty;

        void toggle(Task t) => bloc.add(
          DashboardUpdateTaskStatusEvent(
            taskId: t.id,
            isCompleted: !isDone(t),
            userId: userId,
          ),
        );
        void moveLateTo(DateTime day) => bloc.add(
          DashboardRescheduleTasksEvent(
            userId: userId,
            taskIds: [for (final t in plan.late) t.id],
            day: day,
          ),
        );
        Future<void> pickDate() async {
          final day = await pickDay(
            context,
            now: now,
            title: 'Move overdue tasks',
          );
          if (day != null) moveLateTo(day);
        }

        return EdgeFade(
          start: false,
          child: CustomScrollView(
            physics: const BouncingScrollPhysics(
              parent: AlwaysScrollableScrollPhysics(),
            ),
            slivers: [
              SliverPersistentHeader(
                pinned: true,
                delegate: TodayHeader(
                  topInset: MediaQuery.paddingOf(context).top,
                  divider: !allLate,
                  now: now,
                  done: plan.done.length,
                  total: plan.total,
                  initials: userInitials(user),
                  onAvatar: onAvatar,
                ),
              ),
              if (allLate)
                SliverPersistentHeader(
                  pinned: true,
                  delegate: OverdueHeader(
                    late: plan.late,
                    now: now,
                    onMoveAll: () => moveLateTo(now),
                    onPickDate: pickDate,
                  ),
                ),
              CupertinoSliverRefreshControl(onRefresh: onRefresh),
              SliverPadding(
                // Clears the floating dock (it is part of the bottom padding).
                padding: EdgeInsets.fromLTRB(
                  22,
                  0,
                  22,
                  24 + MediaQuery.paddingOf(context).bottom,
                ),
                sliver: SliverMainAxisGroup(
                  slivers: [
                    SliverList.list(
                      children: [
                        if (!plan.hasAnyTask)
                          FirstTimeCard(
                            now: now,
                            onAdd:
                                (title, due) => bloc.add(
                                  DashboardAddTaskEvent(
                                    userId: userId,
                                    task: newTask(title, due),
                                  ),
                                ),
                          )
                        else if (plan.total > 0 &&
                            plan.late.isEmpty &&
                            plan.ahead.isEmpty)
                          AllDoneCard(nextUp: plan.nextUp, now: now),
                      ],
                    ),
                    TodayTimeline(
                      entries: buildTimeline(plan, now),
                      now: now,
                      onOpen: onOpenTask,
                      onToggle: toggle,
                    ),
                    SliverList.list(
                      children: [
                        if (plan.total == 0 && plan.nextUp.isNotEmpty) ...[
                          Padding(
                            padding: const EdgeInsets.only(top: 18, bottom: 8),
                            child: Text(
                              'Next up · ${dayName(plan.nextUp.first.dueDate, now)}',
                              style: TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.w600,
                                color: c.muted,
                              ),
                            ),
                          ),
                          for (final (i, t) in plan.nextUp.indexed)
                            Padding(
                                  padding: const EdgeInsets.only(bottom: 10),
                                  child: TaskTile(
                                    task: t,
                                    now: now,
                                    onTap: () => onOpenTask(t),
                                    onToggle: () => toggle(t),
                                  ),
                                )
                                .animate(key: ValueKey(t.id))
                                .fadeIn(
                                  duration: 500.ms,
                                  delay: (60 * (i < 6 ? i : 6)).ms,
                                  curve: Curves.easeOutCubic,
                                )
                                .slideY(
                                  begin: .06,
                                  duration: 600.ms,
                                  curve: Curves.easeOutQuart,
                                ),
                        ],
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}
