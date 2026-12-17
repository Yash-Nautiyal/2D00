import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:task_app/core/core.dart';

class SettingsDialog extends StatelessWidget {
  const SettingsDialog({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final presets = AppPallete.primaryPresets;
    final fonts = AppTypography.fontMap;
    final currentPreset = context.watch<ThemeBloc>().state.preset;
    final currentFont = context.watch<ThemeBloc>().state.font;

    return SlideDialog(
      theme: theme,
      title: 'Settings',
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SettingsSwitch(
              theme: theme,
              icon: AssetsHelper.moonSvg,
              title: 'Dark Mode',
              onSwitch:
                  () => context.read<ThemeBloc>().add(ToggleBrightnessEvent()),
            ),
            const SizedBox(height: 20),
            SettingsPresetCard(
              theme: theme,
              presets: presets,
              currentPreset: currentPreset,
              onChange:
                  (presetKey) => context.read<ThemeBloc>().add(
                    ChangePresetEvent(presetKey),
                  ),
            ),
            const SizedBox(height: 20),
            SettingsFontCard(
              theme: theme,
              fonts: fonts,
              currentFont: currentFont,
              onChange:
                  (fontKey) =>
                      context.read<ThemeBloc>().add(ChangeFontEvent(fontKey)),
            ),
          ],
        ),
      ),
    );
  }
}
