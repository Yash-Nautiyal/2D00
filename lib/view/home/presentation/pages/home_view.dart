import 'package:flutter/material.dart';
import 'package:task_app/core/core.dart';
import 'package:task_app/view/home/presentation/widgets/feature_bento.dart';
import 'package:task_app/view/home/presentation/widgets/try_it_card.dart';
import 'package:task_app/view/home/presentation/widgets/welcome_headline.dart';

class HomeView extends StatefulWidget {
  const HomeView({super.key});

  @override
  State<HomeView> createState() => _HomeViewState();
}

class _HomeViewState extends State<HomeView> {
  bool _scrolled = false;

  bool _onScroll(ScrollUpdateNotification n) {
    final scrolled = n.metrics.pixels > 0;
    if (scrolled != _scrolled) setState(() => _scrolled = scrolled);
    return false;
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final primary = theme.colorScheme.primary;
    final topInset = MediaQuery.paddingOf(context).top;

    return Scaffold(
      appBar: HomeAppBar(
        theme: theme,
        landingPage: true,
        scrolled: _scrolled,
        onPressed: () => Navigator.pushNamed(context, AppRoutes.auth),
      ),
      extendBodyBehindAppBar: true,
      body: Stack(
        children: [
          // Soft brand glow behind the headline; follows the theme preset.
          Positioned(
            top: -120,
            right: -140,
            child: Container(
              width: 380,
              height: 380,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: RadialGradient(
                  colors: [
                    primary.withValues(alpha: .22),
                    primary.withValues(alpha: 0),
                  ],
                ),
              ),
            ),
          ),
          NotificationListener<ScrollUpdateNotification>(
            onNotification: _onScroll,
            child: SingleChildScrollView(
              physics: const BouncingScrollPhysics(),
              padding: EdgeInsets.fromLTRB(20, topInset + 86, 20, 32),
              child: const Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  WelcomeHeadline(),
                  SizedBox(height: 32),
                  TryItCard(),
                  SizedBox(height: 48),
                  FeatureBento(),
                ],
              ),
            ),
          ),
        ],
      ),
      bottomNavigationBar: DecoratedBox(
        decoration: BoxDecoration(
          color: theme.scaffoldBackgroundColor,
          border: Border(top: BorderSide(color: theme.hoverColor)),
        ),
        child: SafeArea(
          top: false,
          minimum: const EdgeInsets.fromLTRB(20, 12, 20, 12),
          child: FilledButton.icon(
            onPressed: () => Navigator.pushNamed(context, AppRoutes.signUp),
            iconAlignment: IconAlignment.end,
            icon: const Icon(Icons.arrow_forward_rounded),
            label: const Text('Get started, it\'s free'),
            style: FilledButton.styleFrom(
              backgroundColor: primary,
              foregroundColor: Colors.white,
              minimumSize: const Size.fromHeight(56),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
              ),
              textStyle: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
