import 'package:task_app/core/core.dart';
import 'package:task_app/view/task_editor/task_editor.dart';

const _quick = Duration(milliseconds: 220);

/// Small grey label above each group of controls.
class EditorSection extends StatelessWidget {
  final String label;
  final Widget child;

  const EditorSection({super.key, required this.label, required this.child});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 22),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w700,
              letterSpacing: .3,
              color: context.colors.muted,
            ),
          ),
          const SizedBox(height: 10),
          child,
        ],
      ),
    );
  }
}

/// Rounded chip used for dates, times, reminders and tags. Filled green when
/// [selected]; red text when [warn].
class EditorChip extends StatelessWidget {
  final String label;
  final IconData? icon;
  final bool selected;
  final bool warn;
  final VoidCallback? onTap;
  final VoidCallback? onRemove;

  const EditorChip({
    super.key,
    required this.label,
    this.icon,
    this.selected = false,
    this.warn = false,
    this.onTap,
    this.onRemove,
  });

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final fg =
        selected
            ? Colors.white
            : warn
            ? c.overdue
            : c.ink;
    return Material(
      color: selected ? c.fill : (warn ? c.overdueBg : c.surface),
      shape: const StadiumBorder(),
      child: InkWell(
        onTap: onTap,
        customBorder: const StadiumBorder(),
        child: AnimatedSize(
          duration: _quick,
          child: Padding(
            padding: EdgeInsets.fromLTRB(
              icon == null ? 14 : 12,
              9,
              onRemove == null ? 14 : 6,
              9,
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (icon != null) ...[
                  Icon(icon, size: 18, color: fg),
                  const SizedBox(width: 6),
                ],
                Text(
                  label,
                  style: TextStyle(
                    fontSize: 14.5,
                    fontWeight: FontWeight.w600,
                    color: fg,
                  ),
                ),
                if (onRemove != null)
                  GestureDetector(
                    onTap: onRemove,
                    child: Padding(
                      padding: const EdgeInsets.only(left: 4),
                      child: Icon(
                        Icons.close_rounded,
                        size: 16,
                        color: c.muted,
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Date and time chips, with a warning when the time has already passed.
class WhenRow extends StatelessWidget {
  final DateTime due;
  final DateTime now;
  final VoidCallback onDate;
  final VoidCallback onTime;

  const WhenRow({
    super.key,
    required this.due,
    required this.now,
    required this.onDate,
    required this.onTime,
  });

  @override
  Widget build(BuildContext context) {
    final past = due.isBefore(now);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            EditorChip(
              icon: Icons.event_rounded,
              label: '${dayName(due, now)}, ${shortDate(due)}',
              warn: past,
              onTap: onDate,
            ),
            EditorChip(
              icon: Icons.schedule_rounded,
              label: shortTime(due),
              warn: past,
              onTap: onTime,
            ),
          ],
        ),
        AnimatedSize(
          duration: _quick,
          alignment: Alignment.topLeft,
          child:
              past
                  ? Padding(
                    padding: const EdgeInsets.only(top: 8),
                    child: Text(
                      'This time has already passed. The task will show as overdue.',
                      style: TextStyle(
                        fontSize: 13,
                        color: context.colors.overdue,
                      ),
                    ),
                  )
                  : const SizedBox(width: double.infinity),
        ),
      ],
    );
  }
}

/// High / Medium / Low as one segmented control.
class PrioritySegments extends StatelessWidget {
  final TaskPriority value;
  final ValueChanged<TaskPriority> onChanged;

  const PrioritySegments({
    super.key,
    required this.value,
    required this.onChanged,
  });

  static const _options = [
    TaskPriority.high,
    TaskPriority.medium,
    TaskPriority.low,
  ];
  static const _slide = Duration(milliseconds: 300);

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Container(
      height: 50,
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: c.surface,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Stack(
        children: [
          // One highlight that slides to the picked option.
          AnimatedAlign(
            alignment: Alignment(-1.0 + _options.indexOf(value), 0),
            duration: _slide,
            curve: Curves.easeOutCubic,
            child: FractionallySizedBox(
              widthFactor: 1 / _options.length,
              heightFactor: 1,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: Theme.of(context).scaffoldBackgroundColor,
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
            ),
          ),
          Positioned.fill(
            child: Row(
              children: [
                for (final p in _options)
                  Expanded(
                    child: Semantics(
                      button: true,
                      selected: p == value,
                      child: GestureDetector(
                        behavior: HitTestBehavior.opaque,
                        onTap: () => onChanged(p),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            AppSvgBuilder(
                              AssetsHelper.flagBoldSvg,
                              width: 17,
                              height: 17,
                              color: priorityColor(p, c),
                            ),
                            const SizedBox(width: 6),
                            AnimatedDefaultTextStyle(
                              duration: _slide,
                              style: TextStyle(
                                fontSize: 14.5,
                                fontWeight: FontWeight.w600,
                                color: p == value ? c.ink : c.muted,
                              ),
                              child: Text(getPriorityText(p)),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Inline subtask list: one text field per subtask, return adds the next,
/// × removes. Reports the titles on every change.
class SubtaskEditor extends StatefulWidget {
  final List<String> initial;
  final ValueChanged<List<String>> onChanged;

  const SubtaskEditor({
    super.key,
    required this.initial,
    required this.onChanged,
  });

  @override
  State<SubtaskEditor> createState() => _SubtaskEditorState();
}

class _SubtaskEditorState extends State<SubtaskEditor> {
  late final _fields = [
    for (final t in widget.initial) TextEditingController(text: t),
  ];
  final _focus = <FocusNode>[];

  @override
  void initState() {
    super.initState();
    _focus.addAll(_fields.map((_) => FocusNode()));
  }

  @override
  void dispose() {
    for (final f in _fields) {
      f.dispose();
    }
    for (final f in _focus) {
      f.dispose();
    }
    super.dispose();
  }

  void _report() => widget.onChanged([for (final f in _fields) f.text]);

  void _add() {
    setState(() {
      _fields.add(TextEditingController());
      _focus.add(FocusNode());
    });
    WidgetsBinding.instance.addPostFrameCallback(
      (_) => _focus.last.requestFocus(),
    );
  }

  void _remove(int i) {
    setState(() {
      _fields.removeAt(i).dispose();
      _focus.removeAt(i).dispose();
    });
    _report();
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Container(
      decoration: BoxDecoration(
        color: c.surface,
        borderRadius: BorderRadius.circular(16),
      ),
      child: AnimatedSize(
        duration: _quick,
        alignment: Alignment.topCenter,
        child: Column(
          children: [
            for (final (i, field) in _fields.indexed)
              Padding(
                padding: const EdgeInsets.only(left: 16, right: 4),
                child: Row(
                  children: [
                    Icon(Icons.circle_outlined, size: 18, color: c.muted),
                    const SizedBox(width: 12),
                    Expanded(
                      child: TextField(
                        controller: field,
                        focusNode: _focus[i],
                        onChanged: (_) => _report(),
                        // Keep focus here; _add moves it to the new row.
                        onEditingComplete: () {},
                        onSubmitted: (_) => _add(),
                        textInputAction: TextInputAction.next,
                        textCapitalization: TextCapitalization.sentences,
                        style: TextStyle(fontSize: 15.5, color: c.ink),
                        decoration: InputDecoration(
                          hintText: 'Subtask',
                          hintStyle: TextStyle(color: c.muted),
                          border: InputBorder.none,
                          enabledBorder: InputBorder.none,
                          focusedBorder: InputBorder.none,
                          filled: false,
                          isDense: true,
                          contentPadding: const EdgeInsets.symmetric(
                            vertical: 14,
                          ),
                        ),
                      ),
                    ),
                    IconButton(
                      onPressed: () => _remove(i),
                      tooltip: 'Remove subtask',
                      icon: Icon(Icons.close_rounded, size: 18, color: c.muted),
                    ),
                  ],
                ),
              ),
            InkWell(
              onTap: _add,
              borderRadius: BorderRadius.circular(16),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 14,
                ),
                child: Row(
                  children: [
                    Icon(Icons.add_rounded, size: 20, color: c.today),
                    const SizedBox(width: 10),
                    Text(
                      'Add subtask',
                      style: TextStyle(
                        fontSize: 15.5,
                        fontWeight: FontWeight.w600,
                        color: c.today,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Tag chips with remove, a small field to add one, and tags used before as
/// one-tap suggestions.
class TagEditor extends StatefulWidget {
  final List<String> tags;
  final List<String> suggestions;
  final ValueChanged<List<String>> onChanged;

  const TagEditor({
    super.key,
    required this.tags,
    required this.suggestions,
    required this.onChanged,
  });

  @override
  State<TagEditor> createState() => _TagEditorState();
}

class _TagEditorState extends State<TagEditor> {
  final _field = TextEditingController();

  @override
  void dispose() {
    _field.dispose();
    super.dispose();
  }

  void _add(String raw) {
    final tag = raw.replaceAll('#', '').trim().toLowerCase();
    _field.clear();
    if (tag.isEmpty || widget.tags.contains(tag)) return;
    widget.onChanged([...widget.tags, tag]);
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final unused = widget.suggestions.where((s) => !widget.tags.contains(s));
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        for (final t in widget.tags)
          EditorChip(
            label: '#$t',
            selected: true,
            onRemove:
                () => widget.onChanged([
                  for (final x in widget.tags)
                    if (x != t) x,
                ]),
          ),
        SizedBox(
          width: 130,
          child: TextField(
            controller: _field,
            onSubmitted: _add,
            textInputAction: TextInputAction.done,
            style: TextStyle(fontSize: 14.5, color: c.ink),
            decoration: InputDecoration(
              hintText: '+ Add tag',
              hintStyle: TextStyle(color: c.muted),
              border: InputBorder.none,
              enabledBorder: InputBorder.none,
              focusedBorder: InputBorder.none,
              filled: false,
              isDense: true,
            ),
          ),
        ),
        for (final s in unused) EditorChip(label: '#$s', onTap: () => _add(s)),
      ],
    );
  }
}
