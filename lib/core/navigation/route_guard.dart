import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:task_app/core/navigation/app_routes.dart';

class PendingRouteDestination {
  final String routeName;
  final Object? arguments;

  const PendingRouteDestination({required this.routeName, this.arguments});
}

class RouteGuard {
  static PendingRouteDestination? _pending;

  static bool get isAuthenticated =>
      Supabase.instance.client.auth.currentSession != null;

  static bool isProtected(String? routeName) {
    return routeName == AppRoutes.layout;
  }

  static PendingRouteDestination? consumePendingDestination() {
    final destination = _pending;
    _pending = null;
    return destination;
  }

  static String guardOrRedirect({
    required String? routeName,
    required Object? arguments,
  }) {
    final resolvedName = routeName ?? AppRoutes.home;
    if (!isProtected(resolvedName)) return resolvedName;
    if (isAuthenticated) return resolvedName;

    _pending = PendingRouteDestination(
      routeName: resolvedName,
      arguments: arguments,
    );
    return AppRoutes.auth;
  }
}
