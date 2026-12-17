// Upcoming section: one import for its page and widgets.
export 'package:flutter/cupertino.dart' show CupertinoSliverRefreshControl;
export 'package:flutter/material.dart';
export 'package:flutter_animate/flutter_animate.dart';
export 'package:flutter_bloc/flutter_bloc.dart';
export 'package:intl/intl.dart' show DateFormat;
export 'package:task_app/core/actions/date_time_actions.dart';
export 'package:task_app/core/actions/task_actions.dart' show getPriorityText;
export 'package:task_app/core/actions/task_editor_actions.dart' show allTags;
export 'package:task_app/core/actions/today_actions.dart';
export 'package:task_app/core/actions/upcoming_actions.dart';
export 'package:task_app/core/common/widgets/edge_fade.dart';
export 'package:task_app/core/common/widgets/frosted_bar.dart';
export 'package:task_app/core/common/widgets/rail_row.dart';
export 'package:task_app/core/common/sheets/sheets.dart';
export 'package:task_app/core/common/widgets/task_tile.dart';
export 'package:task_app/core/common/widgets/visible_bloc_builder.dart';
export 'package:task_app/core/data/models/task_model.dart';
export 'package:task_app/core/data/models/upcoming_plan.dart';
export 'package:task_app/core/theme/app_typography.dart';
export 'package:task_app/core/theme/task_colors.dart';
export 'package:task_app/view/dashboard/presentation/bloc/dashboard_bloc.dart';

export 'presentation/pages/upcoming_view.dart';
export 'presentation/widgets/day_section.dart';
export 'presentation/widgets/upcoming_filter_sheet.dart';
export 'presentation/widgets/upcoming_header.dart';
