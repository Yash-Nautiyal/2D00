import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:task_app/core/theme/app_pallete.dart';
import 'package:task_app/core/theme/bloc/theme_bloc.dart'
    show ThemeBloc, ThemeState, ToggleThemeEvent;
import 'package:task_app/core/common/components/dialog/slide_dialog.dart';

class SettingsDialog extends StatelessWidget {
  const SettingsDialog({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return SlideDialog(
      theme: theme,
      title: 'Settings',
      child: GridView.count(
        crossAxisCount: 2,
        crossAxisSpacing: 10,
        mainAxisSpacing: 10,
        children: [
          Container(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: theme.disabledColor.withAlpha(50)),
            ),
            height: 90,
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisSize: MainAxisSize.max,
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    SvgPicture.asset(
                      'assets/icons/common/ic-moon.svg',
                      color:
                          theme.brightness == Brightness.dark
                              ? theme.disabledColor
                              : null,
                    ),
                    BlocBuilder<ThemeBloc, ThemeState>(
                      builder:
                          (context, state) => Transform.scale(
                            scale: 0.65,
                            child: Switch(
                              value: state.isDarkMode,
                              thumbColor: WidgetStatePropertyAll(
                                theme.brightness == Brightness.dark
                                    ? AppPallete.black
                                    : AppPallete.white,
                              ),
                              trackOutlineColor: WidgetStatePropertyAll(
                                Colors.transparent,
                              ),
                              trackColor: WidgetStatePropertyAll(
                                theme.brightness == Brightness.dark
                                    ? AppPallete.white
                                    : AppPallete.grey400,
                              ),
                              onChanged:
                                  (_) => context.read<ThemeBloc>().add(
                                    ToggleThemeEvent(),
                                  ),
                            ),
                          ),
                    ),
                  ],
                ),
                Text('Dark Mode', style: theme.textTheme.bodyMedium),
              ],
            ),
          ),
          Container(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: theme.disabledColor.withAlpha(50)),
            ),
            height: 90,
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisSize: MainAxisSize.max,
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    // SvgPicture.asset('assets/icons/common/ic-notification.svg'),
                    Transform.scale(
                      scale: 0.8,
                      child: Switch(
                        thumbColor: WidgetStatePropertyAll(
                          theme.scaffoldBackgroundColor,
                        ),
                        trackOutlineColor: WidgetStatePropertyAll(
                          theme.dividerColor,
                        ),
                        inactiveThumbColor: theme.scaffoldBackgroundColor,
                        trackColor: WidgetStatePropertyAll(theme.dividerColor),
                        value: false,
                        onChanged: (value) {},
                        activeColor: theme.colorScheme.primary,
                      ),
                    ),
                  ],
                ),
                Text('Notifications', style: theme.textTheme.bodyMedium),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
