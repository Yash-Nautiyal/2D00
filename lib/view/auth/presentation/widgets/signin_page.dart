import 'package:flutter/material.dart';
import 'package:task_app/core/common/components/custom_textbutton.dart';
import 'package:task_app/core/common/components/custom_textfield.dart';
import 'package:task_app/core/common/components/custom_toast.dart';
import 'package:task_app/view/auth/presentation/widgets/forgot_password.dart';
import 'package:task_app/view/auth/presentation/widgets/signup_page.dart';
import 'package:task_app/view/layout/presentation/pages/layout.dart';
import 'package:toastification/toastification.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:task_app/core/common/bloc/auth_cubit.dart';

class AuthPage extends StatefulWidget {
  final TextEditingController emailController;
  final TextEditingController passwordController;
  const AuthPage({
    super.key,
    required this.emailController,
    required this.passwordController,
  });

  @override
  State<AuthPage> createState() => _AuthPageState();
}

class _AuthPageState extends State<AuthPage> {
  bool isPasswordVisible = false;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Sign in to your account', style: theme.textTheme.displaySmall),
        const SizedBox(height: 12),
        Row(
          children: [
            Text(
              'Don\'t have an account? ',
              style: theme.textTheme.titleMedium?.copyWith(
                color: theme.disabledColor,
              ),
            ),
            GestureDetector(
              onTap: () => Navigator.push(
                context,
                MaterialPageRoute(builder: (context) => SignupPage()),
              ),
              child: Text(
                'Sign up to Get started!',
                style: theme.textTheme.titleMedium?.copyWith(
                  color: theme.primaryColor,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 24),
        CustomTextfield(
          controller: widget.emailController,
          theme: theme,
          hintText: "Email address",
          labelText: "Email Address",
          onchange: (text) {
            setState(() {
              widget.emailController.text = text;
            });
          },
          keyboardType: TextInputType.emailAddress,
        ),
        const SizedBox(height: 16),
        CustomTextfield(
          keyboardType: TextInputType.visiblePassword,
          controller: widget.passwordController,
          isPasswordVisible: isPasswordVisible,
          onchange: (text) {
            setState(() {
              widget.passwordController.text = text;
            });
          },
          theme: theme,
          hintText: "Password",
          labelText: "6+ characters",
          onClickPasswordVisisble: () {
            setState(() {
              isPasswordVisible = !isPasswordVisible;
            });
          },
        ),
        const SizedBox(height: 10),
        Align(
          alignment: Alignment.centerRight,
          child: GestureDetector(
            onTap: () => Navigator.push(
              context,
              MaterialPageRoute(
                builder: (context) => ForgotPassword(theme: theme),
              ),
            ),
            child: Text(
              'Forgot password?',
              style: theme.textTheme.bodyMedium?.copyWith(),
            ),
          ),
        ),
        const SizedBox(height: 30),
        Row(
          mainAxisSize: MainAxisSize.max,
          children: [
            Expanded(
              child: CustomTextButton(
                onClick: () async {
                  if (!_formKey.currentState!.validate()) return;
                  try {
                    await context.read<AuthCubit>().signIn(
                          emailController.text.trim(),
                          passwordController.text.trim(),
                        );
                    showCustomToast(
                      context: context,
                      type: ToastificationType.success,
                      title: "Signed in",
                      description: "Welcome back!",
                    );
                    Navigator.pushAndRemoveUntil(
                      context,
                      MaterialPageRoute(builder: (context) => Layout()),
                      (route) => false,
                    );
                  } catch (err) {
                    showCustomToast(
                      context: context,
                      type: ToastificationType.error,
                      title: "Login failed",
                      description: err.toString(),
                    );
                  }
                },
                backgroundColor: theme.colorScheme.tertiary,
                child: Text(
                  "Sign in",
                  style: theme.textTheme.labelLarge?.copyWith(
                    color: theme.scaffoldBackgroundColor,
                    fontSize: 16,
                  ),
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }
}
