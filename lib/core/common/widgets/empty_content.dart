import 'package:flutter/material.dart';
import 'package:task_app/core/core.dart';

class EmptyContent extends StatelessWidget {
  final String icon;
  final String? title;
  final String? description;
  const EmptyContent({
    super.key,
    required this.icon,
    this.title,
    this.description,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      alignment: Alignment.center,
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          AppSvgBuilder(icon),
          Text(
            title ?? '',
            style: theme.textTheme.labelLarge?.copyWith(
              color: AppPallete.grey500,
            ),
          ),
          Text(
            description ?? '',
            style: theme.textTheme.bodySmall?.copyWith(
              fontSize: 13,
              color: AppPallete.grey600,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}
