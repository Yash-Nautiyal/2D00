import 'package:flutter/material.dart';
import 'package:task_app/core/core.dart';

/// Bottom-sheet date picker: quick picks (tomorrow, weekend, next week) and
/// a month grid that slides between months. Past days can't be picked.
Future<DateTime?> pickDay(
  BuildContext context, {
  required DateTime now,
  String title = 'Pick a date',
  String action = 'Move',
  bool allowPast = false,
}) => showAppSheet<DateTime>(
  context,
  title: title,
  child: _DayPicker(now: now, action: action, allowPast: allowPast),
);

class _DayPicker extends StatefulWidget {
  final DateTime now;
  final String action;
  final bool allowPast;
  const _DayPicker({
    required this.now,
    required this.action,
    required this.allowPast,
  });

  @override
  State<_DayPicker> createState() => _DayPickerState();
}

class _DayPickerState extends State<_DayPicker> {
  late DateTime _month = DateTime(widget.now.year, widget.now.month);
  DateTime? _picked;
  bool _forward = true;

  void _shift(int months) => setState(() {
    _forward = months > 0;
    _month = DateTime(_month.year, _month.month + months);
  });

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final now = widget.now;
    final today = DateTime(now.year, now.month, now.day);
    final atStart =
        !widget.allowPast &&
        _month.year == now.year &&
        _month.month == now.month;
    final quick = [
      ('Tomorrow', today.add(const Duration(days: 1))),
      ('Weekend', nextSaturday(today)),
      ('Next week', nextMonday(today)),
    ];

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final (label, day) in quick)
              ActionChip(
                onPressed: () => Navigator.pop(context, day),
                label: Text(label),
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
        const SizedBox(height: 16),
        Row(
          children: [
            Expanded(
              child: Text(
                monthLabel(_month),
                style: TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.w700,
                  color: c.ink,
                ),
              ),
            ),
            IconButton(
              onPressed: atStart ? null : () => _shift(-1),
              tooltip: 'Previous month',
              icon: const Icon(Icons.chevron_left),
            ),
            IconButton(
              onPressed: () => _shift(1),
              tooltip: 'Next month',
              icon: const Icon(Icons.chevron_right),
            ),
          ],
        ),
        Row(
          children: [
            for (final d in const ['M', 'T', 'W', 'T', 'F', 'S', 'S'])
              Expanded(
                child: Center(
                  child: Text(
                    d,
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: c.muted,
                    ),
                  ),
                ),
              ),
          ],
        ),
        const SizedBox(height: 6),
        AnimatedSwitcher(
          duration: const Duration(milliseconds: 300),
          switchInCurve: Curves.easeOutCubic,
          switchOutCurve: Curves.easeInCubic,
          transitionBuilder:
              (child, a) => FadeTransition(
                opacity: a,
                child: SlideTransition(
                  position: Tween(
                    begin: Offset(_forward ? .15 : -.15, 0),
                    end: Offset.zero,
                  ).animate(a),
                  child: child,
                ),
              ),
          child: GridView.count(
            key: ValueKey(_month),
            crossAxisCount: 7,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            children: [
              for (final day in monthGrid(_month))
                if (day == null)
                  const SizedBox.shrink()
                else
                  _DayCell(
                    day: day,
                    isToday: isSameDay(day, today),
                    isPast: !widget.allowPast && day.isBefore(today),
                    isPicked: _picked != null && isSameDay(day, _picked!),
                    onTap: () => setState(() => _picked = day),
                  ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        SizedBox(
          height: 52,
          child: FilledButton(
            onPressed:
                _picked == null ? null : () => Navigator.pop(context, _picked),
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
            child: Text(
              _picked == null
                  ? 'Choose a day'
                  : '${widget.action} to ${dayName(_picked!, now)} ${shortDate(_picked!)}',
            ),
          ),
        ),
      ],
    );
  }
}

class _DayCell extends StatelessWidget {
  final DateTime day;
  final bool isToday;
  final bool isPast;
  final bool isPicked;
  final VoidCallback onTap;

  const _DayCell({
    required this.day,
    required this.isToday,
    required this.isPast,
    required this.isPicked,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Padding(
      padding: const EdgeInsets.all(3),
      child: InkWell(
        onTap: isPast ? null : onTap,
        customBorder: const CircleBorder(),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 220),
          curve: Curves.easeOutCubic,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: isPicked ? c.fill : Colors.transparent,
            border:
                isToday && !isPicked
                    ? Border.all(color: c.today, width: 1.5)
                    : null,
          ),
          alignment: Alignment.center,
          child: Text(
            '${day.day}',
            style: TextStyle(
              fontSize: 15,
              fontWeight:
                  isToday || isPicked ? FontWeight.w700 : FontWeight.w500,
              color:
                  isPicked
                      ? Colors.white
                      : isPast
                      ? c.muted.withValues(alpha: .45)
                      : isToday
                      ? c.today
                      : c.ink,
            ),
          ),
        ),
      ),
    );
  }
}
