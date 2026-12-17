import 'package:task_app/view/browse/browse.dart';

/// Browse tab: search, four smart lists and tags. Tapping a list or tag
/// opens it in place under its group; tapping it again closes it. Lists are
/// slivers built lazily, so hundreds of tasks open without a stall.
class BrowseView extends StatefulWidget {
  final String userId;
  final ValueChanged<Task> onOpenTask;
  final Future<void> Function() onRefresh;

  const BrowseView({
    super.key,
    required this.userId,
    required this.onOpenTask,
    required this.onRefresh,
  });

  @override
  State<BrowseView> createState() => _BrowseViewState();
}

enum _Mode { lists, suggestions, results }

class _BrowseViewState extends State<BrowseView> with TickerProviderStateMixin {
  final _scroll = ScrollController();
  final _search = TextEditingController();
  final _focus = FocusNode();
  // Fades the content in when switching lists/search, and an opened panel.
  late final _modeFade = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 220),
    value: 1,
  );
  late final _panelFade = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 320),
    value: 1,
  );
  // Tags fade back in where they land after a list above them closes.
  late final _tagsFade = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 320),
    value: 1,
  );
  // shortcut: recent searches live for this app session only; save them
  // with the other settings if people miss them after a restart.
  List<String> _recent = const [];
  SmartList? _list;
  String? _tag;
  BrowseSort _sort = BrowseSort.date;
  _Mode _shown = _Mode.lists;

  _Mode get _mode =>
      _search.text.trim().isNotEmpty
          ? _Mode.results
          : _focus.hasFocus || _search.text.isNotEmpty
          ? _Mode.suggestions
          : _Mode.lists;

  @override
  void initState() {
    super.initState();
    _focus.addListener(_changed);
    _search.addListener(_changed);
  }

  @override
  void dispose() {
    _scroll.dispose();
    _search.dispose();
    _focus.dispose();
    _modeFade.dispose();
    _panelFade.dispose();
    _tagsFade.dispose();
    super.dispose();
  }

  void _changed() {
    if (_mode != _shown) {
      _modeFade.forward(from: 0);
      if (_scroll.hasClients) _scroll.jumpTo(0);
    }
    setState(() => _shown = _mode);
  }

  void _remember([String? q]) =>
      setState(() => _recent = addRecent(_recent, q ?? _search.text));

  void _pick(String q) {
    _search.value = TextEditingValue(
      text: q,
      selection: TextSelection.collapsed(offset: q.length),
    );
    _remember(q);
  }

  void _cancel() {
    _search.clear();
    _focus.unfocus();
  }

  /// Fades the open panel out before removing it, so nothing jumps.
  /// Opening another panel meanwhile cancels the fade, and this never ends.
  Future<void> _close() async {
    final wasList = _list != null;
    await _panelFade.reverse();
    if (!mounted) return;
    setState(() {
      _list = null;
      _tag = null;
    });
    if (wasList) _tagsFade.forward(from: 0);
  }

  void _openList(SmartList l) {
    if (_list == l) {
      _close();
      return;
    }
    setState(() {
      _list = l;
      _tag = null;
    });
    _panelFade.forward(from: 0);
  }

  void _openTag(String tag) {
    if (_tag == tag) {
      _close();
      return;
    }
    setState(() {
      _tag = tag;
      _list = null;
    });
    _panelFade.forward(from: 0);
  }

  @override
  Widget build(BuildContext context) {
    final bloc = context.read<DashboardBloc>();
    final c = context.colors;
    final headerHeight =
        MediaQuery.paddingOf(context).top + BrowseHeader.height;

    return VisibleBlocBuilder<DashboardBloc, DashboardState>(
      buildWhen: (_, s) => s is! DashboardListenState,
      builder: (context, state) {
        if (state is! DashboardDataLoadedState) {
          return const Center(child: CircularProgressIndicator());
        }
        final now = DateTime.now();
        final tasks = state.alltasks;
        final tags = tagCounts(tasks);
        final query = _search.text;

        void toggle(Task t) => bloc.add(
          DashboardUpdateTaskStatusEvent(
            userId: widget.userId,
            taskId: t.id,
            isCompleted: !isDone(t),
          ),
        );
        void open(Task t) {
          if (query.trim().isNotEmpty) _remember();
          widget.onOpenTask(t);
        }

        void sort(BrowseSort s) => setState(() => _sort = s);
        Widget panel(Widget sliver) =>
            SliverFadeTransition(opacity: _panelFade, sliver: sliver);

        final List<Widget> content = switch (_shown) {
          _Mode.results => [
            SearchResults(
              query: query,
              results: searchTasks(tasks, query),
              now: now,
              onOpen: open,
              onToggle: toggle,
            ),
          ],
          _Mode.suggestions => [
            SliverToBoxAdapter(
              child: SearchSuggestions(
                recent: _recent,
                tags: tags,
                onPick: _pick,
                onClearRecent: () => setState(() => _recent = const []),
              ),
            ),
          ],
          _Mode.lists => [
            SliverToBoxAdapter(
              child: SmartTiles(
                counts: {
                  for (final l in SmartList.values)
                    l: smartList(tasks, l, now).length,
                },
                selected: _list,
                onTap: _openList,
              ),
            ),
            if (_list == SmartList.done)
              panel(
                DonePanel(
                  tasks: tasks,
                  now: now,
                  onOpen: open,
                  onToggle: toggle,
                ),
              )
            else if (_list case final l?)
              panel(
                ListPanel(
                  key: ValueKey(l),
                  title: smartStyle(l, c).$1,
                  color: smartStyle(l, c).$3,
                  tasks: sortTasks(smartList(tasks, l, now), _sort),
                  now: now,
                  sort: _sort,
                  onSort: sort,
                  onOpen: open,
                  onToggle: toggle,
                ),
              ),
            SliverFadeTransition(
              opacity: _tagsFade,
              sliver: SliverToBoxAdapter(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    SectionTitle(
                      title: 'Tags',
                      count:
                          tags.isEmpty
                              ? ''
                              : tags.length == 1
                              ? '1 tag'
                              : '${tags.length} tags',
                      color: c.ink,
                    ),
                    TagCloud(tags: tags, selected: _tag, onTap: _openTag),
                  ],
                ),
              ),
            ),
            if (_tag case final tag?)
              panel(
                ListPanel(
                  key: ValueKey(tag),
                  title: '#$tag',
                  color: c.today,
                  tasks: sortTasks(
                    tasks.where((t) => t.tags.contains(tag)).toList(),
                    _sort,
                  ),
                  now: now,
                  sort: _sort,
                  onSort: sort,
                  onOpen: open,
                  onToggle: toggle,
                ),
              ),
          ],
        };

        return Stack(
          children: [
            EdgeFade(
              start: false,
              child: CustomScrollView(
                controller: _scroll,
                keyboardDismissBehavior:
                    ScrollViewKeyboardDismissBehavior.onDrag,
                physics: const BouncingScrollPhysics(
                  parent: AlwaysScrollableScrollPhysics(),
                ),
                slivers: [
                  SliverToBoxAdapter(child: SizedBox(height: headerHeight)),
                  CupertinoSliverRefreshControl(onRefresh: widget.onRefresh),
                  SliverPadding(
                    // Clears the floating dock (it is part of the bottom padding).
                    padding: EdgeInsets.fromLTRB(
                      22,
                      4,
                      22,
                      24 + MediaQuery.paddingOf(context).bottom,
                    ),
                    sliver: SliverFadeTransition(
                      opacity: _modeFade,
                      sliver: SliverMainAxisGroup(slivers: content),
                    ),
                  ),
                ],
              ),
            ),
            ListenableBuilder(
              listenable: _scroll,
              builder:
                  (context, _) => BrowseHeader(
                    t:
                        _scroll.hasClients
                            ? (_scroll.offset / 24).clamp(0.0, 1.0)
                            : 0,
                    controller: _search,
                    focus: _focus,
                    searching: _shown != _Mode.lists,
                    onSubmit: _remember,
                    onCancel: _cancel,
                  ),
            ),
          ],
        );
      },
    );
  }
}
