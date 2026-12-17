/// How long before a task's due time to remind.
const reminderOptions = ['None', 'At due', '15 min', '1 hour', '1 day'];

/// The user's app preferences (kept on this device for now).
class AppSettings {
  final String reminder; // one of [reminderOptions]
  final bool notifications;
  final bool dailySummary;

  const AppSettings({
    this.reminder = 'At due',
    this.notifications = true,
    this.dailySummary = false,
  });

  AppSettings copyWith({
    String? reminder,
    bool? notifications,
    bool? dailySummary,
  }) => AppSettings(
    reminder: reminder ?? this.reminder,
    notifications: notifications ?? this.notifications,
    dailySummary: dailySummary ?? this.dailySummary,
  );
}
