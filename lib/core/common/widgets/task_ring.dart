import 'package:flutter/material.dart';
import 'package:task_app/core/theme/task_colors.dart';

/// Tappable done ring: outlined in [color] when open, filled green with a
/// check when done. Shared by task cards, the detail sheet and subtasks.
class TaskRing extends StatelessWidget {
  final bool done;
  final Color color;
  final double size;
  final VoidCallback onTap;

  const TaskRing({
    super.key,
    required this.done,
    required this.color,
    required this.onTap,
    this.size = 24,
  });

  static const _quick = Duration(milliseconds: 280);

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return IconButton(
      onPressed: onTap,
      tooltip: done ? 'Mark not done' : 'Mark done',
      icon: AnimatedContainer(
        duration: _quick,
        curve: Curves.easeOutCubic,
        width: size,
        height: size,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: done ? c.accent : Colors.transparent,
          border: Border.all(
            width: size > 24 ? 2.5 : 2,
            color: done ? c.accent : color,
          ),
        ),
        child: AnimatedSwitcher(
          duration: _quick,
          transitionBuilder:
              (child, a) => ScaleTransition(scale: a, child: child),
          child:
              done
                  ? Icon(
                    Icons.check,
                    key: const ValueKey(true),
                    size: size * .62,
                    color: Colors.white,
                  )
                  : const SizedBox.shrink(key: ValueKey(false)),
        ),
      ),
    );
  }
}
