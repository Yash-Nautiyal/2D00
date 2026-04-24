import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:task_app/core/common/components/custom_textbutton.dart';
import 'package:task_app/core/common/components/custom_textfield.dart';
import 'package:task_app/core/common/components/dialog/snackbar_dialog.dart';
import 'package:task_app/core/navigation/app_routes.dart';
import 'package:task_app/view/auth/presentation/bloc/auth_bloc.dart';

class ForgotPassword extends StatefulWidget {
  const ForgotPassword({super.key});

  @override
  State<ForgotPassword> createState() => _ForgotPasswordState();
}

class _ForgotPasswordState extends State<ForgotPassword> {
  final emailController = TextEditingController();
  final _formKey = GlobalKey<FormState>();

  @override
  void dispose() {
    emailController.dispose();
    super.dispose();
  }

  void _sendResetRequest() {
    if (!_formKey.currentState!.validate()) return;
    context.read<AuthBloc>().add(
      AuthResetPasswordRequested(email: emailController.text.trim()),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      resizeToAvoidBottomInset: false,
      backgroundColor: theme.scaffoldBackgroundColor,
      appBar: AppBar(),
      body: BlocListener<AuthBloc, AuthState>(
        listenWhen: (previous, current) => current is AuthListenState,
        listener: (context, state) {
          if (state is AuthSuccessResetPasswordState) {
            showAnimatedSnackbar(
              context,
              'Password reset email sent',
              SnackbarType.success,
            );
            Navigator.pushNamed(context, AppRoutes.confirmReset);
          } else if (state is AuthError) {
            showAnimatedSnackbar(context, state.message, SnackbarType.error);
          }
        },
        child: Padding(
          padding: const EdgeInsets.all(16.0),
          child: Form(
            key: _formKey,
            child: Column(
              mainAxisAlignment: MainAxisAlignment.start,
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Align(
                  alignment: Alignment.center,
                  child: SvgPicture.asset(
                    'assets/icons/illustrations/ic-password.svg',
                  ),
                ),
                const SizedBox(height: 10),
                Text(
                  "Forgot your Password?",
                  style: theme.textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
                Text(
                  "Please enter the email address associated with your account and we'll email you a link to reset your password.",
                  style: theme.textTheme.bodyMedium,
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 25),
                CustomTextfield(
                  controller: emailController,
                  theme: theme,
                  hintText: "",
                  labelText: "Email Address",
                  onchange: (text) {},
                  keyboardType: TextInputType.emailAddress,
                  validator: (value) {
                    if (value == null || value.trim().isEmpty) {
                      return "Enter your email";
                    }
                    final emailRegex = RegExp(
                      r"^[\w-\.]+@([\w-]+\.)+[\w-]{2,4}$",
                    );
                    if (!emailRegex.hasMatch(value)) {
                      return "Enter a valid email";
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 30),
                Row(
                  mainAxisSize: MainAxisSize.max,
                  children: [
                    Expanded(
                      child: BlocBuilder<AuthBloc, AuthState>(
                        buildWhen:
                            (previous, current) => current is! AuthListenState,
                        builder: (context, state) {
                          final isLoading = state is AuthLoading;
                          return CustomTextButton(
                            onClick: _sendResetRequest,
                            backgroundColor:
                                isLoading
                                    ? theme.dividerColor.withAlpha(150)
                                    : theme.colorScheme.tertiary,
                            child: Text(
                              isLoading ? "Sending..." : "Send Request",
                              style: theme.textTheme.labelLarge
                                  ?.copyWith(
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
                const SizedBox(height: 16),
                GestureDetector(
                  onTap: () => Navigator.pop(context),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.arrow_back_rounded, size: 20),
                      const SizedBox(width: 10),
                      Text(
                        "Return to sign in",
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontSize: 15,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
