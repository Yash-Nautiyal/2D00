import 'package:flutter/material.dart';
import 'package:task_app/core/core.dart';

/// Floating rounded sheet with a grab handle and an optional title. Slides up
/// with an ease-out curve and can be dragged down to dismiss. Tall content
/// scrolls inside it. Replaces the stock Material dialogs.
Future<T?> showAppSheet<T>(
  BuildContext context, {
  String? title,
  required Widget child,
}) => showModalBottomSheet<T>(
  context: context,
  isScrollControlled: true,
  useSafeArea: true,
  backgroundColor: Colors.transparent,
  barrierColor: Colors.black.withValues(alpha: .35),
  sheetAnimationStyle: const AnimationStyle(
    duration: Duration(milliseconds: 420),
    reverseDuration: Duration(milliseconds: 260),
    curve: Curves.easeOutCubic,
  ),
  builder: (context) {
    final c = context.colors;
    // Flush with the bottom edge; the home-indicator space is padding inside.
    return Container(
      padding: EdgeInsets.fromLTRB(
        20,
        10,
        20,
        20 + MediaQuery.viewPaddingOf(context).bottom,
      ),
      decoration: BoxDecoration(
        color: Theme.of(context).scaffoldBackgroundColor,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Center(
            child: Container(
              width: 36,
              height: 5,
              decoration: BoxDecoration(
                color: c.line,
                borderRadius: BorderRadius.circular(3),
              ),
            ),
          ),
          const SizedBox(height: 14),
          if (title != null) ...[
            Text(title, style: AppTypography.title(22, c.ink)),
            const SizedBox(height: 14),
          ],
          Flexible(child: child),
        ],
      ),
    );
  },
);
