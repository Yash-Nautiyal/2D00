import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:task_app/core/theme/app_pallete.dart';
import 'package:task_app/core/theme/bloc/theme_bloc.dart';

class SettingsSwitch extends StatelessWidget {
  final String icon;
  final String title;
  final ThemeData theme;
  final Function() onSwitch;

  const SettingsSwitch({
    super.key,
    required this.theme,
    required this.icon,
    required this.title,
    required this.onSwitch,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: theme.disabledColor.withAlpha(100)),
      ),
      height: 100,
      padding: const EdgeInsets.only(left: 15, right: 0, top: 10, bottom: 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisSize: MainAxisSize.max,
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              SvgPicture.asset(
                icon,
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
                        onChanged: (_) => onSwitch(),
                      ),
                    ),
              ),
            ],
          ),
          Text(title, style: theme.textTheme.bodyMedium),
        ],
      ),
    );
  }
}
