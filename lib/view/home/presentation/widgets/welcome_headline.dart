import 'package:flutter/material.dart';
import 'package:task_app/core/theme/app_typography.dart';

/// "Overthink it." gets struck through, then "Get it done." slides in.
class WelcomeHeadline extends StatefulWidget {
  const WelcomeHeadline({super.key});

  @override
  State<WelcomeHeadline> createState() => _WelcomeHeadlineState();
}

class _WelcomeHeadlineState extends State<WelcomeHeadline>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 2000),
  );

  late final _strike = CurvedAnimation(
    parent: _controller,
    curve: const Interval(0.15, 0.45, curve: Curves.easeInOutCubic),
  );
  late final _doIt = CurvedAnimation(
    parent: _controller,
    curve: const Interval(0.45, 0.75, curve: Curves.easeOutBack),
  );
  late final _subtitle = CurvedAnimation(
    parent: _controller,
    curve: const Interval(0.65, 1, curve: Curves.easeOut),
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_controller.isAnimating || _controller.isCompleted) return;
    if (MediaQuery.disableAnimationsOf(context)) {
      _controller.value = 1;
    } else {
      _controller.forward();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final primary = theme.colorScheme.primary;
    final headline = theme.textTheme.displayLarge?.copyWith(
      fontFamily: AppTypography.secondaryFont,
      fontSize: 52,
      height: 1.05,
      letterSpacing: -1,
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _Pill(theme: theme),
        const SizedBox(height: 20),
        AnimatedBuilder(
          animation: _strike,
          builder:
              (context, child) => CustomPaint(
                foregroundPainter: _StrikePainter(
                  progress: _strike.value,
                  color: primary,
                ),
                child: Text(
                  'Overthink it.',
                  style: headline?.copyWith(
                    color: Color.lerp(
                      headline.color,
                      theme.dividerColor.withValues(alpha: .6),
                      _strike.value,
                    ),
                  ),
                ),
              ),
        ),
        FadeTransition(
          opacity: _doIt,
          child: SlideTransition(
            position: Tween(
              begin: const Offset(0, .4),
              end: Offset.zero,
            ).animate(_doIt),
            child: Text(
              'Get it done.',
              style: headline?.copyWith(color: primary),
            ),
          ),
        ),
        const SizedBox(height: 16),
        FadeTransition(
          opacity: _subtitle,
          child: Text(
            '2DOO turns your day into a short list you can actually finish. '
            'Plan it, tick it off, watch your progress add up.',
            style: theme.textTheme.bodyLarge?.copyWith(
              color: theme.disabledColor,
              fontSize: 17,
            ),
          ),
        ),
      ],
    );
  }
}

class _Pill extends StatelessWidget {
  final ThemeData theme;
  const _Pill({required this.theme});

  @override
  Widget build(BuildContext context) {
    final primary = theme.colorScheme.primary;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: primary.withValues(alpha: .1),
        borderRadius: BorderRadius.circular(100),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.check_circle_rounded, size: 14, color: primary),
          const SizedBox(width: 6),
          Text(
            'FREE  ·  NO CLUTTER  ·  JUST DONE',
            style: theme.textTheme.bodySmall?.copyWith(
              color: primary,
              fontWeight: FontWeight.w800,
              letterSpacing: 1.1,
            ),
          ),
        ],
      ),
    );
  }
}

class _StrikePainter extends CustomPainter {
  final double progress;
  final Color color;
  const _StrikePainter({required this.progress, required this.color});

  @override
  void paint(Canvas canvas, Size size) {
    if (progress == 0) return;
    final y = size.height * .55;
    canvas.drawLine(
      Offset(0, y),
      Offset(size.width * progress, y),
      Paint()
        ..color = color
        ..strokeWidth = 6
        ..strokeCap = StrokeCap.round,
    );
  }

  @override
  bool shouldRepaint(_StrikePainter old) =>
      old.progress != progress || old.color != color;
}
