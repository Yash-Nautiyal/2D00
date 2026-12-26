// theme_event.dart
part of 'theme_bloc.dart';

abstract class ThemeEvent {}

/// Flips between light and dark (used by the quick toggle on the landing page).
class ToggleBrightnessEvent extends ThemeEvent {}

class ChangeThemeModeEvent extends ThemeEvent {
  final ThemeMode mode;
  ChangeThemeModeEvent(this.mode);
}

class ChangePresetEvent extends ThemeEvent {
  final Presets preset;
  ChangePresetEvent(this.preset);
}

class ChangeFontEvent extends ThemeEvent {
  final Fonts font;
  ChangeFontEvent(this.font);
}
