import 'package:flutter/cupertino.dart'
    show CupertinoDatePicker, CupertinoDatePickerMode;
import 'package:flutter/material.dart';
import 'package:task_app/core/core.dart';

/// Bottom-sheet time picker: quick times plus an iOS wheel. Returns [initial]
/// with the chosen time, or null if dismissed.
Future<DateTime?> pickTime(BuildContext context, {required DateTime initial}) {
  var picked = initial;
  return showAppSheet<DateTime>(
    context,
    title: 'Pick a time',
    child: Builder(
      builder: (context) {
        final c = context.colors;
        DateTime at(int hour) =>
            DateTime(initial.year, initial.month, initial.day, hour);
        return Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final h in const [9, 12, 18, 21])
                  ActionChip(
                    onPressed: () => Navigator.pop(context, at(h)),
                    label: Text(shortTime(at(h))),
                    labelStyle: TextStyle(
                      color: c.ink,
                      fontWeight: FontWeight.w600,
                    ),
                    backgroundColor: c.surface,
                    side: BorderSide.none,
                    shape: const StadiumBorder(),
                  ),
              ],
            ),
            SizedBox(
              height: 180,
              child: CupertinoDatePicker(
                mode: CupertinoDatePickerMode.time,
                initialDateTime: initial,
                onDateTimeChanged: (d) => picked = d,
              ),
            ),
            const SizedBox(height: 8),
            SizedBox(
              height: 52,
              child: FilledButton(
                onPressed: () => Navigator.pop(context, picked),
                style: FilledButton.styleFrom(
                  backgroundColor: c.fill,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                  textStyle: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                child: const Text('Done'),
              ),
            ),
          ],
        );
      },
    ),
  );
}
