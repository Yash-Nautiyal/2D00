import 'package:flutter/material.dart';

/// Wrap any scrolling list (vertical or sideways) so content fades out at
/// its edges instead of being cut. Each edge fades only while there is more
/// content past it, so nothing looks faded at rest. Turn [start] off when a
/// pinned header already covers the leading edge.
///
/// The fade is a strip of [background] (the screen colour by default) laid
/// over the edge, not a mask: a mask would put the list in its own layer and
/// stop frosted headers inside it from blurring.
class EdgeFade extends StatefulWidget {
  final Widget child;
  final bool start;
  final Color? background;

  const EdgeFade({
    super.key,
    required this.child,
    this.start = true,
    this.background,
  });

  @override
  State<EdgeFade> createState() => _EdgeFadeState();
}

class _EdgeFadeState extends State<EdgeFade> {
  static const _size = 32.0;
  double _start = 0, _end = 0;
  Axis _axis = Axis.vertical;

  bool _onMetrics(Notification n) {
    final m = switch (n) {
      ScrollNotification(:final metrics) when n.depth == 0 => metrics,
      ScrollMetricsNotification(:final metrics) when n.depth == 0 => metrics,
      _ => null,
    };
    if (m == null) return false;
    final start = widget.start ? (m.extentBefore / _size).clamp(0.0, 1.0) : 0.0;
    final end = (m.extentAfter / _size).clamp(0.0, 1.0);
    if (start != _start || end != _end || m.axis != _axis) {
      setState(() {
        _start = start;
        _end = end;
        _axis = m.axis;
      });
    }
    return false;
  }

  @override
  Widget build(BuildContext context) {
    final bg = widget.background ?? Theme.of(context).scaffoldBackgroundColor;
    final vertical = _axis == Axis.vertical;

    Widget strip(bool leading, double strength) {
      final from =
          vertical
              ? (leading ? Alignment.topCenter : Alignment.bottomCenter)
              : (leading ? Alignment.centerLeft : Alignment.centerRight);
      return Positioned(
        top: vertical && !leading ? null : 0,
        bottom: vertical && leading ? null : 0,
        left: !vertical && !leading ? null : 0,
        right: !vertical && leading ? null : 0,
        height: vertical ? _size : null,
        width: vertical ? null : _size,
        child: IgnorePointer(
          child: DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: from,
                end: -from,
                colors: [
                  bg.withValues(alpha: strength),
                  bg.withValues(alpha: 0),
                ],
              ),
            ),
          ),
        ),
      );
    }

    return NotificationListener<Notification>(
      onNotification: _onMetrics,
      child: Stack(
        children: [
          widget.child,
          if (_start > 0) strip(true, _start),
          if (_end > 0) strip(false, _end),
        ],
      ),
    );
  }
}
