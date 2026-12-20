import 'package:flutter/material.dart';
import 'package:get/get.dart';

import 'package:bilSend/core/routing/app_pages.dart';
import 'package:bilSend/core/theme/app_colors.dart';
import 'package:bilSend/core/utils/password_strength.dart';
import 'package:bilSend/core/widgets/turnstile_inline_widget.dart';
import 'package:bilSend/common/widgets/auth_header.dart';
import 'package:bilSend/common/widgets/primary_button.dart';
import 'register_controller.dart';

class RegisterScreen extends StatefulWidget {
  const RegisterScreen({Key? key}) : super(key: key);

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  final TextEditingController passwordController = TextEditingController();
  final TextEditingController confirmPasswordController = TextEditingController();

  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  final RegisterController controller = Get.put(RegisterController(apiRepository: Get.find()));

  bool _showPassword = false;
  bool _showConfirmPassword = false;
  bool _agreedToTerms = false;
  PasswordStrengthResult _strength = evaluatePasswordStrength('');
  String _turnstileToken = '';

  String email = '';

  bool get _passwordsMatch =>
      confirmPasswordController.text.isNotEmpty && confirmPasswordController.text == passwordController.text;

  void _submitForm() async {
    try {
      if (!_formKey.currentState!.validate()) return;
      if (!_agreedToTerms) {
        Get.snackbar('Error', 'Please agree to the Terms and Privacy Policy');
        return;
      }

      _formKey.currentState!.save();

      final result = await controller.registerUser(
        email: email,
        password: passwordController.text.trim(),
        confirmPassword: confirmPasswordController.text.trim(),
        turnstileToken: _turnstileToken,
      );

      if (!result) return;

      final otpResult = await controller.apiRepository.generateOtp(email: email);

      if (otpResult['success'] == true) {
        Get.toNamed(Routes.OTP, arguments: {'email': email});
      } else {
        Get.snackbar('Error', otpResult['message']);
      }
    } catch (e) {
      Get.snackbar('Error', e.toString());
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: SingleChildScrollView(
        child: Column(
          children: [
            const AuthHeader(
              title: 'Create your account',
              subtitle: "It takes about a minute. We'll email you a code to confirm.",
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 24, 24, 24),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('Email · we send your code here', style: TextStyle(fontWeight: FontWeight.bold)),
                    const SizedBox(height: 8),
                    TextFormField(
                      onSaved: (val) => email = val!.trim(),
                      keyboardType: TextInputType.emailAddress,
                      validator: (val) {
                        if (val == null || val.trim().isEmpty) return 'Enter your email';
                        if (!RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(val.trim())) {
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
                    const SizedBox(height: 16),
                    const Text('Password', style: TextStyle(fontWeight: FontWeight.bold)),
                    const SizedBox(height: 8),
                    TextFormField(
                      controller: passwordController,
                      obscureText: !_showPassword,
                      onChanged: (v) => setState(() => _strength = evaluatePasswordStrength(v)),
                      validator: (val) {
                        if (val == null || val.isEmpty) return 'Enter password';
                        if (val.length < 6) return 'Password must be 6+ chars';
                        return null;
                      },
                      decoration: InputDecoration(
                        prefixIcon: const Icon(Icons.lock_outline),
                        border: const OutlineInputBorder(),
                        hintText: 'At least 6 characters',
                        suffixIcon: IconButton(
                          icon: Icon(_showPassword ? Icons.visibility_off : Icons.visibility),
                          onPressed: () => setState(() => _showPassword = !_showPassword),
                        ),
                      ),
                    ),
                    if (passwordController.text.isNotEmpty) ...[
                      const SizedBox(height: 8),
                      _buildStrengthMeter(),
                    ],
                    const SizedBox(height: 16),
                    const Text('Confirm password', style: TextStyle(fontWeight: FontWeight.bold)),
                    const SizedBox(height: 8),
                    TextFormField(
                      controller: confirmPasswordController,
                      obscureText: !_showConfirmPassword,
                      onChanged: (_) => setState(() {}),
                      validator: (val) {
                        if (val == null || val.isEmpty) return 'Confirm password';
                        if (val != passwordController.text) return 'Passwords do not match';
                        return null;
                      },
                      decoration: InputDecoration(
                        prefixIcon: const Icon(Icons.lock_outline),
                        border: const OutlineInputBorder(),
                        hintText: 'Re-enter your password',
                        suffixIcon: _passwordsMatch
                            ? const Icon(Icons.check_circle, color: AppColors.statusMoneyReceived)
                            : IconButton(
                                icon: Icon(_showConfirmPassword ? Icons.visibility_off : Icons.visibility),
                                onPressed: () => setState(() => _showConfirmPassword = !_showConfirmPassword),
                              ),
                      ),
                    ),
                    const SizedBox(height: 10),
                    Padding(
                      padding: const EdgeInsets.only(top: 6),
                      child: Text(
                        "Your name and phone number can be added later from Profile.",
                        style: TextStyle(color: AppColors.textSecondaryFor(context), fontSize: 12.5),
                      ),
                    ),
                    const SizedBox(height: 10),
                    TurnstileInlineWidget(
                      onToken: (token) => _turnstileToken = token ?? '',
                    ),
                    const SizedBox(height: 14),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Checkbox(
                          value: _agreedToTerms,
                          activeColor: AppColors.primary,
                          onChanged: (v) => setState(() => _agreedToTerms = v ?? false),
                        ),
                        const Expanded(
                          child: Padding(
                            padding: EdgeInsets.only(top: 12),
                            child: Text("I agree to bilSend's Terms and Privacy Policy"),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    Obx(() => PrimaryButton(
                          label: 'Create account',
                          isLoading: controller.isLoading.value,
                          onPressed: _submitForm,
                        )),
                    const SizedBox(height: 18),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text('Already have an account?', style: TextStyle(color: AppColors.textSecondaryFor(context))),
                        TextButton(
                          onPressed: () => Get.offNamed(Routes.LOGIN),
                          child: const Text('Log in',
                              style: TextStyle(color: Colors.red, fontWeight: FontWeight.bold)),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                  ],
                ),
              ),
            ),
          ],
        ),
        ),
      ),
    );
  }

  Widget _buildStrengthMeter() {
    final color = switch (_strength.level) {
      PasswordStrength.weak => Colors.red,
      PasswordStrength.fair => Colors.orange,
      PasswordStrength.strong => AppColors.statusMoneyReceived,
    };
    final filled = _strength.score.clamp(1, 3);

    return Row(
      children: [
        for (var i = 0; i < 3; i++)
          Expanded(
            child: Container(
              margin: EdgeInsets.only(right: i == 2 ? 0 : 6),
              height: 4,
              decoration: BoxDecoration(
                color: i < filled ? color : const Color(0xFFE2E8F0),
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          ),
        const SizedBox(width: 10),
        Text(_strength.label, style: TextStyle(color: color, fontWeight: FontWeight.bold, fontSize: 12)),
      ],
    );
  }
}
