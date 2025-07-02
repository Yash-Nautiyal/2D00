import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:flutter_native_splash/flutter_native_splash.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:task_app/core/theme/app_theme.dart';
import 'package:task_app/core/theme/bloc/theme_bloc.dart';
import 'package:task_app/view/auth/presentation/bloc/auth_bloc.dart'
    as auth_bloc;
import 'package:task_app/view/home/presentation/pages/home_view.dart';
import 'package:task_app/view/layout/presentation/pages/layout.dart';

void main() async {
  WidgetsBinding widgetsBinding = WidgetsFlutterBinding.ensureInitialized();
  FlutterNativeSplash.preserve(widgetsBinding: widgetsBinding);
  final themeBloc = await ThemeBloc.create();
  try {
    await dotenv.load(fileName: ".env");
    final String url = dotenv.env['SUPABASE_URL'] ?? '';
    final String anonKey = dotenv.env['SUPABASE_ANON_KEY'] ?? '';
    await Supabase.initialize(url: url, anonKey: anonKey);
  } catch (e) {
    throw Exception('Error');
  }
  FlutterNativeSplash.remove();
  runApp(
    MultiBlocProvider(
      providers: [
        BlocProvider<auth_bloc.AuthBloc>(create: (_) => auth_bloc.AuthBloc()),
        BlocProvider.value(value: themeBloc),
      ],
      child: MyApp(),
    ),
  );
}

class MyApp extends StatefulWidget {
  const MyApp({super.key});

  @override
  State<MyApp> createState() => _MyAppState();
}

class _MyAppState extends State<MyApp> {
  @override
  Widget build(BuildContext context) {
    final session = Supabase.instance.client.auth.currentSession;
    if (session != null) {
      final user = Supabase.instance.client.auth.currentUser;

      // ignore: avoid_print
      print('user is logged in: $user.email');
    } else {
      // ignore: avoid_print
      print('user is notlogged in');
    }
    return BlocBuilder<ThemeBloc, ThemeState>(
      builder:
          (context, state) => AnimatedTheme(
            data: buildTheme(
              preset: state.preset,
              brightness: state.brightness,
            ),
            duration: const Duration(milliseconds: 100),
            child: MaterialApp(
              title: '2Doo',
              debugShowCheckedModeBanner: false,
              theme: state.themeData,
              home: BlocBuilder<auth_bloc.AuthBloc, auth_bloc.AuthState>(
                builder: (context, authState) {
                  if (authState is auth_bloc.Authenticated) {
                    return Layout();
                  } else if (authState is auth_bloc.Unauthenticated) {
                    print("Logout");
                    return HomeView();
                  } else {
                    return Scaffold(
                      body: Center(child: CircularProgressIndicator()),
                    );
                  }
                },
              ),
            ),
          ),
    );
  }
}
