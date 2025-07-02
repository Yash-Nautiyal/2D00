import 'package:flutter/material.dart';
import 'package:task_app/core/common/components/custom_textbutton.dart';
import 'package:task_app/core/common/components/custom_textfield.dart';
import 'package:task_app/core/common/components/custom_toast.dart';
import 'package:task_app/view/auth/presentation/bloc/auth_bloc.dart'
    show
        AuthBloc,
        AuthError,
        AuthLoading,
        AuthSignInRequested,
        AuthState,
        Authenticated;
import 'package:task_app/view/auth/presentation/widgets/forgot_password.dart';
import 'package:task_app/view/auth/presentation/widgets/signup_page.dart';
import 'package:task_app/view/layout/presentation/pages/layout.dart';
import 'package:toastification/toastification.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

class AuthPage extends StatefulWidget {
  const AuthPage({super.key});

  @override
  State<AuthPage> createState() => _AuthPageState();
}

class _AuthPageState extends State<AuthPage> {
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _formKey = GlobalKey<FormState>();
  bool _isPasswordVisible = false;

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  void _onLoginPressed() {
    if (!_formKey.currentState!.validate()) return;
    context.read<AuthBloc>().add(
      AuthSignInRequested(
        email: _emailController.text.trim(),
        password: _passwordController.text.trim(),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return BlocListener<AuthBloc, AuthState>(
      listener: (context, state) {
        if (state is Authenticated) {
          showCustomToast(
            context: context,
            type: ToastificationType.success,
            title: "Signed in",
            description: "Welcome back!",
          );
          Navigator.pushAndRemoveUntil(
            context,
            MaterialPageRoute(builder: (_) => Layout()),
            (route) => false,
          );
        } else if (state is AuthError) {
          showCustomToast(
            context: context,
            type: ToastificationType.error,
            title: "Login failed",
            description: state.message,
          );
        }
      },
      child: Form(
        key: _formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              "Sign in to your account",
              style: theme.textTheme.displaySmall,
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Text(
                  "Don't have an account? ",
                  style: theme.textTheme.titleMedium?.copyWith(
                    color: theme.disabledColor,
                  ),
                ),
                GestureDetector(
                  onTap:
                      () => Navigator.push(
                        context,
                        MaterialPageRoute(builder: (_) => SignupPage()),
                      ),
                  child: Text(
                    "Sign up to Get started!",
                    style: theme.textTheme.titleMedium?.copyWith(
                      color: theme.primaryColor,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 24),
            CustomTextfield(
              controller: _emailController,
              theme: theme,
              hintText: "Email address",
              labelText: "Email Address",
              onchange: (text) {
                setState(() {
                  _emailController.text = text;
                });
              },
              keyboardType: TextInputType.emailAddress,
              validator: (value) {
                if (value == null || value.trim().isEmpty) {
                  return "Enter your email";
                }
                final emailRegex = RegExp(r"^[\w-\.]+@([\w-]+\.)+[\w-]{2,4}$");
                if (!emailRegex.hasMatch(value)) return "Enter a valid email";
                return null;
              },
            ),
            const SizedBox(height: 16),
            CustomTextfield(
              keyboardType: TextInputType.visiblePassword,
              controller: _passwordController,
              isPasswordVisible: _isPasswordVisible,
              onchange: (text) {
                setState(() {
                  _passwordController.text = text;
                });
              },
              theme: theme,
              hintText: "Password",
              labelText: "6+ characters",
              onClickPasswordVisisble: () {
                setState(() {
                  _isPasswordVisible = !_isPasswordVisible;
                });
              },
              validator: (value) {
                if (value == null || value.isEmpty) {
                  return "Enter your password";
                }
                if (value.length < 6) {
                  return "Password must be at least 6 characters";
                }
                return null;
              },
            ),
            const SizedBox(height: 10),
            Align(
              alignment: Alignment.centerRight,
              child: GestureDetector(
                onTap:
                    () => Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => ForgotPassword(theme: theme),
                      ),
                    ),
                child: Text(
                  "Forgot password?",
                  style: theme.textTheme.bodyMedium,
                ),
              ),
            ),
            const SizedBox(height: 30),
            SizedBox(
              width: double.infinity,
              child: BlocBuilder<AuthBloc, AuthState>(
                builder: (context, state) {
                  final isLoading = state is AuthLoading;
                  return CustomTextButton(
                    onClick: _onLoginPressed,
                    backgroundColor:
                        isLoading
                            ? theme.dividerColor.withAlpha(150)
                            : theme.colorScheme.tertiary,
                    child:
                        isLoading
                            ? Text(
                              "Sign in ...",
                              style: theme.textTheme.labelLarge?.copyWith(
                                color: theme.disabledColor,
                                fontSize: 16,
                              ),
                            )
                            : Text(
                              "Sign in",
                              style: theme.textTheme.labelLarge?.copyWith(
                                color: theme.scaffoldBackgroundColor,
                                fontSize: 16,
                              ),
                            ),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}
