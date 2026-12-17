import 'package:task_app/view/today/today.dart';

/// Shared shell for the Today state cards.
class _StateCard extends StatelessWidget {
  final Color color;
  final List<Widget> children;
  const _StateCard({required this.color, required this.children});

  @override
  Widget build(BuildContext context) => Container(
        width: double.infinity,
        margin: const EdgeInsets.only(top: 18),
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
          color: color,
          borderRadius: BorderRadius.circular(20),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: children,
        ),
      )
      .animate()
      .fadeIn(duration: 450.ms, curve: Curves.easeOutCubic)
      .scaleXY(begin: .98, duration: 550.ms, curve: Curves.easeOutCubic);
}

/// Brand-new account: sample tasks to add with one tap.
class FirstTimeCard extends StatelessWidget {
  final DateTime now;
  final void Function(String title, DateTime due) onAdd;
  const FirstTimeCard({super.key, required this.now, required this.onAdd});

  static const _samples = [('Pay a bill', 18), ('Gym', 19), ('Read', 21)];

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return _StateCard(
      color: c.todayBg,
      children: [
        Text('Plan your day', style: AppTypography.title(23, c.ink)),
        const SizedBox(height: 4),
        Text(
          'Tasks line up here by time. Tap one to try it, or use +.',
          style: TextStyle(fontSize: 14, color: c.muted),
        ),
        const SizedBox(height: 14),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final (title, hour) in _samples)
              ActionChip(
                onPressed: () => onAdd(title, nextAt(hour, now)),
                avatar: Icon(Icons.add, size: 16, color: c.today),
                label: Text('$title · ${shortTime(nextAt(hour, now))}'),
                labelStyle: TextStyle(
                  color: c.today,
                  fontWeight: FontWeight.w600,
                ),
                backgroundColor: Theme.of(context).scaffoldBackgroundColor,
                side: BorderSide(color: c.today.withValues(alpha: .5)),
                shape: const StadiumBorder(),
              ),
          ],
        ),
      ],
    );
  }
}

/// Nothing left today, at least one task done.
class AllDoneCard extends StatelessWidget {
  final List<Task> nextUp;
  final DateTime now;
  const AllDoneCard({super.key, required this.nextUp, required this.now});

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final next = nextUp.isEmpty ? null : nextUp.first;
    return _StateCard(
      color: c.todayBg,
      children: [
        CircleAvatar(
          radius: 20,
          backgroundColor: c.accent,
          child: const Icon(Icons.check, color: Colors.white, weight: 700),
        ),
        const SizedBox(height: 10),
        Text('All done for today', style: AppTypography.title(23, c.ink)),
        const SizedBox(height: 4),
        Text(
          next == null
              ? 'Nothing planned after today.'
              : '${dayName(next.dueDate, now)}: ${nextUp.length} '
                  '${nextUp.length == 1 ? 'task' : 'tasks'}, first at ${shortTime(next.dueDate)}',
          style: TextStyle(fontSize: 14, color: c.muted),
        ),
      ],
    );
  }
}
