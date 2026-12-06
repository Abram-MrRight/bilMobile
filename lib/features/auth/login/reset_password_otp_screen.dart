import 'dart:async';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:pin_code_fields/pin_code_fields.dart';

import '../../../core/routing/app_pages.dart';
import '../../../core/network/api_repository.dart';
import '../../../common/widgets/app_toast.dart';

/// Enter the OTP emailed by forgot_password.dart, then set a new password —
/// the in-app replacement for the old email-link based reset flow.
class ResetPasswordOtpScreen extends StatefulWidget {
  const ResetPasswordOtpScreen({super.key});

  @override
  State<ResetPasswordOtpScreen> createState() => _ResetPasswordOtpScreenState();
}

class _ResetPasswordOtpScreenState extends State<ResetPasswordOtpScreen> {
  final ApiRepository apiRepository = ApiRepository();
  final _formKey = GlobalKey<FormState>();

  late String email;
  final TextEditingController otpController = TextEditingController();
  final TextEditingController passwordController = TextEditingController();
  final TextEditingController confirmPasswordController = TextEditingController();

  bool isSubmitting = false;
  bool isResending = false;
  bool _obscurePassword = true;
  bool _obscureConfirm = true;

  Timer? _timer;
  int secondsLeft = 300; // 5 minutes, matches OTP.is_expired() server-side
  bool canResend = false;

  @override
  void initState() {
    super.initState();
    final args = Get.arguments;
    email = args is Map ? (args['email']?.toString() ?? '') : '';

    if (email.isEmpty) {
      Future.delayed(Duration.zero, () {
        AppToast.error('Email not found.');
        Get.offAllNamed(Routes.LOGIN);
      });
    } else {
      _startTimer();
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    otpController.dispose();
    passwordController.dispose();
    confirmPasswordController.dispose();
    super.dispose();
  }

  void _startTimer() {
    _timer?.cancel();
    secondsLeft = 300;
    canResend = false;
    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (secondsLeft == 0) {
        timer.cancel();
        setState(() => canResend = true);
      } else {
        setState(() => secondsLeft--);
      }
    });
  }

  String get _timerText {
    if (secondsLeft <= 0) return 'Code expired';
    final minutes = secondsLeft ~/ 60;
    final seconds = secondsLeft % 60;
    return 'Resend in ${minutes.toString().padLeft(2, '0')}:${seconds.toString().padLeft(2, '0')}';
  }

  Future<void> _resendCode() async {
    setState(() => isResending = true);
    final result = await apiRepository.requestPasswordResetOtp(email: email);
    setState(() => isResending = false);

    if (result['success'] == true) {
      otpController.clear();
      _startTimer();
      AppToast.success('A new code was sent to $email');
    } else {
      AppToast.error(result['message']?.toString() ?? 'Could not resend the code.');
    }
  }

  Future<void> _submit() async {
    final otp = otpController.text.trim();
    if (otp.length != 6) {
      AppToast.error('Enter the complete 6-digit code.');
      return;
    }
    if (!(_formKey.currentState?.validate() ?? false)) return;

    setState(() => isSubmitting = true);
    final result = await apiRepository.confirmPasswordResetOtp(
      email: email,
      otpCode: otp,
      newPassword: passwordController.text,
    );
    setState(() => isSubmitting = false);

    if (result['success'] == true) {
      AppToast.success('Password reset. You can now log in.');
      Get.offAllNamed(Routes.LOGIN);
    } else {
      AppToast.error(result['message']?.toString() ?? 'Invalid or expired code.');
      otpController.clear();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        width: double.infinity,
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            colors: [Colors.teal, Colors.green],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
        ),
        child: SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 40),
            child: Form(
              key: _formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  IconButton(
                    onPressed: () => Get.back(),
                    icon: const Icon(Icons.arrow_back, color: Colors.white),
                  ),
                  const SizedBox(height: 10),
                  const Text(
                    'Reset Password',
                    style: TextStyle(color: Colors.white, fontSize: 30, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 10),
                  Text(
                    'Enter the 6-digit code sent to $email, then choose a new password.',
                    style: const TextStyle(color: Colors.white70, fontSize: 14),
                  ),
                  const SizedBox(height: 32),
                  Container(
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(16),
                      boxShadow: [
                        BoxShadow(color: Colors.black.withValues(alpha: 0.1), blurRadius: 10, offset: const Offset(0, 5)),
                      ],
                    ),
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 12),
                    child: PinCodeTextField(
                      appContext: context,
                      length: 6,
                      controller: otpController,
                      keyboardType: TextInputType.number,
                      animationType: AnimationType.fade,
                      enableActiveFill: true,
                      autoFocus: true,
                      // This code is emailed, not texted — the SMS-retriever-based
                      // autofill hint has nothing to detect and just spins forever.
                      enablePinAutofill: false,
                      pinTheme: PinTheme(
                        shape: PinCodeFieldShape.circle,
                        fieldHeight: 52,
                        fieldWidth: 44,
                        activeFillColor: Colors.white,
                        inactiveFillColor: Colors.grey[50],
                        selectedFillColor: Colors.white,
                        activeColor: Colors.teal,
                        selectedColor: Colors.teal,
                        inactiveColor: Colors.grey[300],
                        borderWidth: 2,
                      ),
                      textStyle: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: Colors.teal),
                      onChanged: (_) {},
                    ),
                  ),
                  const SizedBox(height: 12),
                  Align(
                    alignment: Alignment.center,
                    child: canResend
                        ? TextButton(
                            onPressed: isResending ? null : _resendCode,
                            child: Text(
                              isResending ? 'Sending...' : 'Resend code',
                              style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
                            ),
                          )
                        : Text(_timerText, style: const TextStyle(color: Colors.white70)),
                  ),
                  const SizedBox(height: 24),
                  TextFormField(
                    controller: passwordController,
                    obscureText: _obscurePassword,
                    style: const TextStyle(color: Colors.white),
                    validator: (value) {
                      if (value == null || value.length < 6) return 'At least 6 characters';
                      return null;
                    },
                    decoration: InputDecoration(
                      labelText: 'New password',
                      labelStyle: const TextStyle(color: Colors.white70),
                      prefixIcon: const Icon(Icons.lock_outline, color: Colors.white),
                      suffixIcon: IconButton(
                        icon: Icon(_obscurePassword ? Icons.visibility_off : Icons.visibility, color: Colors.white70),
                        onPressed: () => setState(() => _obscurePassword = !_obscurePassword),
                      ),
                      filled: true,
                      fillColor: Colors.white24,
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(15), borderSide: BorderSide.none),
                    ),
                  ),
                  const SizedBox(height: 16),
                  TextFormField(
                    controller: confirmPasswordController,
                    obscureText: _obscureConfirm,
                    style: const TextStyle(color: Colors.white),
                    validator: (value) {
                      if (value != passwordController.text) return 'Passwords do not match';
                      return null;
                    },
                    decoration: InputDecoration(
                      labelText: 'Confirm password',
                      labelStyle: const TextStyle(color: Colors.white70),
                      prefixIcon: const Icon(Icons.lock_outline, color: Colors.white),
                      suffixIcon: IconButton(
                        icon: Icon(_obscureConfirm ? Icons.visibility_off : Icons.visibility, color: Colors.white70),
                        onPressed: () => setState(() => _obscureConfirm = !_obscureConfirm),
                      ),
                      filled: true,
                      fillColor: Colors.white24,
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(15), borderSide: BorderSide.none),
                    ),
                  ),
                  const SizedBox(height: 28),
                  ElevatedButton(
                    onPressed: isSubmitting ? null : _submit,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.white,
                      foregroundColor: Colors.teal,
                      padding: const EdgeInsets.symmetric(vertical: 16),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(30)),
                    ),
                    child: isSubmitting
                        ? const SizedBox(
                            height: 20,
                            width: 20,
                            child: CircularProgressIndicator(strokeWidth: 2.4, color: Colors.teal),
                          )
                        : const Text('Reset Password', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
