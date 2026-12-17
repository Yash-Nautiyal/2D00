import 'package:task_app/core/core.dart';
import 'package:task_app/view/layout/layout.dart';

/// Floating glass dock with the three tab icons and a dot that springs under
/// the picked one, plus the round add button beside it. Content scrolls
/// underneath and around it.
class AppNavBar extends StatelessWidget {
  final int index;
  final ValueChanged<int> onTap;
  final VoidCallback onAdd;

  const AppNavBar({
    super.key,
    required this.index,
    required this.onTap,
    required this.onAdd,
  });

  static const _tabs = [
    ('Today', AssetsHelper.calendarDuotoneSvg),
    ('Upcoming', AssetsHelper.calendarRangeDuotoneSvg),
    ('Browse', AssetsHelper.widgetDuotoneSvg),
  ];
  // Tabs and the + share one 64pt size so every target is equally easy to hit.
  static const _tab = 64.0, _inset = 6.0, _height = 64.0, _dot = 5.0;
  static const _quick = Duration(milliseconds: 280);

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final bg = Theme.of(context).scaffoldBackgroundColor;

    return SafeArea(
      top: false,
      minimum: const EdgeInsets.only(bottom: 12),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(22, 8, 22, 4),
        child: Row(
          children: [
            DecoratedBox(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(_height / 2),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(
                      alpha:
                          Theme.of(context).brightness == Brightness.dark
                              ? .4
                              : .1,
                    ),
                    blurRadius: 24,
                    offset: const Offset(0, 8),
                  ),
                ],
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(_height / 2),
                child: BackdropFilter(
                  filter: ImageFilter.blur(sigmaX: 20, sigmaY: 20),
                  child: Container(
                    height: _height,
                    // + 2 for the 1px border on each side.
                    width: _tab * _tabs.length + _inset * 2 + 2,
                    padding: const EdgeInsets.symmetric(horizontal: _inset),
                    decoration: BoxDecoration(
                      color: bg.withValues(alpha: .78),
                      borderRadius: BorderRadius.circular(_height / 2),
                      border: Border.all(color: c.line),
                    ),
                    child: Stack(
                      children: [
                        // Springs to the new tab with a slight overshoot.
                        AnimatedPositioned(
                          duration: const Duration(milliseconds: 420),
                          curve: Curves.easeOutBack,
                          left: _tab * index + (_tab - _dot) / 2,
                          bottom: 9,
                          child: Container(
                            width: _dot,
                            height: _dot,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: c.today,
                            ),
                          ),
                        ),
                        Row(
                          children: [
                            for (final (i, (label, icon)) in _tabs.indexed)
                              _Tab(
                                label: label,
                                icon: icon,
                                selected: i == index,
                                onTap: () {
                                  if (i == index) return;
                                  HapticFeedback.selectionClick();
                                  onTap(i);
                                },
                              ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
            // At least 32pt between the dock and + so a tab tap can't land on +.
            const Expanded(child: SizedBox(width: 32)),
            DecoratedBox(
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                boxShadow: [
                  BoxShadow(
                    color: c.accent.withValues(alpha: .35),
                    blurRadius: 16,
                    offset: const Offset(0, 6),
                  ),
                ],
              ),
              child: Material(
                color: c.accent,
                shape: const CircleBorder(),
                child: InkWell(
                  customBorder: const CircleBorder(),
                  onTap: () {
                    HapticFeedback.lightImpact();
                    onAdd();
                  },
                  child: const Tooltip(
                    message: 'Add a task',
                    child: SizedBox.square(
                      dimension: _height,
                      child: Icon(Icons.add, size: 28, color: Colors.white),
                    ),
                  ),
                ),
              ),
            ).animate().scale(
              delay: 250.ms,
              duration: 400.ms,
              curve: Curves.easeOutBack,
            ),
          ],
        ),
      ),
    );
  }
}

class _Tab extends StatelessWidget {
  final String label;
  final String icon;
  final bool selected;
  final VoidCallback onTap;

  const _Tab({
    required this.label,
    required this.icon,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Semantics(
      button: true,
      selected: selected,
      label: label,
      excludeSemantics: true,
      child: Tooltip(
        message: label,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: onTap,
          child: SizedBox(
            width: AppNavBar._tab,
            height: AppNavBar._height,
            child: Center(
              child: AnimatedScale(
                scale: selected ? 1.1 : 1,
                duration: AppNavBar._quick,
                curve: Curves.easeOutCubic,
                child: TweenAnimationBuilder<Color?>(
                  tween: ColorTween(end: selected ? c.today : c.muted),
                  duration: AppNavBar._quick,
                  builder:
                      (_, color, __) => AppSvgBuilder(
                        icon,
                        width: 27,
                        height: 27,
                        color: color,
                      ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
