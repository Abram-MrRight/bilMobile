import 'package:flutter/material.dart';
import 'package:get/get.dart';

import 'package:bilSend/core/routing/app_pages.dart';
import 'package:bilSend/core/theme/app_colors.dart';
import 'package:bilSend/core/widgets/turnstile_inline_widget.dart';
import 'package:bilSend/common/widgets/auth_header.dart';
import 'package:bilSend/common/widgets/primary_button.dart';
import 'forgot_password.dart';
import 'login_controller.dart';

class LoginScreen extends StatefulWidget {
  final String title;

  const LoginScreen({required this.title, Key? key}) : super(key: key);

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  final LoginController loginController = Get.put(LoginController(apiRepository: Get.find()));

  bool _showPassword = false;
  String _email = '';
  String _password = '';
  String _turnstileToken = '';

  void _submit() {
    if (_formKey.currentState!.validate()) {
      loginController.loginUser(_email.trim(), _password, turnstileToken: _turnstileToken);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SingleChildScrollView(
        child: Column(
          children: [
            const AuthHeader(
              title: 'Welcome back',
              subtitle: 'Log in to bilSend · Fast • Secure • Reliable',
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 28, 24, 24),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('Email', style: TextStyle(fontWeight: FontWeight.bold)),
                    const SizedBox(height: 8),
                    TextFormField(
                      keyboardType: TextInputType.emailAddress,
                      onChanged: (v) => _email = v,
                      validator: (v) {
                        if (v == null || v.trim().isEmpty) return 'Enter your email';
                        if (!RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(v.trim())) {
                          return 'Enter a valid email';
                        }
                        return null;
                      },
                      decoration: const InputDecoration(
                        prefixIcon: Icon(Icons.email_outlined),
                        border: OutlineInputBorder(),
                        hintText: 'Email',
                      ),
                    ),
                    const SizedBox(height: 20),
                    const Text('Password', style: TextStyle(fontWeight: FontWeight.bold)),
                    const SizedBox(height: 8),
                    TextFormField(
                      obscureText: !_showPassword,
                      validator: (v) => (v == null || v.isEmpty) ? 'Enter your password' : null,
                      onChanged: (v) => _password = v,
                      decoration: InputDecoration(
                        prefixIcon: const Icon(Icons.lock_outline),
                        border: const OutlineInputBorder(),
                        hintText: 'Enter your password',
                        suffixIcon: IconButton(
                          icon: Icon(_showPassword ? Icons.visibility_off : Icons.visibility),
                          onPressed: () => setState(() => _showPassword = !_showPassword),
                        ),
                      ),
                    ),
                    Align(
                      alignment: Alignment.centerRight,
                      child: TextButton(
                        onPressed: () => Get.to(() => const ForgetPassword()),
                        child: const Text('Forgot password?'),
                      ),
                    ),
                    TurnstileInlineWidget(
                      onToken: (token) => _turnstileToken = token ?? '',
                    ),
                    const SizedBox(height: 10),
                    Obx(() => PrimaryButton(
                          label: 'Log in',
                          isLoading: loginController.isLoading.value,
                          onPressed: _submit,
                        )),
                    const SizedBox(height: 24),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text("Don't have an account?", style: TextStyle(color: AppColors.textSecondaryFor(context))),
                        TextButton(
                          onPressed: () => Get.toNamed(Routes.REGISTER),
                          child: const Text('Sign up',
                              style: TextStyle(color: Colors.red, fontWeight: FontWeight.bold)),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.verified_user_outlined, size: 16, color: AppColors.textSecondaryFor(context)),
                        const SizedBox(width: 6),
                        Text('A service of Bior Investments Ltd',
                            style: TextStyle(color: AppColors.textSecondaryFor(context), fontSize: 12)),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
