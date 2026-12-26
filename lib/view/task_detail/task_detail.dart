// Task detail section: one import for its sheet and widgets.
export 'package:flutter/material.dart';
export 'package:flutter_bloc/flutter_bloc.dart';
export 'package:task_app/core/actions/date_time_actions.dart';
export 'package:task_app/core/actions/task_actions.dart' show getPriorityText;
export 'package:task_app/core/actions/task_detail_actions.dart';
export 'package:task_app/core/actions/today_actions.dart';
export 'package:task_app/core/common/widgets/edge_fade.dart';
export 'package:task_app/core/common/sheets/sheets.dart';
export 'package:task_app/core/common/widgets/task_ring.dart';
export 'package:task_app/core/data/models/task_model.dart';
export 'package:task_app/core/theme/app_pallete.dart';
export 'package:task_app/core/theme/app_typography.dart';
export 'package:task_app/core/theme/task_colors.dart';
export 'package:task_app/view/dashboard/presentation/bloc/dashboard_bloc.dart';

export 'presentation/pages/task_detail_sheet.dart';
export 'presentation/widgets/detail_cards.dart';
export 'presentation/widgets/snooze_sheet.dart';
