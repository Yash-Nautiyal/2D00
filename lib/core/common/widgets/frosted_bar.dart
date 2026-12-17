import 'dart:ui' show ImageFilter;

import 'package:flutter/material.dart';
import 'package:task_app/core/theme/task_colors.dart';

/// Background for pinned bars: solid at rest, frosted glass once content
/// scrolls underneath ([t] goes 0 → 1 as the bar collapses).
class FrostedBar extends StatelessWidget {
  final double t;
  final bool divider;
  final EdgeInsets padding;
  final Widget child;

  const FrostedBar({
    super.key,
    required this.t,
    required this.child,
    this.divider = true,
    this.padding = EdgeInsets.zero,
  });

  @override
  Widget build(BuildContext context) {
    final bg = Theme.of(context).scaffoldBackgroundColor;
    return ClipRect(
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 24 * t, sigmaY: 24 * t),
        child: Container(
          padding: padding,
          decoration: BoxDecoration(
            color: bg.withValues(alpha: 1 - .28 * t),
            border:
                divider
                    ? Border(
                      bottom: BorderSide(
                        color: context.colors.line.withValues(alpha: t),
                      ),
                    )
                    : null,
          ),
          child: child,
        ),
      ),
    );
  }
}
