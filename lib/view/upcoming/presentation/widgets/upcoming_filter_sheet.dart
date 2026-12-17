import 'package:task_app/view/upcoming/upcoming.dart';

/// Filter sheet: priorities and tags (any of the picked ones). Returns the
/// new filter, or null if dismissed.
Future<UpcomingFilter?> pickUpcomingFilter(
  BuildContext context, {
  required UpcomingFilter current,
  required List<String> tags,
}) => showAppSheet<UpcomingFilter>(
  context,
  title: 'Filter',
  child: _FilterSheet(current: current, tags: tags),
);

class _FilterSheet extends StatefulWidget {
  final UpcomingFilter current;
  final List<String> tags;

  const _FilterSheet({required this.current, required this.tags});

  @override
  State<_FilterSheet> createState() => _FilterSheetState();
}

class _FilterSheetState extends State<_FilterSheet> {
  late final _priorities = {...widget.current.priorities};
  late final _tags = {...widget.current.tags};

  void _flip<T>(Set<T> set, T value) =>
      setState(() => set.contains(value) ? set.remove(value) : set.add(value));

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final label = TextStyle(
      fontSize: 13,
      fontWeight: FontWeight.w700,
      letterSpacing: .3,
      color: c.muted,
    );
    final button = FilledButton.styleFrom(
      minimumSize: const Size(0, 52),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      textStyle: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
    );

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Flexible(
          child: EdgeFade(
            child: SingleChildScrollView(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('PRIORITY', style: label),
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      for (final p in TaskPriority.values.reversed)
                        _Chip(
                          label: getPriorityText(p),
                          icon: Icons.flag_rounded,
                          iconColor: priorityColor(p, c),
                          selected: _priorities.contains(p),
                          onTap: () => _flip(_priorities, p),
                        ),
                    ],
                  ),
                  if (widget.tags.isNotEmpty) ...[
                    const SizedBox(height: 22),
                    Text('TAGS', style: label),
                    const SizedBox(height: 10),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        for (final t in widget.tags)
                          _Chip(
                            label: '#$t',
                            selected: _tags.contains(t),
                            onTap: () => _flip(_tags, t),
                          ),
                      ],
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
        const SizedBox(height: 22),
        Row(
          children: [
            Expanded(
              child: FilledButton(
                onPressed: () => Navigator.pop(context, const UpcomingFilter()),
                style: button.copyWith(
                  backgroundColor: WidgetStatePropertyAll(c.surface),
                  foregroundColor: WidgetStatePropertyAll(c.ink),
                ),
                child: const Text('Clear'),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: FilledButton(
                onPressed:
                    () => Navigator.pop(
                      context,
                      UpcomingFilter(priorities: _priorities, tags: _tags),
                    ),
                style: button.copyWith(
                  backgroundColor: WidgetStatePropertyAll(c.fill),
                  foregroundColor: const WidgetStatePropertyAll(Colors.white),
                ),
                child: const Text('Apply'),
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _Chip extends StatelessWidget {
  final String label;
  final IconData? icon;
  final Color? iconColor;
  final bool selected;
  final VoidCallback onTap;

  const _Chip({
    required this.label,
    this.icon,
    this.iconColor,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Material(
      color: selected ? c.fill : c.surface,
      shape: const StadiumBorder(),
      child: InkWell(
        onTap: onTap,
        customBorder: const StadiumBorder(),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (icon != null) ...[
                Icon(
                  icon,
                  size: 17,
                  color: selected ? Colors.white : iconColor,
                ),
                const SizedBox(width: 6),
              ],
              Text(
                label,
                style: TextStyle(
                  fontSize: 14.5,
                  fontWeight: FontWeight.w600,
                  color: selected ? Colors.white : c.ink,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
