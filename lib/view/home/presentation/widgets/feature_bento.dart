import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:task_app/core/core.dart';

class FeatureBento extends StatelessWidget {
  const FeatureBento({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'WHAT YOU GET',
          style: theme.textTheme.bodySmall?.copyWith(
            color: theme.colorScheme.primary,
            fontWeight: FontWeight.w800,
            letterSpacing: 1.5,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          'Small app. Big days.',
          style: theme.textTheme.displayMedium?.copyWith(
            fontFamily: AppTypography.secondaryFont,
            height: 1.1,
          ),
        ),
        const SizedBox(height: 20),
        SizedBox(
          height: 210,
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(
                child: _Tile(
                  theme: theme,
                  visual: _OverdueAlert(theme: theme),
                  title: 'Never miss a deadline',
                  body: 'Get alerted the moment a task slips.',
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _Tile(
                  theme: theme,
                  visual: _InsightBars(theme: theme),
                  title: 'See your progress',
                  body: 'Charts and a calendar of what you finished.',
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        _Tile(
          theme: theme,
          visual: const _Buckets(),
          title: 'Sorted by when, not by chaos',
          body:
              'Every task lands in Today, Tomorrow, This Week or This Month '
              'based on its due date.',
        ),
        const SizedBox(height: 12),
        _Tile(
          theme: theme,
          visual: const _ThemePicker(),
          title: 'Make it yours',
          body:
              'Six color presets, dark mode and four fonts. '
              'Tap one: this screen changes too.',
        ),
      ],
    );
  }
}

class _Tile extends StatelessWidget {
  final ThemeData theme;
  final Widget visual;
  final String title;
  final String body;

  const _Tile({
    required this.theme,
    required this.visual,
    required this.title,
    required this.body,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: theme.cardColor,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: theme.hoverColor),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          visual,
          const SizedBox(height: 16),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: theme.textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w800,
                  height: 1.2,
                ),
              ),
              const SizedBox(height: 4),
              Text(body, style: theme.textTheme.bodySmall),
            ],
          ),
        ],
      ),
    );
  }
}

class _OverdueAlert extends StatefulWidget {
  final ThemeData theme;
  const _OverdueAlert({required this.theme});

  @override
  State<_OverdueAlert> createState() => _OverdueAlertState();
}

class _OverdueAlertState extends State<_OverdueAlert>
    with SingleTickerProviderStateMixin {
  late final AnimationController _pulse = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 900),
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!MediaQuery.disableAnimationsOf(context) && !_pulse.isAnimating) {
      _pulse.repeat(reverse: true);
    }
  }

  @override
  void dispose() {
    _pulse.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = widget.theme;
    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: AppPallete.errorMain.withValues(alpha: .1),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              FadeTransition(
                opacity: Tween(begin: .3, end: 1.0).animate(_pulse),
                child: const CircleAvatar(
                  radius: 4,
                  backgroundColor: AppPallete.errorMain,
                ),
              ),
              const SizedBox(width: 6),
              Text(
                'Overdue',
                style: theme.textTheme.bodySmall?.copyWith(
                  color: AppPallete.errorMain,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ],
          ),
          const SizedBox(height: 2),
          Text(
            'Send invoice',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: theme.textTheme.bodyMedium?.copyWith(
              color: theme.textTheme.bodyLarge?.color,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}

class _InsightBars extends StatelessWidget {
  final ThemeData theme;
  const _InsightBars({required this.theme});

  static const _heights = [.35, .6, .45, .8, .55, .9, .7];

  @override
  Widget build(BuildContext context) {
    final primary = theme.colorScheme.primary;
    return SizedBox(
      height: 60,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          for (var i = 0; i < _heights.length; i++) ...[
            if (i > 0) const SizedBox(width: 5),
            Expanded(
              child: TweenAnimationBuilder<double>(
                tween: Tween(begin: 0, end: _heights[i]),
                duration: Duration(milliseconds: 500 + i * 90),
                curve: Curves.easeOutCubic,
                builder:
                    (context, h, _) => FractionallySizedBox(
                      heightFactor: h,
                      alignment: Alignment.bottomCenter,
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          color:
                              i == _heights.length - 1
                                  ? primary
                                  : primary.withValues(alpha: .25),
                          borderRadius: BorderRadius.circular(4),
                        ),
                      ),
                    ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _Buckets extends StatefulWidget {
  const _Buckets();

  @override
  State<_Buckets> createState() => _BucketsState();
}

class _BucketsState extends State<_Buckets> {
  static const _labels = ['Today', 'Tomorrow', 'This Week', 'This Month'];
  int _selected = 0;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final primary = theme.colorScheme.primary;

    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        for (var i = 0; i < _labels.length; i++)
          GestureDetector(
            onTap: () => setState(() => _selected = i),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
              decoration: BoxDecoration(
                color: i == _selected ? primary : Colors.transparent,
                borderRadius: BorderRadius.circular(100),
                border: Border.all(
                  color: i == _selected ? primary : theme.hoverColor,
                ),
              ),
              child: Text(
                _labels[i],
                style: theme.textTheme.bodyMedium?.copyWith(
                  fontWeight: FontWeight.w700,
                  color:
                      i == _selected
                          ? Colors.white
                          : theme.textTheme.bodyLarge?.color,
                ),
              ),
            ),
          ),
      ],
    );
  }
}

class _ThemePicker extends StatelessWidget {
  const _ThemePicker();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final state = context.watch<ThemeBloc>().state;
    final isDark = state.brightness == Brightness.dark;

    return Row(
      children: [
        for (final entry in AppPallete.primaryPresets.entries)
          Padding(
            padding: const EdgeInsets.only(right: 8),
            child: Semantics(
              button: true,
              selected: entry.key == state.preset,
              label: '${entry.key.name} theme',
              child: GestureDetector(
                onTap:
                    () => context.read<ThemeBloc>().add(
                      ChangePresetEvent(entry.key),
                    ),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  width: 32,
                  height: 32,
                  padding: const EdgeInsets.all(3),
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(
                      color:
                          entry.key == state.preset
                              ? entry.value['Main'] as Color
                              : Colors.transparent,
                      width: 2,
                    ),
                  ),
                  child: CircleAvatar(
                    backgroundColor: entry.value['Main'] as Color,
                  ),
                ),
              ),
            ),
          ),
        const Spacer(),
        IconButton.outlined(
          tooltip: isDark ? 'Light mode' : 'Dark mode',
          onPressed:
              () => context.read<ThemeBloc>().add(ToggleBrightnessEvent()),
          icon: Icon(
            isDark ? Icons.light_mode_rounded : Icons.dark_mode_rounded,
            color: theme.textTheme.bodyLarge?.color,
          ),
        ),
      ],
    );
  }
}
