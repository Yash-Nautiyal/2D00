// Settings section: one import for its page and widgets.
export 'package:flutter/material.dart';
export 'package:flutter_animate/flutter_animate.dart';
export 'package:flutter_bloc/flutter_bloc.dart';
export 'package:google_fonts/google_fonts.dart' show GoogleFonts;
export 'package:supabase_flutter/supabase_flutter.dart' show User;
export 'package:task_app/core/actions/user_actions.dart';
export 'package:task_app/core/common/sheets/sheets.dart';
export 'package:task_app/core/common/widgets/edge_fade.dart';
export 'package:task_app/core/data/models/app_settings.dart';
export 'package:task_app/core/navigation/navigation_service.dart';
export 'package:task_app/core/settings/settings_cubit.dart';
export 'package:task_app/core/theme/app_pallete.dart';
export 'package:task_app/core/theme/app_typography.dart';
export 'package:task_app/core/theme/bloc/theme_bloc.dart';
export 'package:task_app/core/theme/task_colors.dart';
export 'package:task_app/view/auth/presentation/bloc/auth_bloc.dart'
    show AuthBloc, AuthSignOutRequested;

export 'presentation/pages/settings_page.dart';
export 'presentation/widgets/settings_group.dart';
export 'presentation/widgets/settings_sheets.dart';
export 'presentation/widgets/theme_cards.dart';
