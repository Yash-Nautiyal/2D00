import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

/// Like [BlocBuilder], but while its tab is hidden (an ancestor
/// [TickerMode] is off) it only keeps the newest state and rebuilds once,
/// when the tab is shown again. One change then rebuilds only the tab on
/// screen instead of every tab at once.
class VisibleBlocBuilder<B extends StateStreamable<S>, S>
    extends StatefulWidget {
  final bool Function(S previous, S current) buildWhen;
  final Widget Function(BuildContext context, S state) builder;

  const VisibleBlocBuilder({
    super.key,
    required this.buildWhen,
    required this.builder,
  });

  @override
  State<VisibleBlocBuilder<B, S>> createState() =>
      _VisibleBlocBuilderState<B, S>();
}

class _VisibleBlocBuilderState<B extends StateStreamable<S>, S>
    extends State<VisibleBlocBuilder<B, S>> {
  late S _shown; // state the builder last used
  late S _seen; // last state from the bloc, for buildWhen
  S? _pending; // newest buildable state that arrived while hidden
  bool _visible = true;
  StreamSubscription<S>? _sub;

  @override
  void initState() {
    super.initState();
    final bloc = context.read<B>();
    _shown = _seen = bloc.state;
    _sub = bloc.stream.listen((s) {
      final build = widget.buildWhen(_seen, s);
      _seen = s;
      if (!build) return;
      if (_visible) {
        setState(() => _shown = s);
      } else {
        _pending = s;
      }
    });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // Shown again: catch up with whatever changed while hidden.
    _visible = TickerMode.valuesOf(context).enabled;
    final pending = _pending;
    if (pending != null && _visible) {
      _pending = null;
      _shown = pending;
    }
  }

  @override
  void dispose() {
    _sub?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return widget.builder(context, _shown);
  }
}
