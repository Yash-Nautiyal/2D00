import 'package:task_app/view/settings/settings_section.dart';

/// Opens Settings as a full page (iOS slide, swipe back to close).
Future<void> openSettings(BuildContext context, {required User? user}) =>
    Navigator.of(
      context,
    ).push(MaterialPageRoute(builder: (_) => SettingsPage(user: user)));

class SettingsPage extends StatelessWidget {
  final User? user;

  const SettingsPage({super.key, required this.user});

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final theme = context.watch<ThemeBloc>().state;
    final prefs = context.watch<SettingsCubit>().state;
    final themeBloc = context.read<ThemeBloc>();
    final settings = context.read<SettingsCubit>();
    final bottom = MediaQuery.paddingOf(context).bottom;

    Future<void> logOut() async {
      final yes = await confirmSheet(
        context,
        title: 'Log out?',
        message: 'You’ll need to sign in again to see your tasks.',
        action: 'Log out',
      );
      if (!yes || !context.mounted) return;
      context.read<AuthBloc>().add(AuthSignOutRequested());
      NavigationService.navigateToPublicHomeAndClearStack(context);
    }

    final sections = [
      // Profile
      SettingsGroup(
        children: [
          Padding(
            padding: const EdgeInsets.all(14),
            child: Row(
              children: [
                CircleAvatar(
                  radius: 26,
                  backgroundColor: c.todayBg,
                  child: Text(
                    userInitials(user),
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w700,
                      color: c.today,
                    ),
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        userName(user),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w700,
                          color: c.ink,
                        ),
                      ),
                      if (user?.email != null)
                        Text(
                          user!.email!,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(fontSize: 14, color: c.muted),
                        ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
      SettingsGroup(
        label: 'APPEARANCE',
        children: [
          ThemeCards(
            value: theme.mode,
            onChanged: (m) => themeBloc.add(ChangeThemeModeEvent(m)),
          ),
          SettingsRow(
            icon: Icons.palette_outlined,
            title: 'Accent colour',
            trailing: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                RowValue(accentName(theme.preset)),
                const SizedBox(width: 8),
                CircleAvatar(
                  radius: 8,
                  backgroundColor: accentColor(theme.preset),
                ),
              ],
            ),
            onTap: () async {
              final p = await pickAccent(context, theme.preset);
              if (p != null) themeBloc.add(ChangePresetEvent(p));
            },
          ),
          SettingsRow(
            icon: Icons.text_fields_rounded,
            title: 'Font',
            trailing: RowValue(AppTypography.fontMap[theme.font]!),
            onTap: () async {
              final f = await pickFont(context, theme.font);
              if (f != null) themeBloc.add(ChangeFontEvent(f));
            },
          ),
        ],
      ),
      SettingsGroup(
        label: 'TASKS',
        children: [
          SettingsRow(
            icon: Icons.alarm_rounded,
            title: 'Default reminder',
            trailing: RowValue(
              prefs.reminder == 'None' || prefs.reminder == 'At due'
                  ? prefs.reminder
                  : '${prefs.reminder} before',
            ),
            onTap: () async {
              final r = await pickReminder(context, prefs.reminder);
              if (r != null) settings.setReminder(r);
            },
          ),
        ],
      ),
      SettingsGroup(
        label: 'NOTIFICATIONS',
        children: [
          SettingsRow(
            icon: Icons.notifications_none_rounded,
            title: 'Notifications',
            subtitle: 'Reminders for your tasks',
            trailing: Switch.adaptive(
              value: prefs.notifications,
              activeTrackColor: c.accent,
              onChanged: settings.setNotifications,
            ),
          ),
          AnimatedOpacity(
            duration: const Duration(milliseconds: 220),
            opacity: prefs.notifications ? 1 : .45,
            child: SettingsRow(
              icon: Icons.wb_sunny_outlined,
              title: 'Daily summary',
              subtitle: 'Your day at a glance, every morning at 8',
              trailing: Switch.adaptive(
                value: prefs.notifications && prefs.dailySummary,
                activeTrackColor: c.accent,
                onChanged:
                    prefs.notifications ? settings.setDailySummary : null,
              ),
            ),
          ),
        ],
      ),
      SettingsGroup(
        children: [
          SettingsRow(
            icon: Icons.logout_rounded,
            iconColor: c.overdue,
            title: 'Log out',
            titleColor: c.overdue,
            chevron: false,
            onTap: logOut,
          ),
        ],
      ),
    ];

    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(8, 4, 22, 0),
              child: Row(
                children: [
                  IconButton(
                    onPressed: () => Navigator.pop(context),
                    tooltip: 'Back',
                    icon: Icon(Icons.arrow_back_ios_new_rounded, color: c.ink),
                  ),
                  const SizedBox(width: 4),
                  Text('Settings', style: AppTypography.title(30, c.ink)),
                ],
              ),
            ),
            Expanded(
              child: EdgeFade(
                child: ListView.separated(
                  physics: const BouncingScrollPhysics(),
                  padding: EdgeInsets.fromLTRB(22, 16, 22, 32 + bottom),
                  itemCount: sections.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 24),
                  itemBuilder:
                      (_, i) => sections[i]
                          .animate()
                          .fadeIn(
                            delay: (40 * i).ms,
                            duration: 400.ms,
                            curve: Curves.easeOutCubic,
                          )
                          .slideY(
                            begin: .04,
                            duration: 500.ms,
                            curve: Curves.easeOutQuart,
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
