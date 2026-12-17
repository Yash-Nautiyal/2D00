import 'package:confetti/confetti.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:task_app/core/core.dart';

/// A playable "Today" list so visitors feel the app before signing up.
class TryItCard extends StatefulWidget {
  const TryItCard({super.key});

  @override
  State<TryItCard> createState() => _TryItCardState();
}

class _TryItCardState extends State<TryItCard> {
  static const _tasks = [
    ('Reply to Maya\'s email', TaskPriority.high, '9:30 AM'),
    ('Plan tomorrow in 2DOO', TaskPriority.medium, '1:00 PM'),
    ('30-minute walk', TaskPriority.low, '6:00 PM'),
  ];

  final _done = List<bool>.filled(_tasks.length, false);
  final _confetti = ConfettiController(
    duration: const Duration(milliseconds: 600),
  );

  int get _doneCount => _done.where((d) => d).length;
  bool get _allDone => _doneCount == _tasks.length;

  void _toggle(int i) {
    setState(() => _done[i] = !_done[i]);
    if (_allDone) {
      HapticFeedback.mediumImpact();
      _confetti.play();
    } else {
      HapticFeedback.selectionClick();
    }
  }

  void _reset() => setState(() => _done.fillRange(0, _done.length, false));

  @override
  void dispose() {
    _confetti.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final primary = theme.colorScheme.primary;
    final left = _tasks.length - _doneCount;

    return Stack(
      clipBehavior: Clip.none,
      alignment: Alignment.topCenter,
      children: [
        Container(
          padding: const EdgeInsets.fromLTRB(20, 20, 20, 12),
          decoration: BoxDecoration(
            color: theme.cardColor,
            borderRadius: BorderRadius.circular(24),
            border: Border.all(color: theme.hoverColor),
            boxShadow: [
              BoxShadow(
                color: primary.withValues(alpha: .12),
                blurRadius: 40,
                offset: const Offset(0, 16),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Today',
                          style: theme.textTheme.titleLarge?.copyWith(
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        Text(
                          left == 0 ? 'Nothing left. Nice.' : '$left left',
                          style: theme.textTheme.bodySmall,
                        ),
                      ],
                    ),
                  ),
                  _ProgressRing(
                    value: _doneCount / _tasks.length,
                    theme: theme,
                  ),
                ],
              ),
              const SizedBox(height: 12),
              for (var i = 0; i < _tasks.length; i++)
                _DemoTaskRow(
                  title: _tasks[i].$1,
                  priority: _tasks[i].$2,
                  time: _tasks[i].$3,
                  done: _done[i],
                  theme: theme,
                  onTap: () => _toggle(i),
                ),
              const SizedBox(height: 4),
              AnimatedSwitcher(
                duration: const Duration(milliseconds: 300),
                child:
                    _allDone
                        ? Row(
                          key: const ValueKey('done'),
                          children: [
                            Icon(Icons.celebration_rounded, color: primary),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                'All clear. That\'s the 2DOO feeling.',
                                style: theme.textTheme.bodyMedium?.copyWith(
                                  color: primary,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                            TextButton(
                              onPressed: _reset,
                              child: const Text('Again'),
                            ),
                          ],
                        )
                        : Padding(
                          key: const ValueKey('hint'),
                          padding: const EdgeInsets.symmetric(vertical: 12),
                          child: Row(
                            children: [
                              Icon(
                                Icons.touch_app_rounded,
                                size: 18,
                                color: theme.dividerColor,
                              ),
                              const SizedBox(width: 6),
                              Text(
                                'Go on, tap a task to tick it off',
                                style: theme.textTheme.bodySmall,
                              ),
                            ],
                          ),
                        ),
              ),
            ],
          ),
        ),
        ConfettiWidget(
          confettiController: _confetti,
          blastDirectionality: BlastDirectionality.explosive,
          emissionFrequency: 0.05,
          numberOfParticles: 30,
          gravity: 0.3,
        ),
      ],
    );
  }
}

class _ProgressRing extends StatelessWidget {
  final double value;
  final ThemeData theme;
  const _ProgressRing({required this.value, required this.theme});

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<double>(
      tween: Tween(end: value),
      duration: const Duration(milliseconds: 500),
      curve: Curves.easeOutCubic,
      builder:
          (context, v, _) => SizedBox.square(
            dimension: 52,
            child: Stack(
              fit: StackFit.expand,
              children: [
                CircularProgressIndicator(
                  value: v,
                  strokeWidth: 5,
                  strokeCap: StrokeCap.round,
                  backgroundColor: theme.hoverColor,
                  color: theme.colorScheme.primary,
                ),
                Center(
                  child: Text(
                    '${(v * 100).round()}%',
                    style: theme.textTheme.bodySmall?.copyWith(
                      fontWeight: FontWeight.w800,
                      color: theme.textTheme.bodyLarge?.color,
                    ),
                  ),
                ),
              ],
            ),
          ),
    );
  }
}

class _DemoTaskRow extends StatelessWidget {
  final String title;
  final TaskPriority priority;
  final String time;
  final bool done;
  final ThemeData theme;
  final VoidCallback onTap;

  const _DemoTaskRow({
    required this.title,
    required this.priority,
    required this.time,
    required this.done,
    required this.theme,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final primary = theme.colorScheme.primary;
    final priorityColor = getPriorityColor(priority);
    const duration = Duration(milliseconds: 250);

    return Semantics(
      checked: done,
      label: title,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 4),
          child: Row(
            children: [
              AnimatedContainer(
                duration: duration,
                width: 26,
                height: 26,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: done ? primary : Colors.transparent,
                  border: Border.all(
                    color: done ? primary : theme.dividerColor,
                    width: 2,
                  ),
                ),
                child: AnimatedScale(
                  scale: done ? 1 : 0,
                  duration: duration,
                  curve: Curves.easeOutBack,
                  child: const Icon(
                    Icons.check_rounded,
                    size: 16,
                    color: Colors.white,
                  ),
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    AnimatedDefaultTextStyle(
                      duration: duration,
                      style: theme.textTheme.bodyLarge!.copyWith(
                        fontWeight: FontWeight.w600,
                        color:
                            done
                                ? theme.dividerColor
                                : theme.textTheme.bodyLarge?.color,
                        decoration: done ? TextDecoration.lineThrough : null,
                        decorationColor: theme.dividerColor,
                      ),
                      child: Text(title),
                    ),
                    Text(time, style: theme.textTheme.bodySmall),
                  ],
                ),
              ),
              AnimatedOpacity(
                duration: duration,
                opacity: done ? .35 : 1,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 3,
                  ),
                  decoration: BoxDecoration(
                    color: priorityColor.withValues(alpha: .15),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    getPriorityText(priority),
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: priorityColor,
                      fontWeight: FontWeight.w800,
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
