import 'package:task_app/view/browse/browse.dart';

/// Before typing: recent searches and tags to tap.
class SearchSuggestions extends StatelessWidget {
  final List<String> recent;
  final List<(String, int)> tags;
  final ValueChanged<String> onPick;
  final VoidCallback onClearRecent;

  const SearchSuggestions({
    super.key,
    required this.recent,
    required this.tags,
    required this.onPick,
    required this.onClearRecent,
  });

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final label = TextStyle(
      fontSize: 13,
      fontWeight: FontWeight.w700,
      letterSpacing: .3,
      color: c.muted,
    );
    if (recent.isEmpty && tags.isEmpty) {
      return Padding(
        padding: const EdgeInsets.only(top: 16),
        child: Text(
          'Search titles, notes, subtasks and #tags.',
          style: TextStyle(fontSize: 15, color: c.muted),
        ),
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (recent.isNotEmpty) ...[
          Row(
            children: [
              Expanded(child: Text('RECENT', style: label)),
              TextButton(
                onPressed: onClearRecent,
                style: TextButton.styleFrom(
                  foregroundColor: c.accent,
                  side: BorderSide.none,
                  padding: EdgeInsets.zero,
                  minimumSize: const Size(44, 44),
                  alignment: Alignment.centerRight,
                ),
                child: const Text('Clear'),
              ),
            ],
          ),
          for (final r in recent)
            InkWell(
              onTap: () => onPick(r),
              borderRadius: BorderRadius.circular(12),
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 11),
                child: Row(
                  children: [
                    Icon(Icons.history_rounded, size: 20, color: c.muted),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        r,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(fontSize: 16, color: c.ink),
                      ),
                    ),
                    Icon(Icons.north_west_rounded, size: 16, color: c.muted),
                  ],
                ),
              ),
            ),
          const SizedBox(height: 16),
        ],
        if (tags.isNotEmpty) ...[
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: Text('TAGS', style: label),
          ),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final (tag, _) in tags)
                TagChip(tag: tag, onTap: () => onPick('#$tag')),
            ],
          ),
        ],
      ],
    );
  }
}

/// After typing: every match, open first (a sliver, built lazily).
class SearchResults extends StatelessWidget {
  final String query;
  final List<Task> results;
  final DateTime now;
  final ValueChanged<Task> onOpen;
  final ValueChanged<Task> onToggle;

  const SearchResults({
    super.key,
    required this.query,
    required this.results,
    required this.now,
    required this.onOpen,
    required this.onToggle,
  });

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    if (results.isEmpty) {
      return SliverToBoxAdapter(
        child: Padding(
          padding: const EdgeInsets.only(top: 32),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Icon(Icons.search_off_rounded, size: 36, color: c.muted),
              const SizedBox(height: 10),
              Text(
                'No tasks match “${query.trim()}”',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.w700,
                  color: c.ink,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                'Try another word, or #tag for tags only.',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 15, color: c.muted),
              ),
            ],
          ),
        ),
      );
    }
    return SliverMainAxisGroup(
      slivers: [
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.only(top: 4, bottom: 8),
            child: Text(
              results.length == 1 ? '1 result' : '${results.length} results',
              style: TextStyle(fontSize: 14, color: c.muted),
            ),
          ),
        ),
        BrowseRows(
          tasks: results,
          now: now,
          label: (t) => browseLabel(t, now),
          onOpen: onOpen,
          onToggle: onToggle,
        ),
      ],
    );
  }
}
