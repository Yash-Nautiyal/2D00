import 'package:flutter/material.dart';
import 'package:task_app/core/common/components/home_appbar.dart';
import 'package:task_app/view/auth/presentation/widgets/auth_page.dart';

class AuthView extends StatelessWidget {
  const AuthView({super.key});

  @override
  Widget build(BuildContext context) {
    final _emailController = TextEditingController();
    final _passwordController = TextEditingController();
    final theme = Theme.of(context);

    return Scaffold(
      appBar: HomeAppBar(theme: theme, signinPage: true),
      extendBody: true,
      body: SingleChildScrollView(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 15).copyWith(top: 25),
          child: Column(
            children: [
              AuthPage(
                emailController: _emailController,
                passwordController: _passwordController,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
