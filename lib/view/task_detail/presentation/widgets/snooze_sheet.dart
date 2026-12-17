import 'package:task_app/view/task_detail/task_detail.dart';

/// "Snooze until" sheet: quick times plus "Pick a date" (keeps the task's
/// time of day). Returns the new due time, or null if dismissed.
Future<DateTime?> pickSnooze(
  BuildContext context, {
  required Task task,
  required DateTime now,
}) => showAppSheet<DateTime>(
  context,
  title: 'Snooze until',
  child: Builder(
    builder: (context) {
      final c = context.colors;
      Widget row(String label, Widget trailing, VoidCallback onTap) => InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 14),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  label,
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                    color: c.ink,
                  ),
                ),
              ),
              trailing,
            ],
          ),
        ),
      );

      return Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (final (label, at) in snoozeOptions(now))
            row(
              label,
              Text(
                dayTime(at, now),
                style: TextStyle(fontSize: 15, color: c.muted),
              ),
              () => Navigator.pop(context, at),
            ),
          row(
            'Pick a date',
            Icon(Icons.chevron_right_rounded, color: c.muted),
            () async {
              final day = await pickDay(
                context,
                now: now,
                title: 'Snooze until',
              );
              if (day != null && context.mounted) {
                Navigator.pop(context, moveToDay(task.dueDate, day, now));
              }
            },
          ),
        ],
      );
    },
  ),
);
