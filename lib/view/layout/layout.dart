// Layout section: one import for the app shell.
export 'dart:async';
export 'dart:ui' show ImageFilter;

export 'package:flutter/services.dart'
    show HapticFeedback, SystemUiOverlayStyle;
export 'package:task_app/core/common/dialog/snackbar_dialog.dart';
export 'package:task_app/core/data/models/task_filter.dart';
export 'package:task_app/core/data/repositories/sync_task_repository.dart';
export 'package:task_app/view/auth/presentation/bloc/auth_bloc.dart'
    show AuthBloc, Authenticated;
export 'package:task_app/view/browse/browse.dart' show BrowseView;
export 'package:task_app/view/today/presentation/pages/today_view.dart';
export 'package:task_app/view/today/today.dart';
export 'package:task_app/view/task_detail/task_detail.dart' show showTaskDetail;
export 'package:task_app/view/task_editor/task_editor.dart'
    show allTags, openTaskEditor;
export 'package:task_app/view/upcoming/upcoming.dart' show UpcomingView;

export 'presentation/widgets/app_nav_bar.dart';
export 'package:task_app/view/settings/settings_section.dart' show openSettings;
