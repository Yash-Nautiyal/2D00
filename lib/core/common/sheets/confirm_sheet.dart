import 'package:flutter/material.dart';
import 'package:task_app/core/core.dart';

/// Yes/no sheet for destructive actions (delete, log out). True only when
/// the red [action] button is pressed.
Future<bool> confirmSheet(
  BuildContext context, {
  required String title,
  required String message,
  required String action,
}) async =>
    await showAppSheet<bool>(
      context,
      title: title,
      child: Builder(
        builder: (context) {
          final c = context.colors;
          final style = FilledButton.styleFrom(
            minimumSize: const Size(0, 52),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
            ),
            textStyle: const TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w700,
            ),
          );
          return Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                message,
                style: TextStyle(fontSize: 15, height: 1.4, color: c.muted),
              ),
              const SizedBox(height: 20),
              Row(
                children: [
                  Expanded(
                    child: FilledButton(
                      onPressed: () => Navigator.pop(context, false),
                      style: style.copyWith(
                        backgroundColor: WidgetStatePropertyAll(c.surface),
                        foregroundColor: WidgetStatePropertyAll(c.ink),
                      ),
                      child: const Text('Cancel'),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: FilledButton(
                      onPressed: () => Navigator.pop(context, true),
                      style: style.copyWith(
                        backgroundColor: const WidgetStatePropertyAll(
                          AppPallete.errorDark,
                        ),
                        foregroundColor: const WidgetStatePropertyAll(
                          Colors.white,
                        ),
                      ),
                      child: Text(action),
                    ),
                  ),
                ],
              ),
            ],
          );
        },
      ),
    ) ??
    false;
