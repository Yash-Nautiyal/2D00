import 'dart:async';

import 'package:app_links/app_links.dart';
import 'package:firebase_crashlytics/firebase_crashlytics.dart';
import 'package:firebase_analytics/firebase_analytics.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart' show timeDilation;
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_native_splash/flutter_native_splash.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:task_app/core/core.dart';
import 'package:task_app/view/auth/presentation/bloc/auth_bloc.dart'
    as auth_bloc;
import 'package:firebase_core/firebase_core.dart';
import 'firebase_options.dart';

const _supabaseUrl = String.fromEnvironment('SUPABASE_URL');
const _supabaseAnonKey = String.fromEnvironment('SUPABASE_ANON_KEY');

void main() {
  runZonedGuarded(
    () async {
      WidgetsBinding widgetsBinding = WidgetsFlutterBinding.ensureInitialized();
      // `--dart-define=SLOW_ANIMATIONS=5` plays every animation 5x slower, to
      // check them frame by frame. Debug builds only.
      if (kDebugMode) {
        timeDilation =
            const int.fromEnvironment(
              'SLOW_ANIMATIONS',
              defaultValue: 1,
            ).toDouble();
      }
      await SystemChrome.setPreferredOrientations([
        DeviceOrientation.portraitUp,
        DeviceOrientation.portraitDown,
      ]);
      FlutterNativeSplash.preserve(widgetsBinding: widgetsBinding);

      await Firebase.initializeApp(
        options: DefaultFirebaseOptions.currentPlatform,
      );
      await FirebaseCrashlytics.instance.setCrashlyticsCollectionEnabled(
        !kDebugMode,
      );
      await FirebaseAnalytics.instance.setAnalyticsCollectionEnabled(true);
      FlutterError.onError =
          FirebaseCrashlytics.instance.recordFlutterFatalError;
      PlatformDispatcher.instance.onError = (error, stack) {
        FirebaseCrashlytics.instance.recordError(error, stack, fatal: true);
        return true;
      };

      final themeBloc = await ThemeBloc.create();
      final settings = await SettingsCubit.create();
      if (_supabaseUrl.isEmpty || _supabaseAnonKey.isEmpty) {
        throw Exception(
          'Missing SUPABASE_URL/SUPABASE_ANON_KEY. '
          'Pass them via --dart-define or --dart-define-from-file.',
        );
      }
      await Supabase.initialize(url: _supabaseUrl, anonKey: _supabaseAnonKey);

      await FCMService.instance.init();

      FlutterNativeSplash.remove();
      runApp(
        MultiBlocProvider(
          providers: [
            BlocProvider<auth_bloc.AuthBloc>(
              create: (_) => auth_bloc.AuthBloc(),
            ),
            BlocProvider.value(value: themeBloc),
            BlocProvider.value(value: settings),
          ],
          child: MyApp(),
        ),
      );
    },
    (error, stack) {
      FirebaseCrashlytics.instance.recordError(error, stack, fatal: true);
    },
  );
}

class MyApp extends StatefulWidget {
  const MyApp({super.key});

  @override
  State<MyApp> createState() => _MyAppState();
}

class _MyAppState extends State<MyApp> {
  final AppLinks _appLinks = AppLinks();
  StreamSubscription<Uri>? _linkSubscription;
  bool _isHandlingRecoveryLink = false;

  @override
  void initState() {
    super.initState();
    _setupDeepLinks();
  }

  Future<void> _setupDeepLinks() async {
    try {
      final initialUri = await _appLinks.getInitialLink();
      if (initialUri != null) {
        await _handleIncomingLink(initialUri);
      }
    } catch (e, stack) {
      FirebaseCrashlytics.instance.recordError(
        e,
        stack,
        reason: 'Failed reading initial app link',
      );
    }

    _linkSubscription = _appLinks.uriLinkStream.listen(
      (uri) => _handleIncomingLink(uri),
      onError: (Object error, StackTrace stack) {
        FirebaseCrashlytics.instance.recordError(
          error,
          stack,
          reason: 'Failed reading app link stream',
        );
      },
    );
  }

  Map<String, String> _fragmentParams(String fragment) {
    if (fragment.isEmpty) return {};
    return Uri.splitQueryString(fragment);
  }

  Future<void> _handleIncomingLink(Uri uri) async {
    if (_isHandlingRecoveryLink) return;

    final params = <String, String>{
      ...uri.queryParameters,
      ..._fragmentParams(uri.fragment),
    };

    if (params['type'] != 'recovery' && uri.host != 'reset-password') return;

    _isHandlingRecoveryLink = true;
    try {
      final auth = Supabase.instance.client.auth;
      final code = params['code'];
      if (code != null && code.isNotEmpty) {
        await auth.exchangeCodeForSession(code);
      }

      final refreshToken = params['refresh_token'];
      if (auth.currentSession == null &&
          refreshToken != null &&
          refreshToken.isNotEmpty) {
        await auth.setSession(refreshToken);
      }

      if (!mounted) return;
      final nav = NavigationService.navigatorKey.currentState;
      if (nav == null) return;

      nav.pushNamed(AppRoutes.resetPassword);
    } catch (e, stack) {
      FirebaseCrashlytics.instance.recordError(
        e,
        stack,
        reason: 'Recovery link processing failed',
      );
    } finally {
      _isHandlingRecoveryLink = false;
    }
  }

  @override
  void dispose() {
    _linkSubscription?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<ThemeBloc, ThemeState>(
      builder:
          (context, state) => MaterialApp(
            theme: state.light,
            darkTheme: state.dark,
            themeMode: state.mode,
            themeAnimationDuration: const Duration(milliseconds: 250),
            navigatorKey: NavigationService.navigatorKey,
            title: '2Doo',
            debugShowCheckedModeBanner: false,
            initialRoute: AppRoutes.root,
            onGenerateRoute: AppRouter.onGenerateRoute,
            navigatorObservers: [
              FirebaseAnalyticsObserver(analytics: FirebaseAnalytics.instance),
            ],
          ),
    );
  }
}
