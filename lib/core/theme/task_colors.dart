import 'package:flutter/material.dart';
import 'package:task_app/core/theme/app_pallete.dart';

/// Semantic colors for task state. Red means overdue and nothing else;
/// priority uses amber / blue / grey.
class TaskColors extends ThemeExtension<TaskColors> {
  final Color overdue;
  final Color overdueBg;
  final Color today;
  final Color todayBg;
  final Color high;
  final Color medium;
  final Color low;
  final Color fill;
  final Color accent; // buttons and highlights, follows the accent preset
  final Color surface;
  final Color line;
  final Color muted;
  final Color ink;

  const TaskColors({
    required this.overdue,
    required this.overdueBg,
    required this.today,
    required this.todayBg,
    required this.high,
    required this.medium,
    required this.low,
    required this.fill,
    required this.accent,
    required this.surface,
    required this.line,
    required this.muted,
    required this.ink,
  });

  static const light = TaskColors(
    overdue: AppPallete.errorDark,
    overdueBg: Color(0xFFFFE9E3),
    today: AppPallete.primaryDark,
    todayBg: Color(0xFFE3F8EE),
    high: AppPallete.warningDark,
    medium: AppPallete.infoDark,
    low: AppPallete.grey500,
    fill: AppPallete.primaryDark,
    accent: AppPallete.primaryMain,
    surface: AppPallete.grey200,
    line: AppPallete.grey300,
    muted: AppPallete.grey600,
    ink: AppPallete.grey800,
  );

  static const dark = TaskColors(
    overdue: AppPallete.errorLight,
    overdueBg: Color(0x29FF5630),
    today: AppPallete.primaryLight,
    todayBg: Color(0x2E00A76F),
    high: AppPallete.warningLight,
    medium: AppPallete.infoLight,
    low: AppPallete.grey600,
    fill: AppPallete.primaryDark,
    accent: AppPallete.primaryMain,
    surface: AppPallete.grey800,
    line: AppPallete.containerColor,
    muted: AppPallete.grey500,
    ink: AppPallete.white,
  );

  /// The same colours with today / fill / accent taken from an accent
  /// preset ({Lighter, Light, Main, Dark, Darker}).
  TaskColors withAccent(Map<String, Color> p) {
    final dark = this == TaskColors.dark;
    return TaskColors(
      overdue: overdue,
      overdueBg: overdueBg,
      today: dark ? p['Light']! : p['Dark']!,
      todayBg: p['Main']!.withValues(alpha: dark ? .18 : .12),
      high: high,
      medium: medium,
      low: low,
      fill: p['Dark']!,
      accent: p['Main']!,
      surface: surface,
      line: line,
      muted: muted,
      ink: ink,
    );
  }

  @override
  TaskColors copyWith() => this;

  @override
  TaskColors lerp(TaskColors? other, double t) =>
      other != null && t >= .5 ? other : this;
}

extension TaskColorsContext on BuildContext {
  TaskColors get colors => Theme.of(this).extension<TaskColors>()!;
}
