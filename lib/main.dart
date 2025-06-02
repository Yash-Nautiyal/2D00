import 'package:fast_cached_network_image/fast_cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:task_app/core/theme/app_theme.dart';
import 'package:task_app/core/theme/bloc/theme_bloc.dart';
import 'package:task_app/view/dashboard/presentation/pages/dashboard_view.dart';
import 'package:task_app/view/layout/presentation/pages/layout.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await FastCachedImageConfig.init(
    clearCacheAfter: const Duration(days: 7),
    subDir: '2DOO',
  );
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => ThemeBloc(),
      child: BlocBuilder<ThemeBloc, ThemeState>(
        builder:
            (context, state) => AnimatedTheme(
              data: state.isDarkMode ? AppTheme.darkTheme : AppTheme.lightTheme,
              duration: const Duration(milliseconds: 100),
              child: MaterialApp(
                title: 'EmployeeOS',
                debugShowCheckedModeBanner: false,
                theme: AppTheme.lightTheme,
                darkTheme: AppTheme.darkTheme,
                themeMode: state.isDarkMode ? ThemeMode.dark : ThemeMode.light,
                home: const DashboardView(), // your root screen
              ),
            ),
      ),
    );
  }
}
