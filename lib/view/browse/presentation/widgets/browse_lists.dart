import 'package:task_app/view/browse/browse.dart';

/// Name, icon and colour of each smart list.
(String, IconData, Color) smartStyle(SmartList l, TaskColors c) => switch (l) {
  SmartList.overdue => ('Overdue', Icons.error_outline_rounded, c.overdue),
  SmartList.high => ('High priority', Icons.flag_rounded, c.high),
  SmartList.open => ('All open', Icons.inbox_rounded, c.today),
  SmartList.done => ('Completed', Icons.check_circle_rounded, c.accent),
};

/// The four smart list tiles in a 2×2 grid. The open one is outlined.
class SmartTiles extends StatelessWidget {
  final Map<SmartList, int> counts;
  final SmartList? selected;
  final ValueChanged<SmartList> onTap;

  const SmartTiles({
    super.key,
    required this.counts,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    Widget tile(SmartList l) => Expanded(
      child: _Tile(
        list: l,
        count: counts[l] ?? 0,
        selected: l == selected,
        onTap: () => onTap(l),
      ),
    );
    return Column(
      children: [
        Row(
          children: [
            tile(SmartList.overdue),
            const SizedBox(width: 12),
            tile(SmartList.high),
          ],
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            tile(SmartList.open),
            const SizedBox(width: 12),
            tile(SmartList.done),
          ],
        ),
      ],
    );
  }
}

class _Tile extends StatelessWidget {
  final SmartList list;
  final int count;
  final bool selected;
  final VoidCallback onTap;

  const _Tile({
    required this.list,
    required this.count,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final (name, icon, color) = smartStyle(list, c);
    return Semantics(
      button: true,
      selected: selected,
      label: '$name, $count',
      child: GestureDetector(
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 220),
          curve: Curves.easeOutCubic,
          height: 96,
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: selected ? color.withValues(alpha: .14) : c.surface,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(
              color: selected ? color : Colors.transparent,
              width: 1.5,
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    width: 32,
                    height: 32,
                    decoration: BoxDecoration(
                      color: color.withValues(alpha: .16),
                      shape: BoxShape.circle,
                    ),
                    child: Icon(icon, size: 18, color: color),
                  ),
                  const Spacer(),
                  Text(
                    '$count',
                    style: AppTypography.title(
                      26,
                      count == 0 ? c.muted : c.ink,
                    ),
                  ),
                ],
              ),
              const Spacer(),
              Text(
                name,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                  color: c.ink,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Tags as a chip cloud, each with its open count. The open one is filled.
class TagCloud extends StatelessWidget {
  final List<(String, int)> tags;
  final String? selected;
  final ValueChanged<String> onTap;

  const TagCloud({
    super.key,
    required this.tags,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    if (tags.isEmpty) {
      return Text(
        'No tags yet. Add #tags when you write a task.',
        style: TextStyle(fontSize: 15, color: c.muted),
      );
    }
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        for (final (tag, count) in tags)
          TagChip(
            tag: tag,
            count: count,
            selected: tag == selected,
            onTap: () => onTap(tag),
          ),
      ],
    );
  }
}

/// One "#tag  n" chip, also used for search suggestions.
class TagChip extends StatelessWidget {
  final String tag;
  final int? count;
  final bool selected;
  final VoidCallback onTap;

  const TagChip({
    super.key,
    required this.tag,
    required this.onTap,
    this.count,
    this.selected = false,
  });

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final fg = selected ? Colors.white : c.ink;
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
              Text(
                '#$tag',
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w600,
                  color: fg,
                ),
              ),
              if (count != null) ...[
                const SizedBox(width: 8),
                Text(
                  '$count',
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: selected ? Colors.white70 : c.muted,
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
