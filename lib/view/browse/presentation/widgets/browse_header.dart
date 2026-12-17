import 'package:task_app/view/browse/browse.dart';

/// Fixed top of Browse: title and the always-visible search field, with a
/// Cancel button while searching. Turns frosted ([t] 0 → 1) on scroll.
class BrowseHeader extends StatelessWidget {
  final double t;
  final TextEditingController controller;
  final FocusNode focus;
  final bool searching;
  final ValueChanged<String> onSubmit;
  final VoidCallback onCancel;

  const BrowseHeader({
    super.key,
    required this.t,
    required this.controller,
    required this.focus,
    required this.searching,
    required this.onSubmit,
    required this.onCancel,
  });

  /// Height below the status bar.
  static const height = 120.0;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return FrostedBar(
      t: t,
      padding: EdgeInsets.only(top: MediaQuery.paddingOf(context).top),
      child: SizedBox(
        height: height,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(22, 10, 22, 14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Browse', style: AppTypography.title(30, c.ink)),
              const Spacer(),
              Row(
                children: [
                  Expanded(
                    child: Container(
                      height: 44,
                      decoration: BoxDecoration(
                        color: c.surface,
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: TextField(
                        controller: controller,
                        focusNode: focus,
                        textInputAction: TextInputAction.search,
                        autocorrect: false,
                        onSubmitted: onSubmit,
                        style: TextStyle(fontSize: 16, color: c.ink),
                        cursorColor: c.accent,
                        decoration: InputDecoration(
                          hintText: 'Search tasks, notes, #tags',
                          hintStyle: TextStyle(color: c.muted),
                          border: InputBorder.none,
                          enabledBorder: InputBorder.none,
                          focusedBorder: InputBorder.none,
                          filled: false,
                          isDense: true,
                          contentPadding: const EdgeInsets.symmetric(
                            vertical: 12,
                          ),
                          prefixIcon: Icon(
                            Icons.search_rounded,
                            color: c.muted,
                          ),
                          suffixIcon:
                              controller.text.isEmpty
                                  ? null
                                  : IconButton(
                                    tooltip: 'Clear',
                                    onPressed: controller.clear,
                                    icon: Icon(
                                      Icons.cancel_rounded,
                                      size: 18,
                                      color: c.muted,
                                    ),
                                  ),
                        ),
                      ),
                    ),
                  ),
                  AnimatedSize(
                    duration: const Duration(milliseconds: 240),
                    curve: Curves.easeOutCubic,
                    child:
                        searching
                            ? TextButton(
                              onPressed: onCancel,
                              style: TextButton.styleFrom(
                                foregroundColor: c.accent,
                                side: BorderSide.none,
                                padding: const EdgeInsets.only(left: 12),
                              ),
                              child: const Text(
                                'Cancel',
                                style: TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            )
                            : const SizedBox.shrink(),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
