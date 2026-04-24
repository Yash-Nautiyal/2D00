import 'package:flutter/material.dart';
import 'package:task_app/core/navigation/app_routes.dart';
import 'package:task_app/core/navigation/route_guard.dart';

class NavigationService {
  static final GlobalKey<NavigatorState> navigatorKey =
      GlobalKey<NavigatorState>();

  static NavigatorState? get _nav => navigatorKey.currentState;

  static void navigatePostAuthSuccess([BuildContext? context]) {
    final pending = RouteGuard.consumePendingDestination();
    final destination = pending?.routeName ?? AppRoutes.layout;
    final args = pending?.arguments;

    _nav?.pushNamedAndRemoveUntil(
      destination,
      (route) => false,
      arguments: args,
    );
  }

  static void navigateToPublicHomeAndClearStack([BuildContext? context]) {
    _nav?.pushNamedAndRemoveUntil(AppRoutes.home, (route) => false);
  }
}
