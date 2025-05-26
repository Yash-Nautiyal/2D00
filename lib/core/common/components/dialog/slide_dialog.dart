import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:task_app/core/theme/app_pallete.dart';

class SlideDialog extends StatefulWidget {
  final ThemeData theme;
  final Widget child;
  final String title;
  final VoidCallback? onRefresh;

  const SlideDialog({
    super.key,
    required this.theme,
    required this.child,
    required this.title,
    this.onRefresh,
  });

  @override
  State<SlideDialog> createState() => _SlideDialogState();
}

class _SlideDialogState extends State<SlideDialog>
    with SingleTickerProviderStateMixin {
  late AnimationController _animationController;
  late Animation<Offset> _slideAnimation;

  @override
  void initState() {
    super.initState();
    _animationController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 200),
    );

    _slideAnimation = Tween<Offset>(
      begin: const Offset(1.0, 0.0),
      end: Offset.zero,
    ).animate(
      CurvedAnimation(parent: _animationController, curve: Curves.easeOut),
    );

    _animationController.forward();
  }

  @override
  void dispose() {
    _animationController.dispose();
    super.dispose();
  }

  Future<void> _closeDialog() async {
    await _animationController.reverse();
    if (mounted) {
      Navigator.of(context).pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Material(
      type: MaterialType.transparency,
      child: WillPopScope(
        onWillPop: () async {
          await _closeDialog();
          return false;
        },
        child: Stack(
          children: [
            GestureDetector(
              onTap: _closeDialog,
              child: Container(
                width: MediaQuery.of(context).size.width,
                height: MediaQuery.of(context).size.height,
                color: Colors.transparent,
              ),
            ),
            Positioned(
              right: 0,
              child: SlideTransition(
                position: _slideAnimation,
                child: SizedBox(
                  width: MediaQuery.of(context).size.width * 0.85,
                  height: MediaQuery.of(context).size.height,
                  child: ClipRRect(
                    child: BackdropFilter(
                      filter: ImageFilter.blur(sigmaX: 5, sigmaY: 5),
                      child: Container(
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                            colors: [
                              widget.theme.brightness == Brightness.dark
                                  ? AppPallete.grey900.withOpacity(0.95)
                                  : AppPallete.grey200.withOpacity(0.95),

                              widget.theme.brightness == Brightness.dark
                                  ? AppPallete.grey900.withOpacity(0.75)
                                  : AppPallete.grey200.withOpacity(0.75),

                              widget.theme.brightness == Brightness.dark
                                  ? AppPallete.grey900.withOpacity(0.35)
                                  : AppPallete.grey200.withOpacity(0.35),
                            ],
                          ),
                        ),
                        child: SafeArea(
                          child: Padding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 20.0,
                            ).copyWith(top: 10, bottom: 10),
                            child: Column(
                              children: [
                                Row(
                                  children: [
                                    Text(
                                      widget.title,
                                      style: widget.theme.textTheme.titleLarge,
                                    ),
                                    const Spacer(),
                                    if (widget.onRefresh != null)
                                      IconButton(
                                        onPressed: widget.onRefresh,
                                        icon: Icon(
                                          Icons.refresh,
                                          color: widget.theme.disabledColor,
                                        ),
                                      ),
                                    IconButton(
                                      onPressed: _closeDialog,
                                      icon: Icon(
                                        Icons.close,
                                        color: widget.theme.disabledColor,
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 20),
                                Expanded(child: widget.child),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
