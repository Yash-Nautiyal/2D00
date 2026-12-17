import 'package:task_app/view/task_editor/task_editor.dart';

/// Opens the full-page add/edit screen. Returns the task to save, or null if
/// the user closed it.
Future<Task?> openTaskEditor(
  BuildContext context, {
  Task? task,
  required List<String> knownTags,
}) => Navigator.of(context).push<Task>(
  // Slides up with the same easing as the app's sheets.
  PageRouteBuilder(
    fullscreenDialog: true,
    transitionDuration: const Duration(milliseconds: 420),
    reverseTransitionDuration: const Duration(milliseconds: 300),
    pageBuilder:
        (_, __, ___) => TaskEditorPage(task: task, knownTags: knownTags),
    transitionsBuilder:
        (_, animation, __, child) => SlideTransition(
          position: Tween(begin: const Offset(0, 1), end: Offset.zero).animate(
            CurvedAnimation(
              parent: animation,
              curve: Curves.easeOutCubic,
              reverseCurve: Curves.easeInCubic,
            ),
          ),
          child: child,
        ),
  ),
);

class TaskEditorPage extends StatefulWidget {
  final Task? task;
  final List<String> knownTags;

  const TaskEditorPage({super.key, this.task, required this.knownTags});

  @override
  State<TaskEditorPage> createState() => _TaskEditorPageState();
}

class _TaskEditorPageState extends State<TaskEditorPage> {
  late final _title = TextEditingController(text: widget.task?.title);
  late final _note = TextEditingController(text: widget.task?.description);
  late final _baseDue = widget.task?.dueDate ?? defaultDue(DateTime.now());
  DateTime? _pickedDue;
  late TaskPriority _priority = widget.task?.priority ?? TaskPriority.medium;
  late List<String> _subtasks = [
    for (final s in widget.task?.subtasks ?? <SubTask>[]) s.title,
  ];
  late List<String> _tags = [...?widget.task?.tags];
  // Starts at the default from Settings; not saved with the task yet.
  late String _reminder =
      widget.task?.remind ?? context.read<SettingsCubit>().state.reminder;
  bool _touched = false;
  final _titleFocus = FocusNode();
  Animation<double>? _route;

  // New task: open the keyboard only once the page has finished sliding in,
  // so the keyboard and the page don't animate at the same time.
  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (widget.task != null || _route != null) return;
    _route = ModalRoute.of(context)?.animation;
    if (_route == null || _route!.isCompleted) {
      _titleFocus.requestFocus();
    } else {
      _route!.addStatusListener(_focusWhenOpen);
    }
  }

  void _focusWhenOpen(AnimationStatus status) {
    if (status != AnimationStatus.completed) return;
    _route?.removeStatusListener(_focusWhenOpen);
    if (mounted) _titleFocus.requestFocus();
  }

  @override
  void dispose() {
    _route?.removeStatusListener(_focusWhenOpen);
    _titleFocus.dispose();
    _title.dispose();
    _note.dispose();
    super.dispose();
  }

  void _edit(VoidCallback change) => setState(() {
    change();
    _touched = true;
  });

  Future<void> _close() async {
    final leave =
        !_touched ||
        await confirmSheet(
          context,
          title: 'Discard changes?',
          message: 'What you typed here won’t be saved.',
          action: 'Discard',
        );
    if (leave && mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final now = DateTime.now();
    // An unchanged title on edit isn't read for dates ("Plan for tomorrow").
    final smart = parseSmartText(
      _title.text,
      now,
      dates: _title.text != widget.task?.title,
    );
    // Words typed last win, then a picked date, then the starting time.
    final due = smart.due ?? _pickedDue ?? _baseDue;
    final canSave = smart.title.isNotEmpty;
    final heard = [
      if (smart.due != null) '${dayName(due, now)} ${shortTime(due)}',
      ...smart.tags.map((t) => '#$t'),
    ];

    void save() => Navigator.pop(
      context,
      buildTask(
        original: widget.task,
        title: smart.title,
        note: _note.text,
        due: due,
        priority: _priority,
        subtasks: _subtasks,
        tags: {..._tags, ...smart.tags}.toList(),
        remind: _reminder,
        now: now,
      ),
    );

    // A manual pick takes the typed date words out of the title (and moves
    // typed #tags into the tag list) so the two never disagree.
    void pick(DateTime at) => _edit(() {
      _pickedDue = at;
      _tags = {..._tags, ...smart.tags}.toList();
      _title.text = smart.title;
    });

    final plain = InputDecoration(
      border: InputBorder.none,
      enabledBorder: InputBorder.none,
      focusedBorder: InputBorder.none,
      filled: false,
      isDense: true,
      contentPadding: EdgeInsets.zero,
      hintStyle: TextStyle(color: c.muted),
    );

    return PopScope(
      canPop: !_touched,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _close();
      },
      child: Scaffold(
        // Bottom edge stays open so the list can fade under the home bar.
        body: SafeArea(
          bottom: false,
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(10, 4, 22, 4),
                child: Row(
                  children: [
                    IconButton(
                      onPressed: _close,
                      tooltip: 'Close',
                      icon: Icon(Icons.close_rounded, color: c.ink),
                    ),
                    Expanded(
                      child: Text(
                        widget.task == null ? 'New task' : 'Edit task',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.w700,
                          color: c.ink,
                        ),
                      ),
                    ),
                    AnimatedContainer(
                      duration: const Duration(milliseconds: 220),
                      width: 44,
                      height: 44,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: canSave ? c.fill : c.surface,
                      ),
                      child: IconButton(
                        onPressed: canSave ? save : null,
                        tooltip: 'Save',
                        icon: Icon(
                          Icons.arrow_upward_rounded,
                          color: canSave ? Colors.white : c.muted,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: EdgeFade(
                  child: ListView(
                    keyboardDismissBehavior:
                        ScrollViewKeyboardDismissBehavior.onDrag,
                    physics: const BouncingScrollPhysics(),
                    padding: EdgeInsets.fromLTRB(
                      22,
                      12,
                      22,
                      48 + MediaQuery.viewPaddingOf(context).bottom,
                    ),
                    children: [
                      TextField(
                        controller: _title,
                        focusNode: _titleFocus,
                        onChanged: (_) => _edit(() {}),
                        maxLines: null,
                        textCapitalization: TextCapitalization.sentences,
                        textInputAction: TextInputAction.done,
                        style: AppTypography.title(26, c.ink),
                        decoration: plain.copyWith(
                          hintText: 'What needs doing?',
                          hintStyle: AppTypography.title(26, c.muted),
                        ),
                      ),
                      AnimatedSize(
                        duration: const Duration(milliseconds: 220),
                        alignment: Alignment.topLeft,
                        child:
                            heard.isEmpty
                                ? const SizedBox(width: double.infinity)
                                : Padding(
                                  padding: const EdgeInsets.only(top: 8),
                                  child: Row(
                                    children: [
                                      Icon(
                                        Icons.auto_awesome_rounded,
                                        size: 15,
                                        color: c.today,
                                      ),
                                      const SizedBox(width: 6),
                                      Expanded(
                                        child: Text(
                                          heard.join(' · '),
                                          style: TextStyle(
                                            fontSize: 13.5,
                                            fontWeight: FontWeight.w600,
                                            color: c.today,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                      ),
                      const SizedBox(height: 14),
                      TextField(
                        controller: _note,
                        onChanged: (_) => _edit(() {}),
                        minLines: 1,
                        maxLines: 6,
                        textCapitalization: TextCapitalization.sentences,
                        style: TextStyle(
                          fontSize: 16,
                          height: 1.4,
                          color: c.ink,
                        ),
                        decoration: plain.copyWith(hintText: 'Add a note'),
                      ),
                      EditorSection(
                        label: 'WHEN',
                        child: WhenRow(
                          due: due,
                          now: now,
                          onDate: () async {
                            final day = await pickDay(
                              context,
                              now: now,
                              title: 'Pick a date',
                              action: 'Set',
                            );
                            if (day != null) {
                              pick(
                                DateTime(
                                  day.year,
                                  day.month,
                                  day.day,
                                  due.hour,
                                  due.minute,
                                ),
                              );
                            }
                          },
                          onTime: () async {
                            final at = await pickTime(context, initial: due);
                            if (at != null) pick(at);
                          },
                        ),
                      ),
                      EditorSection(
                        label: 'REMIND ME',
                        child: Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: [
                            for (final r in reminderOptions)
                              EditorChip(
                                label: r,
                                selected: r == _reminder,
                                onTap: () => _edit(() => _reminder = r),
                              ),
                          ],
                        ),
                      ),
                      EditorSection(
                        label: 'PRIORITY',
                        child: PrioritySegments(
                          value: _priority,
                          onChanged: (p) => _edit(() => _priority = p),
                        ),
                      ),
                      EditorSection(
                        label: 'SUBTASKS',
                        child: SubtaskEditor(
                          initial: _subtasks,
                          onChanged: (s) => _edit(() => _subtasks = s),
                        ),
                      ),
                      EditorSection(
                        label: 'TAGS',
                        child: TagEditor(
                          tags: _tags,
                          suggestions: widget.knownTags,
                          onChanged: (t) => _edit(() => _tags = t),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
