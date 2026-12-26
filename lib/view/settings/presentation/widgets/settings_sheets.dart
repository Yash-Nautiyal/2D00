import 'package:task_app/view/settings/settings_section.dart';

/// Accent choices. Red is left out: in this app red only means overdue.
const accentOptions = {
  Presets.green: 'Green',
  Presets.blue: 'Teal',
  Presets.darkBlue: 'Blue',
  Presets.purple: 'Purple',
  Presets.orange: 'Amber',
};

String accentName(Presets p) => accentOptions[p] ?? 'Red';

Color accentColor(Presets p) =>
    (AppPallete.primaryPresets[p] as Map<String, Color>)['Main']!;

/// One tappable line in a picker sheet: leading widget, label, check mark.
class _Option extends StatelessWidget {
  final Widget leading;
  final String label;
  final TextStyle? style;
  final bool selected;
  final VoidCallback onTap;

  const _Option({
    required this.leading,
    required this.label,
    required this.selected,
    required this.onTap,
    this.style,
  });

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(14),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 12),
        child: Row(
          children: [
            leading,
            const SizedBox(width: 14),
            Expanded(
              child: Text(
                label,
                style: (style ?? const TextStyle()).copyWith(
                  fontSize: 16,
                  fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                  color: c.ink,
                ),
              ),
            ),
            AnimatedScale(
              scale: selected ? 1 : 0,
              duration: const Duration(milliseconds: 220),
              curve: Curves.easeOutBack,
              child: Icon(Icons.check_rounded, color: c.today),
            ),
          ],
        ),
      ),
    );
  }
}

Future<Presets?> pickAccent(BuildContext context, Presets current) =>
    showAppSheet<Presets>(
      context,
      title: 'Accent colour',
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (final MapEntry(key: p, value: name) in accentOptions.entries)
            Builder(
              builder:
                  (context) => _Option(
                    leading: CircleAvatar(
                      radius: 12,
                      backgroundColor: accentColor(p),
                    ),
                    label: name,
                    selected: p == current,
                    onTap: () => Navigator.pop(context, p),
                  ),
            ),
        ],
      ),
    );

Future<Fonts?> pickFont(BuildContext context, Fonts current) =>
    showAppSheet<Fonts>(
      context,
      title: 'Font',
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (final MapEntry(key: f, value: name)
              in AppTypography.fontMap.entries)
            Builder(
              builder: (context) {
                final family = GoogleFonts.getFont(AppTypography.fontFamily(f));
                return _Option(
                  leading: SizedBox(
                    width: 30,
                    child: Text(
                      'Aa',
                      style: family.copyWith(
                        fontSize: 20,
                        fontWeight: FontWeight.w700,
                        color: context.colors.today,
                      ),
                    ),
                  ),
                  label: name,
                  style: family,
                  selected: f == current,
                  onTap: () => Navigator.pop(context, f),
                );
              },
            ),
        ],
      ),
    );

Future<String?> pickReminder(
  BuildContext context,
  String current,
) => showAppSheet<String>(
  context,
  title: 'Default reminder',
  child: Column(
    mainAxisSize: MainAxisSize.min,
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Builder(
        builder:
            (context) => Padding(
              padding: const EdgeInsets.only(bottom: 6),
              child: Text(
                'New tasks start with this reminder. You can change it on any task.',
                style: TextStyle(fontSize: 14, color: context.colors.muted),
              ),
            ),
      ),
      for (final r in reminderOptions)
        Builder(
          builder:
              (context) => _Option(
                leading: Icon(
                  r == 'None'
                      ? Icons.notifications_off_outlined
                      : Icons.notifications_active_outlined,
                  color: context.colors.muted,
                ),
                label: r == 'None' || r == 'At due' ? r : '$r before',
                selected: r == current,
                onTap: () => Navigator.pop(context, r),
              ),
        ),
    ],
  ),
);
