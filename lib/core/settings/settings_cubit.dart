import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:task_app/core/data/models/app_settings.dart';
import 'package:task_app/core/notification/fcm_service.dart';
import 'package:task_app/core/notification/reminders.dart';

/// Reads and saves [AppSettings] on the device.
// shortcut: device-only; move to the user's profile row when the DB work starts.
class SettingsCubit extends Cubit<AppSettings> {
  final SharedPreferences _prefs;

  SettingsCubit._(this._prefs, super.initial);

  static Future<SettingsCubit> create() async {
    final p = await SharedPreferences.getInstance();
    final saved = p.getString('default_reminder');
    return SettingsCubit._(
      p,
      AppSettings(
        reminder:
            reminderOptions.contains(saved)
                ? saved!
                : const AppSettings().reminder,
        notifications: p.getBool('notifications') ?? true,
        dailySummary: p.getBool('daily_summary') ?? false,
      ),
    );
  }

  void setReminder(String value) {
    _prefs.setString('default_reminder', value);
    emit(state.copyWith(reminder: value));
  }

  void setNotifications(bool value) {
    _prefs.setBool('notifications', value).then((_) {
      Reminders.instance.refresh();
      FCMService.instance.syncTokenWithSupabase();
    });
    emit(state.copyWith(notifications: value));
  }

  void setDailySummary(bool value) {
    _prefs
        .setBool('daily_summary', value)
        .then((_) => FCMService.instance.syncTokenWithSupabase());
    emit(state.copyWith(dailySummary: value));
  }
}
