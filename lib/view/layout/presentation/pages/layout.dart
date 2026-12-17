import 'package:task_app/core/core.dart';
import 'package:task_app/view/layout/layout.dart';

class Layout extends StatefulWidget {
  final int initialIndex;
  final String? initialHighlightTaskId;

  const Layout({super.key, this.initialIndex = 0, this.initialHighlightTaskId});

  @override
  State<Layout> createState() => _LayoutState();
}

class _LayoutState extends State<Layout> {
  final _bloc = DashboardBloc(taskRepository: appTaskRepository());
  late int _index = widget.initialIndex;
  User? _user;

  String get _userId => _user?.id ?? '';

  @override
  void initState() {
    super.initState();
    final auth = context.read<AuthBloc>().state;
    if (auth is Authenticated) {
      _user = auth.user;
      _bloc.add(DashboardLoadTasksEvent(userId: _userId));
    }
  }

  @override
  void dispose() {
    _bloc.close();
    super.dispose();
  }

  Future<void> _refresh() async {
    if (_userId.isEmpty) return;
    _bloc.add(DashboardUpdateFiltersEvent(filters: const FilterState()));
    _bloc.add(DashboardLoadTasksEvent(userId: _userId));
    await _bloc.stream
        .firstWhere(
          (s) => s is DashboardDataLoadedState || s is DashboardDataErrorState,
        )
        .timeout(
          const Duration(seconds: 10),
          onTimeout: () => DashboardInitial(),
        );
  }

  Future<void> _openEditor([Task? task]) async {
    final s = _bloc.state;
    final saved = await openTaskEditor(
      context,
      task: task,
      knownTags: s is DashboardDataLoadedState ? allTags(s.alltasks) : const [],
    );
    if (saved == null) return;
    _bloc.add(
      task == null
          ? DashboardAddTaskEvent(userId: _userId, task: saved)
          : DashboardUpdateTaskEvent(userId: _userId, task: saved),
    );
  }

  void _openDetail(Task task) => showTaskDetail(
    context,
    bloc: _bloc,
    task: task,
    userId: _userId,
    onEdit: _openEditor,
  );

  void _openSettings() => openSettings(context, user: _user);

  // Built once and only after first visit: a tab switch then rebuilds
  // nothing, and startup builds only the first tab.
  late final _pages = [
    TodayView(
      userId: _userId,
      user: _user,
      onAvatar: _openSettings,
      onOpenTask: _openDetail,
      onRefresh: _refresh,
    ),
    UpcomingView(
      userId: _userId,
      onOpenTask: _openDetail,
      onAdd: _openEditor,
      onRefresh: _refresh,
    ),
    BrowseView(userId: _userId, onOpenTask: _openDetail, onRefresh: _refresh),
  ];
  late final _visited = {_index};

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;

    return BlocProvider.value(
      value: _bloc,
      child: AnnotatedRegion<SystemUiOverlayStyle>(
        value: dark ? SystemUiOverlayStyle.light : SystemUiOverlayStyle.dark,
        child: BlocListener<DashboardBloc, DashboardState>(
          listenWhen:
              (_, s) =>
                  s is DashboardDataErrorState ||
                  s is DashboardDataSucssfulState,
          listener:
              (context, s) => showAnimatedSnackbar(
                context,
                s is DashboardDataErrorState
                    ? s.error
                    : (s as DashboardDataSucssfulState).successMessage,
                s is DashboardDataErrorState
                    ? SnackbarType.error
                    : SnackbarType.success,
              ),
          child: Scaffold(
            body: IndexedStack(
              index: _index,
              children: [
                for (final (i, page) in _pages.indexed)
                  (_visited.contains(i)
                          // Hidden tabs pause and skip rebuilds until shown.
                          ? TickerMode(enabled: i == _index, child: page)
                          : const SizedBox.shrink())
                      .animate(target: i == _index ? 1 : 0)
                      .fade(duration: 300.ms, curve: Curves.easeOutCubic)
                      .slideY(
                        begin: .015,
                        end: 0,
                        duration: 220.ms,
                        curve: Curves.easeOutCubic,
                      ),
              ],
            ),
            extendBody: true,
            bottomNavigationBar: AppNavBar(
              index: _index,
              onTap:
                  (i) => setState(() {
                    _index = i;
                    _visited.add(i);
                  }),
              onAdd: _openEditor,
            ),
          ),
        ),
      ),
    );
  }
}
