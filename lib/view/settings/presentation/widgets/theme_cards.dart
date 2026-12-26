import 'package:task_app/view/settings/settings_section.dart';

/// Light / Dark / System as three small screen previews. The picked one
/// gets an accent outline.
class ThemeCards extends StatelessWidget {
  final ThemeMode value;
  final ValueChanged<ThemeMode> onChanged;

  const ThemeCards({super.key, required this.value, required this.onChanged});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(14, 14, 14, 12),
      child: Row(
        children: [
          for (final (i, (mode, label))
              in const [
                (ThemeMode.light, 'Light'),
                (ThemeMode.dark, 'Dark'),
                (ThemeMode.system, 'System'),
              ].indexed) ...[
            if (i > 0) const SizedBox(width: 10),
            Expanded(
              child: _ThemeCard(
                mode: mode,
                label: label,
                selected: mode == value,
                onTap: () => onChanged(mode),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _ThemeCard extends StatelessWidget {
  final ThemeMode mode;
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const _ThemeCard({
    required this.mode,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  static const _lightBg = Color(0xFFFFFFFF), _darkBg = Color(0xFF141A21);
  static const _lightLine = Color(0xFFDFE3E8), _darkLine = Color(0xFF28323D);

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    Widget screen(Color bg, Color line) => ColoredBox(
      color: bg,
      child: Padding(
        padding: const EdgeInsets.all(8),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: 26,
              height: 6,
              decoration: BoxDecoration(
                color: line,
                borderRadius: BorderRadius.circular(3),
              ),
            ),
            const SizedBox(height: 8),
            for (final w in const [1.0, .8, .9])
              Padding(
                padding: const EdgeInsets.only(bottom: 5),
                child: FractionallySizedBox(
                  widthFactor: w,
                  child: Container(
                    height: 10,
                    decoration: BoxDecoration(
                      color: line,
                      borderRadius: BorderRadius.circular(4),
                    ),
                  ),
                ),
              ),
            const Spacer(),
            Align(
              alignment: Alignment.bottomRight,
              child: CircleAvatar(radius: 6, backgroundColor: c.accent),
            ),
          ],
        ),
      ),
    );

    return Semantics(
      button: true,
      selected: selected,
      label: '$label theme',
      excludeSemantics: true,
      child: GestureDetector(
        onTap: onTap,
        child: Column(
          children: [
            AnimatedContainer(
              duration: const Duration(milliseconds: 240),
              curve: Curves.easeOutCubic,
              height: 104,
              padding: const EdgeInsets.all(3),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(16),
                border: Border.all(
                  color: selected ? c.accent : c.line,
                  width: selected ? 2 : 1,
                ),
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(12),
                child:
                    mode == ThemeMode.system
                        // Half light, half dark.
                        ? Row(
                          children: [
                            Expanded(child: screen(_lightBg, _lightLine)),
                            Expanded(child: screen(_darkBg, _darkLine)),
                          ],
                        )
                        : mode == ThemeMode.light
                        ? screen(_lightBg, _lightLine)
                        : screen(_darkBg, _darkLine),
              ),
            ),
            const SizedBox(height: 8),
            AnimatedDefaultTextStyle(
              duration: const Duration(milliseconds: 240),
              style: TextStyle(
                fontSize: 14,
                fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                color: selected ? c.ink : c.muted,
              ),
              child: Text(label),
            ),
          ],
        ),
      ),
    );
  }
}
