// theme_state.dart
part of 'theme_bloc.dart';

class ThemeState {
  final Presets preset;
  final ThemeMode mode;
  final Fonts font;

  const ThemeState({
    required this.preset,
    required this.mode,
    required this.font,
  });

  ThemeData get light =>
      buildTheme(preset: preset, brightness: Brightness.light, font: font);

  ThemeData get dark =>
      buildTheme(preset: preset, brightness: Brightness.dark, font: font);

  /// What the app shows right now; "System" follows the phone.
  Brightness get brightness => switch (mode) {
    ThemeMode.light => Brightness.light,
    ThemeMode.dark => Brightness.dark,
    ThemeMode.system =>
      WidgetsBinding.instance.platformDispatcher.platformBrightness,
  };

  ThemeState copyWith({Presets? preset, ThemeMode? mode, Fonts? font}) =>
      ThemeState(
        preset: preset ?? this.preset,
        mode: mode ?? this.mode,
        font: font ?? this.font,
      );
}
