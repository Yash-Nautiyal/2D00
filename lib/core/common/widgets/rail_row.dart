import 'package:flutter/material.dart';
import 'package:task_app/core/theme/task_colors.dart';

/// Time column + task card, the same rail as Today.
class RailRow extends StatelessWidget {
  final String label;
  final Color labelColor;
  final Widget child;

  const RailRow({
    super.key,
    required this.label,
    required this.labelColor,
    required this.child,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: 58,
          child: Padding(
            padding: const EdgeInsets.only(top: 22),
            // One line always: long times ("10:45 PM") shrink a little.
            child: FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerRight,
              child: AnimatedDefaultTextStyle(
                duration: const Duration(milliseconds: 280),
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: labelColor,
                ),
                child: Text(label, maxLines: 1),
              ),
            ),
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Container(
            padding: const EdgeInsets.fromLTRB(12, 0, 0, 10),
            decoration: BoxDecoration(
              border: Border(
                left: BorderSide(color: context.colors.line, width: 2),
              ),
            ),
            child: child,
          ),
        ),
      ],
    );
  }
}

/// Section title with a count on the right.
class SectionTitle extends StatelessWidget {
  final String title;
  final String count;
  final Color color;

  const SectionTitle({
    super.key,
    required this.title,
    required this.count,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 24, bottom: 10),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.baseline,
        textBaseline: TextBaseline.alphabetic,
        children: [
          Expanded(
            child: Text(
              title,
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w800,
                color: color,
              ),
            ),
          ),
          Text(
            count,
            style: TextStyle(fontSize: 14, color: context.colors.muted),
          ),
        ],
      ),
    );
  }
}
