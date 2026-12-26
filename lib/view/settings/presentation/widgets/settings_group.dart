import 'package:task_app/view/settings/settings_section.dart';

/// A labelled card holding settings rows, with thin dividers between rows.
class SettingsGroup extends StatelessWidget {
  final String? label;
  final List<Widget> children;

  const SettingsGroup({super.key, this.label, required this.children});

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (label != null)
          Padding(
            padding: const EdgeInsets.only(left: 4, bottom: 8),
            child: Text(
              label!,
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w700,
                letterSpacing: .3,
                color: c.muted,
              ),
            ),
          ),
        Material(
          color: c.surface,
          borderRadius: BorderRadius.circular(20),
          clipBehavior: Clip.antiAlias,
          child: Column(
            children: [
              for (final (i, row) in children.indexed) ...[
                if (i > 0) Divider(height: 1, indent: 60, color: c.line),
                row,
              ],
            ],
          ),
        ),
      ],
    );
  }
}

/// Icon tile on the left, title (and optional subtitle), and a trailing
/// value or control.
class SettingsRow extends StatelessWidget {
  final IconData icon;
  final Color? iconColor;
  final String title;
  final String? subtitle;
  final Widget? trailing;
  final Color? titleColor;
  final VoidCallback? onTap;
  final bool chevron;

  const SettingsRow({
    super.key,
    required this.icon,
    required this.title,
    this.iconColor,
    this.subtitle,
    this.trailing,
    this.titleColor,
    this.onTap,
    this.chevron = true,
  });

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final tint = iconColor ?? c.today;
    return InkWell(
      onTap: onTap,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 60),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(14, 10, 14, 10),
          child: Row(
            children: [
              Container(
                width: 34,
                height: 34,
                decoration: BoxDecoration(
                  color: tint.withValues(alpha: .14),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(icon, size: 19, color: tint),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                        color: titleColor ?? c.ink,
                      ),
                    ),
                    if (subtitle != null)
                      Text(
                        subtitle!,
                        style: TextStyle(fontSize: 13, color: c.muted),
                      ),
                  ],
                ),
              ),
              if (trailing != null) trailing!,
              if (onTap != null && chevron) ...[
                const SizedBox(width: 4),
                Icon(Icons.chevron_right_rounded, color: c.muted),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

/// Muted value text shown at the end of a row ("1 hour", "Inter").
class RowValue extends StatelessWidget {
  final String text;

  const RowValue(this.text, {super.key});

  @override
  Widget build(BuildContext context) =>
      Text(text, style: TextStyle(fontSize: 15, color: context.colors.muted));
}
