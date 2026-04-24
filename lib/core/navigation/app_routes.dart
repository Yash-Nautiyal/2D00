class AppRoutes {
  static const String root = '/';
  static const String home = '/home';
  static const String auth = '/auth';
  static const String signUp = '/auth/signup';
  static const String forgotPassword = '/auth/forgot-password';
  static const String confirmReset = '/auth/confirm-reset';
  static const String resetPassword = '/auth/reset-password';
  static const String layout = '/app';
  static const String unknown = '/unknown';
}

class LayoutRouteArgs {
  final int initialIndex;
  final String? highlightTaskId;

  const LayoutRouteArgs({this.initialIndex = 0, this.highlightTaskId});
}
