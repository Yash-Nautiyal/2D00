import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_native_splash/flutter_native_splash.dart';
import 'package:task_app/core/theme/app_theme.dart';
import 'package:task_app/core/theme/bloc/theme_bloc.dart';
import 'package:task_app/view/layout/presentation/pages/layout.dart';

void main() async {
  WidgetsBinding widgetsBinding = WidgetsFlutterBinding.ensureInitialized();
  FlutterNativeSplash.preserve(widgetsBinding: widgetsBinding);
  final themeBloc = await ThemeBloc.create();
  FlutterNativeSplash.remove();
   runApp(MultiBlocProvider(
      providers: [
        BlocProvider<AuthCubit>(create: (_) => AuthCubit()),
        BlocProvider.value(value: themeBloc),
      ],
      child: MyApp(),
    ),);
}

class MyApp extends StatefulWidget {
  const MyApp({super.key});

  @override
  State<MyApp> createState() => _MyAppState();
}

class _MyAppState extends State<MyApp> {
  @override
  Widget build(BuildContext context) {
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
              home: const Layout(),
            ),
          ),
    );
  }
}
