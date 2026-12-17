import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:task_app/core/core.dart';

class HomeAppBar extends StatefulWidget implements PreferredSizeWidget {
  final ThemeData theme;
  final bool signinPage;
  final bool dashboardPage;
  final bool landingPage;
  // false keeps the bar transparent (no blur) until content scrolls under it.
  final bool scrolled;
  final Function? onPressed;
  final int currentIndex;
  final Function(int, String?)? onPageChanged;
  const HomeAppBar({
    super.key,
    required this.theme,
    this.signinPage = false,
    this.dashboardPage = false,
    this.landingPage = false,
    this.scrolled = true,
    this.onPressed,
    this.currentIndex = 0,
    this.onPageChanged,
  });

  @override
  State<HomeAppBar> createState() => _HomeAppBarState();

  @override
  Size get preferredSize => const Size.fromHeight(kToolbarHeight);
}

class _HomeAppBarState extends State<HomeAppBar> with TickerProviderStateMixin {
  late final AnimationController _controller;

  final Tween<double> turnsTween = Tween<double>(begin: 0, end: 1);

  @override
  void initState() {
    _controller = AnimationController(
      duration: const Duration(seconds: 5),
      vsync: this,
    )..repeat();
    super.initState();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AppBar(
      leadingWidth: widget.landingPage || widget.dashboardPage ? 90 : null,
      leading:
          widget.signinPage
              ? IconButton(
                icon: Icon(
                  Icons.arrow_back,
                  color: widget.theme.iconTheme.color,
                ),
                onPressed: () {
                  Navigator.pop(context);
                },
              )
              : Padding(
                padding: const EdgeInsets.only(left: 20, top: 10),
                child: Image.asset('assets/logo/2doo logo.png'),
              ),
      titleSpacing: 0,
      elevation: 0,
      toolbarHeight: 70,
      flexibleSpace: AnimatedOpacity(
        opacity: widget.scrolled ? 1 : 0,
        duration: const Duration(milliseconds: 200),
        child: ClipRect(
          child: BackdropFilter(
            filter: ImageFilter.blur(sigmaX: 7, sigmaY: 7),
            child: Container(
              decoration: BoxDecoration(
                color: widget.theme.scaffoldBackgroundColor.withOpacity(0.9),
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    widget.theme.scaffoldBackgroundColor.withOpacity(.9),
                    widget.theme.scaffoldBackgroundColor.withOpacity(.4),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
      actionsPadding: const EdgeInsets.only(right: 8),
      actions: [
        if (widget.dashboardPage) ...[
          IconButton(
            onPressed: () => widget.onPageChanged?.call(0, null),
            icon: AppSvgBuilder(
              AssetsHelper.homeNavSvg,
              color:
                  widget.currentIndex == 0
                      ? widget.theme.colorScheme.primaryContainer
                      : widget.theme.disabledColor,
              width: 24,
              height: 24,
            ),
          ),
          IconButton(
            onPressed: () => widget.onPageChanged?.call(1, null),
            icon: AppSvgBuilder(
              AssetsHelper.listDuotoneSvg,
              color:
                  widget.currentIndex == 1
                      ? widget.theme.colorScheme.primaryContainer
                      : widget.theme.disabledColor,
              width: 24,
              height: 24,
            ),
          ),

          // CustomBagde(
          //   theme: widget.theme,
          //   label: "1",
          //   child: IconButton(
          //     onPressed: () {},
          //     icon: SvgPicture.asset(
          //       'assets/icons/ic-bell.svg',
          //       color: widget.theme.disabledColor,
          //       width: 24,
          //       height: 24,
          //     ),
          //   ),
          // ),
        ],

        // Landing page has its own theme picker tile.
        if (!widget.landingPage)
          IconButton(
            icon: RotationTransition(
              turns: turnsTween.animate(_controller),
              child: AppSvgBuilder(
                AssetsHelper.settingsDuotoneSvg,
                color: widget.theme.disabledColor,
                width: 24,
                height: 24,
              ),
            ),
            onPressed: () {
              Navigator.of(context).push(
                PageRouteBuilder(
                  opaque: false,
                  barrierColor: Colors.black38,
                  pageBuilder: (context, _, __) => SettingsDialog(),
                ),
              );
            },
          ),
        if (widget.dashboardPage)
          GestureDetector(
            onTap: () {
              Navigator.of(context).push(
                PageRouteBuilder(
                  opaque: false,
                  barrierColor: Colors.black38,
                  pageBuilder:
                      (context, _, __) => ProfileDialog(theme: widget.theme),
                ),
              );
            },
            child: AnimatedBuilder(
              animation: _controller,
              builder:
                  (context, child) => Container(
                    width: 34,
                    height: 34,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      gradient: SweepGradient(
                        center: Alignment.center,
                        startAngle: 0.0,
                        endAngle: 6.28319,
                        colors: const [
                          Colors.blue,
                          Colors.purple,
                          Colors.red,
                          Colors.orange,
                          Colors.yellow,
                          Colors.blue,
                        ],
                        stops: const [0.0, 0.2, 0.4, 0.6, 0.8, 1.0],
                        transform: GradientRotation(
                          _controller.value * 6.28319,
                        ),
                      ),
                    ),
                    child: Padding(
                      padding: const EdgeInsets.all(2),
                      child: CircleAvatar(
                        backgroundColor: widget.theme.scaffoldBackgroundColor,
                        child: CircleAvatar(
                          radius: 14,
                          child: Text(
                            userInitials(
                              Supabase.instance.client.auth.currentUser,
                            ),
                            style: widget.theme.textTheme.bodySmall?.copyWith(
                              fontWeight: FontWeight.w700,
                              color: widget.theme.primaryColor,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
            ),
          ),
        if (widget.landingPage)
          Padding(
            padding: const EdgeInsets.only(right: 10.0),
            child: TextButton(
              onPressed: () => widget.onPressed?.call(),
              child: Text(
                'Sign In',
                style: widget.theme.textTheme.bodyLarge?.copyWith(fontSize: 15),
              ),
            ),
          ),
      ],
    );
  }
}
