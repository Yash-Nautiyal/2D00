import 'package:task_app/view/task_detail/task_detail.dart';

/// Opens the task detail sheet over the current screen. It reads the task
/// live from [bloc], so ticks and edits show at once, and closes itself if
/// the task is deleted elsewhere.
Future<void> showTaskDetail(
  BuildContext context, {
  required DashboardBloc bloc,
  required Task task,
  required String userId,
  required ValueChanged<Task> onEdit,
}) => showAppSheet<void>(
  context,
  child: BlocProvider.value(
    value: bloc,
    child: TaskDetailSheet(initial: task, userId: userId, onEdit: onEdit),
  ),
);

class TaskDetailSheet extends StatelessWidget {
  final Task initial;
  final String userId;
  final ValueChanged<Task> onEdit;

  const TaskDetailSheet({
    super.key,
    required this.initial,
    required this.userId,
    required this.onEdit,
  });

  @override
  Widget build(BuildContext context) {
    final bloc = context.read<DashboardBloc>();

    return BlocConsumer<DashboardBloc, DashboardState>(
      // Close once, when the task first goes missing (the bloc emits the
      // list without it twice: before and after the server call).
      listenWhen: (before, s) {
        bool has(DashboardState x) =>
            x is DashboardDataLoadedState &&
            x.alltasks.any((t) => t.id == initial.id);
        return has(before) && s is DashboardDataLoadedState && !has(s);
      },
      listener: (context, _) => Navigator.pop(context),
      buildWhen: (_, s) => s is DashboardDataLoadedState,
      builder: (context, s) {
        final c = context.colors;
        final now = DateTime.now();
        final task =
            s is DashboardDataLoadedState
                ? s.alltasks.firstWhere(
                  (t) => t.id == initial.id,
                  orElse: () => initial,
                )
                : initial;
        final done = isDone(task);
        final note = task.description.trim();

        void update(Task t) =>
            bloc.add(DashboardUpdateTaskEvent(userId: userId, task: t));
        void toggle() => bloc.add(
          DashboardUpdateTaskStatusEvent(
            userId: userId,
            taskId: task.id,
            isCompleted: !done,
          ),
        );

        Future<void> changeDay() async {
          final day = await pickDay(context, now: now, title: 'Move task');
          if (day != null) {
            update(moveTask(task, moveToDay(task.dueDate, day, now), now));
          }
        }

        Future<void> snooze() async {
          final at = await pickSnooze(context, task: task, now: now);
          if (at != null && context.mounted) {
            update(moveTask(task, at, now));
            Navigator.pop(context);
          }
        }

        Future<void> delete() async {
          final yes = await confirmSheet(
            context,
            title: 'Delete task?',
            message: '“${task.title}” will be removed. This can’t be undone.',
            action: 'Delete',
          );
          // The listener above closes the sheet once the task is gone.
          if (yes) {
            bloc.add(DashboardDeleteTaskEvent(userId: userId, taskId: task.id));
          }
        }

        final buttonShape = RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
        );
        const buttonText = TextStyle(fontSize: 16, fontWeight: FontWeight.w700);

        return Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Transform.translate(
                  offset: const Offset(-10, -6),
                  child: TaskRing(
                    done: done,
                    color: priorityColor(task.priority, c),
                    size: 28,
                    onTap: toggle,
                  ),
                ),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      AnimatedDefaultTextStyle(
                        duration: const Duration(milliseconds: 280),
                        style: AppTypography.title(
                          24,
                          done ? c.muted : c.ink,
                        ).copyWith(
                          decoration:
                              done
                                  ? TextDecoration.lineThrough
                                  : TextDecoration.none,
                          decorationColor: c.muted,
                        ),
                        child: Text(task.title),
                      ),
                      const SizedBox(height: 10),
                      Align(
                        alignment: Alignment.centerLeft,
                        child: PriorityPill(
                          priority: task.priority,
                          onPick:
                              (p) =>
                                  p == task.priority
                                      ? null
                                      : update(task.copyWith(priority: p)),
                        ),
                      ),
                    ],
                  ),
                ),
                PopupMenuButton<VoidCallback>(
                  onSelected: (action) => action(),
                  tooltip: 'More',
                  color: c.surface,
                  elevation: 8,
                  position: PopupMenuPosition.under,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(18),
                  ),
                  icon: Icon(Icons.more_horiz_rounded, color: c.muted),
                  itemBuilder:
                      (_) => [
                        PopupMenuItem(
                          value: () {
                            Navigator.pop(context);
                            onEdit(task);
                          },
                          child: Row(
                            children: [
                              Icon(Icons.edit_outlined, size: 20, color: c.ink),
                              const SizedBox(width: 12),
                              Text('Edit', style: TextStyle(color: c.ink)),
                            ],
                          ),
                        ),
                        PopupMenuItem(
                          value: delete,
                          child: Row(
                            children: [
                              const Icon(
                                Icons.delete_outline_rounded,
                                size: 20,
                                color: AppPallete.errorMain,
                              ),
                              const SizedBox(width: 12),
                              const Text(
                                'Delete',
                                style: TextStyle(color: AppPallete.errorMain),
                              ),
                            ],
                          ),
                        ),
                      ],
                ),
              ],
            ),
            const SizedBox(height: 18),
            Flexible(
              child: EdgeFade(
                child: SingleChildScrollView(
                  physics: const BouncingScrollPhysics(),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      TimeCard(task: task, now: now, onChange: changeDay),
                      if (task.subtasks.isNotEmpty) ...[
                        const SizedBox(height: 10),
                        SubtaskCard(
                          task: task,
                          onToggle:
                              (sub, value) => bloc.add(
                                DashboardUpdateSubTaskStatusEvent(
                                  userId: userId,
                                  taskId: task.id,
                                  subtaskId: sub.id,
                                  isCompleted: value,
                                ),
                              ),
                        ),
                      ],
                      if (note.isNotEmpty) ...[
                        const SizedBox(height: 10),
                        NoteCard(note: note),
                      ],
                      if (task.tags.isNotEmpty) ...[
                        const SizedBox(height: 14),
                        TagRow(tags: task.tags),
                      ],
                    ],
                  ),
                ),
              ),
            ),
            const SizedBox(height: 18),
            Row(
              children: [
                Expanded(
                  child: FilledButton.icon(
                    onPressed: () {
                      toggle();
                      if (!done) Navigator.pop(context);
                    },
                    icon: Icon(done ? Icons.undo_rounded : Icons.check_rounded),
                    label: Text(done ? 'Mark not done' : 'Mark done'),
                    style: FilledButton.styleFrom(
                      backgroundColor: done ? c.surface : c.fill,
                      foregroundColor: done ? c.ink : Colors.white,
                      minimumSize: const Size(0, 52),
                      shape: buttonShape,
                      textStyle: buttonText,
                    ),
                  ),
                ),
                if (!done) ...[
                  const SizedBox(width: 10),
                  FilledButton.icon(
                    onPressed: snooze,
                    icon: const Icon(Icons.snooze_rounded),
                    label: const Text('Snooze'),
                    style: FilledButton.styleFrom(
                      backgroundColor: c.surface,
                      foregroundColor: c.ink,
                      minimumSize: const Size(0, 52),
                      shape: buttonShape,
                      textStyle: buttonText,
                    ),
                  ),
                ],
              ],
            ),
          ],
        );
      },
    );
  }
}
