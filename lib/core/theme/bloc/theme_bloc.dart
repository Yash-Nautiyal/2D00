import 'package:bloc/bloc.dart';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:task_app/core/core.dart';
part 'theme_event.dart';
part 'theme_state.dart';

/// Look of the app: light / dark / system, accent preset and font. Saved on
/// the device.
class ThemeBloc extends Bloc<ThemeEvent, ThemeState> {
  final SharedPreferences _prefs;

  ThemeBloc._(this._prefs, ThemeState initial) : super(initial) {
    on<ToggleBrightnessEvent>(
      (_, emit) => _setMode(
        state.brightness == Brightness.dark ? ThemeMode.light : ThemeMode.dark,
        emit,
      ),
    );
    on<ChangeThemeModeEvent>((e, emit) => _setMode(e.mode, emit));
    on<ChangePresetEvent>((e, emit) {
      _prefs.setInt('theme_preset', e.preset.index);
      emit(state.copyWith(preset: e.preset));
    });
    on<ChangeFontEvent>((e, emit) {
      _prefs.setInt('theme_font', e.font.index);
      AppTypography.setPrimaryFont(e.font);
      emit(state.copyWith(font: e.font));
    });
  }

  static Future<ThemeBloc> create() async {
    final prefs = await SharedPreferences.getInstance();
    final font =
        Fonts.values[prefs.getInt('theme_font') ?? Fonts.publicSans.index];
    AppTypography.setPrimaryFont(font);
    // Older installs saved only a dark/light flag.
    final savedMode = prefs.getInt('theme_mode');
    final mode =
        savedMode != null
            ? ThemeMode.values[savedMode]
            : (prefs.getBool('theme_isDark') ?? false)
            ? ThemeMode.dark
            : ThemeMode.light;
    return ThemeBloc._(
      prefs,
      ThemeState(
        preset:
            Presets.values[prefs.getInt('theme_preset') ?? Presets.green.index],
        mode: mode,
        font: font,
      ),
    );
  }

  void _setMode(ThemeMode mode, Emitter<ThemeState> emit) {
    _prefs.setInt('theme_mode', mode.index);
    emit(state.copyWith(mode: mode));
  }
}
