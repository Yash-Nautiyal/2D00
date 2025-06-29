import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:task_app/core/theme/app_theme.dart';
import 'package:task_app/core/theme/bloc/theme_bloc.dart';
import 'package:task_app/view/layout/presentation/pages/layout.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final themeBloc = await ThemeBloc.create();
  runApp(BlocProvider.value(value: themeBloc, child: MyApp()));
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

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
