import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:task_app/core/navigation/app_routes.dart';
import 'package:task_app/core/navigation/route_guard.dart';
import 'package:task_app/view/auth/presentation/bloc/auth_bloc.dart';
import 'package:task_app/view/auth/presentation/pages/auth_view.dart';
import 'package:task_app/view/auth/presentation/widgets/confirm_page.dart';
import 'package:task_app/view/auth/presentation/widgets/forgot_password.dart';
import 'package:task_app/view/auth/presentation/widgets/reset_password_page.dart';
import 'package:task_app/view/auth/presentation/widgets/signup_page.dart';
import 'package:task_app/view/home/presentation/pages/home_view.dart';
import 'package:task_app/view/layout/presentation/pages/layout.dart';

class AppRouter {
  static Route<dynamic> onGenerateRoute(RouteSettings settings) {
    final requestedName = settings.name ?? AppRoutes.home;
    final guardedName = RouteGuard.guardOrRedirect(
      routeName: requestedName,
      arguments: settings.arguments,
    );

    switch (guardedName) {
      case AppRoutes.root:
        return MaterialPageRoute(
          settings: settings,
          builder: (_) => const _RootGate(),
        );
      case AppRoutes.home:
        return MaterialPageRoute(
          settings: settings,
          builder: (_) => const HomeView(),
        );
      case AppRoutes.auth:
        return MaterialPageRoute(
          settings: settings,
          builder: (_) => const AuthView(),
        );
      case AppRoutes.signUp:
        return MaterialPageRoute(
          settings: settings,
          builder: (_) => const SignupPage(),
        );
      case AppRoutes.forgotPassword:
        return MaterialPageRoute(
          settings: settings,
          builder: (_) => const ForgotPassword(),
        );
      case AppRoutes.confirmReset:
        return MaterialPageRoute(
          settings: settings,
          builder: (_) => const ConfirmPage(),
        );
      case AppRoutes.resetPassword:
        return MaterialPageRoute(
          settings: settings,
          builder: (_) => const ResetPasswordPage(),
        );
      case AppRoutes.layout:
        final args =
            settings.arguments is LayoutRouteArgs
                ? settings.arguments as LayoutRouteArgs
                : const LayoutRouteArgs();
        return MaterialPageRoute(
          settings: settings,
          builder:
              (_) => Layout(
                initialIndex: args.initialIndex,
                initialHighlightTaskId: args.highlightTaskId,
              ),
        );
      default:
        return MaterialPageRoute(
          settings: settings,
          builder: (_) => const _UnknownRoutePage(),
        );
    }
  }
}

class _RootGate extends StatelessWidget {
  const _RootGate();

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<AuthBloc, AuthState>(
      builder: (context, state) {
        if (state is Authenticated) {
          return const Layout();
        }
        if (state is Unauthenticated) {
          return const HomeView();
        }
        return const Scaffold(body: Center(child: CircularProgressIndicator()));
      },
    );
  }
}

class _UnknownRoutePage extends StatelessWidget {
  const _UnknownRoutePage();

  @override
  Widget build(BuildContext context) {
    return const Scaffold(body: Center(child: Text('Route not found')));
  }
}
