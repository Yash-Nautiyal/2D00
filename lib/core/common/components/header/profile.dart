import 'package:flutter/material.dart';
import 'package:task_app/core/common/components/dialog/slide_dialog.dart';
import 'package:task_app/core/navigation/navigation_service.dart';
import 'package:task_app/core/theme/app_pallete.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:task_app/core/common/notification/fcm_service.dart';
import 'package:task_app/view/auth/presentation/bloc/auth_bloc.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

class ProfileDialog extends StatelessWidget {
  final ThemeData theme;

  const ProfileDialog({super.key, required this.theme});

  @override
  Widget build(BuildContext context) {
    final authState = context.watch<AuthBloc>().state;

    String name = '';
    String email = '';

    if (authState is Authenticated) {
      // print(authState.user);
      name = authState.user.userMetadata?['display_name'] ?? '';
      email = authState.user.email ?? '';
    }

    return SlideDialog(
      theme: theme,
      title: "Profile",
      isProfile: true,
      onDeleteAccount: () async {
        try {
          await FCMService.instance.removeCurrentTokenMapping();
        } catch (_) {}

        final response = await Supabase.instance.client.functions.invoke(
          'delete_user_account',
        );

        if (response.status != 200) {
          final payload = response.data;
          final message =
              payload is Map<String, dynamic> && payload['error'] != null
                  ? payload['error'].toString()
                  : 'Failed to delete account';
          throw Exception(message);
        }

        // User may already be gone on backend; clear local session only.
        await Supabase.instance.client.auth.signOut(scope: SignOutScope.local);
      },
      onDeleteSuccess:
          () => NavigationService.navigateToPublicHomeAndClearStack(context),
      child: Column(
        children: [
          const SizedBox(height: 60),
          Stack(
            alignment: Alignment.center,
            children: [
              Container(
                width: 100,
                height: 100,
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
                  ),
                ),
              ),
              CircleAvatar(
                radius: 47,
                child: Text(
                  name != "" ? name[0] : "P",
                  style: theme.textTheme.displaySmall?.copyWith(
                    color: theme.primaryColor,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),
          Text(name, style: theme.textTheme.titleLarge),
          const SizedBox(height: 8),
          Text(
            email,
            style: theme.textTheme.bodyMedium?.copyWith(
              fontWeight: FontWeight.w700,
            ),
          ),
          const Spacer(),
          Padding(
            padding: const EdgeInsets.all(20.0),
            child: ElevatedButton(
              onPressed: () {
                context.read<AuthBloc>().add(AuthSignOutRequested());
                NavigationService.navigateToPublicHomeAndClearStack(context);
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: AppPallete.errorLight.withValues(alpha: 0.8),
                foregroundColor: AppPallete.errorLight,
                minimumSize: const Size.fromHeight(50),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              child: Text(
                'Logout',
                style: theme.textTheme.labelLarge?.copyWith(
                  color: AppPallete.errorDarker,
                  fontWeight: FontWeight.w800,
                  fontSize: 16,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
