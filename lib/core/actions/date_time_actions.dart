import 'package:flutter/material.dart' show TimeOfDay;
import 'package:intl/intl.dart' show DateFormat;

/// Whole calendar days from [a] to [b] (UTC dates, so DST can't skew it).
int daysBetween(DateTime a, DateTime b) =>
    DateTime.utc(
      b.year,
      b.month,
      b.day,
    ).difference(DateTime.utc(a.year, a.month, a.day)).inDays;

/// "3 PM" or "6:30 PM".
String shortTime(DateTime d) =>
    DateFormat(d.minute == 0 ? 'h a' : 'h:mm a').format(d);

/// "Missed" (earlier today), "1 day late", "4 days late".
String lateLabel(DateTime due, DateTime now) {
  final days = daysBetween(due, now);
  if (days <= 0) return 'Missed';
  return days == 1 ? '1 day late' : '$days days late';
}

/// "in 40 min", "in 2 h", "in 1 h 40 min".
String untilLabel(DateTime due, DateTime now) {
  final minutes = due.difference(now).inMinutes;
  if (minutes < 60) return 'in ${minutes < 1 ? 1 : minutes} min';
  final h = minutes ~/ 60, m = minutes % 60;
  return m == 0 ? 'in $h h' : 'in $h h $m min';
}

/// "November 2026".
String monthLabel(DateTime d) => DateFormat('MMMM y').format(d);

/// Six Monday-first weeks for [month]; days outside it are null, so every
/// month takes the same height.
List<DateTime?> monthGrid(DateTime month) {
  final lead = DateTime(month.year, month.month).weekday - 1;
  final days = DateTime(month.year, month.month + 1, 0).day;
  return [
    for (var i = 0; i < 42; i++)
      i < lead || i >= lead + days
          ? null
          : DateTime(month.year, month.month, i - lead + 1),
  ];
}

/// The coming Saturday (today if it is Saturday).
DateTime nextSaturday(DateTime now) => DateTime(
  now.year,
  now.month,
  now.day + (DateTime.saturday - now.weekday) % 7,
);

/// Monday of next week.
DateTime nextMonday(DateTime now) {
  final d = (8 - now.weekday) % 7;
  return DateTime(now.year, now.month, now.day + (d == 0 ? 7 : d));
}

/// "11:27" (the now pill, where AM/PM is obvious).
String clock(DateTime d) => DateFormat('h:mm').format(d);

/// "21 Nov".
String shortDate(DateTime d) => DateFormat('d MMM').format(d);

/// "Monday, 23 November".
String longDate(DateTime d) => DateFormat('EEEE, d MMMM').format(d);

/// "Today", "Tomorrow", "Yesterday", "Wednesday" (this week) or "Sat 21 Nov".
String dayName(DateTime d, DateTime now) {
  final days = daysBetween(now, d);
  if (days == 0) return 'Today';
  if (days == 1) return 'Tomorrow';
  if (days == -1) return 'Yesterday';
  return DateFormat(days > 0 && days < 7 ? 'EEEE' : 'EEE d MMM').format(d);
}

/// "Today, 25 Nov", "Yesterday, 24 Nov", else "Monday, 23 Nov".
String dayHeading(DateTime d, DateTime now) =>
    daysBetween(now, d).abs() <= 1
        ? '${dayName(d, now)}, ${shortDate(d)}'
        : DateFormat('EEEE, d MMM').format(d);

/// "6 PM" today, else "Thu 9 AM".
String dayTime(DateTime d, DateTime now) =>
    isSameDay(d, now)
        ? shortTime(d)
        : '${DateFormat('EEE').format(d)} ${shortTime(d)}';

bool isSameDay(DateTime a, DateTime b) {
  return a.year == b.year && a.month == b.month && a.day == b.day;
}

bool isSameMinute(DateTime a, DateTime b) {
  return a.year == b.year &&
      a.month == b.month &&
      a.day == b.day &&
      a.hour == b.hour &&
      a.minute == b.minute;
}

String formatDate(DateTime date) {
  final now = DateTime.now();
  if (date.year == now.year && date.month == now.month && date.day == now.day) {
    return 'Today';
  } else if (date.year == now.year &&
      date.month == now.month &&
      date.day == now.day - 1) {
    return 'Yesterday';
  } else {
    return '${date.day}/${date.month}/${date.year}';
  }
}

String formatRelativeTime(DateTime time) {
  final diff = DateTime.now().difference(time);
  if (diff.inSeconds < 60) return 'a few seconds ago';
  if (diff.inMinutes < 60) return '${diff.inMinutes} min';
  if (diff.inHours < 24) return '${diff.inHours} hr';
  return '${diff.inDays} days';
}

String formatDateTime(DateTime dateTime) {
  final hour = dateTime.hour.toString().padLeft(2, '0');
  final minute = dateTime.minute.toString().padLeft(2, '0');
  return '${dateTime.day}-${dateTime.month}-${dateTime.year} $hour:$minute';
}

String formatTime(TimeOfDay timeOfDay) {
  final hour = timeOfDay.hour.toString().padLeft(2, '0');
  final minute = timeOfDay.minute.toString().padLeft(2, '0');
  return '$hour:$minute';
}
