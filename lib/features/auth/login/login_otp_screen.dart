import 'dart:async';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:pin_code_fields/pin_code_fields.dart';

import '../../../core/routing/app_pages.dart';
import '../../../core/network/api_repository.dart';
import '../../../common/widgets/app_toast.dart';
import '../../admin/home/admin_home_controller.dart';

/// Second factor for staff logins — every staff sign-in requires this code,
/// even with the correct password (see api/views.py's login()).
class LoginOtpScreen extends StatefulWidget {
  const LoginOtpScreen({super.key});

  @override
  State<LoginOtpScreen> createState() => _LoginOtpScreenState();
}

class _LoginOtpScreenState extends State<LoginOtpScreen> {
  final ApiRepository apiRepository = ApiRepository();
  final TextEditingController otpController = TextEditingController();

  late String email;
  String? _password; // kept only in memory, for Resend; never persisted

  bool isSubmitting = false;
  bool isResending = false;

  Timer? _timer;
  int secondsLeft = 300;
  bool canResend = false;

  @override
  void initState() {
    super.initState();
    final args = Get.arguments;
    email = args is Map ? (args['email']?.toString() ?? '') : '';
    _password = args is Map ? args['password']?.toString() : null;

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
    if (_password == null || _password!.isEmpty) {
      AppToast.error('Please log in again to get a new code.');
      Get.offAllNamed(Routes.LOGIN);
      return;
    }

    setState(() => isResending = true);
    final result = await apiRepository.loginUser(email: email, password: _password!);
    setState(() => isResending = false);

    if (result['success'] == true && result['otp_required'] == true) {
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

    setState(() => isSubmitting = true);
    final result = await apiRepository.confirmLoginOtp(email: email, otpCode: otp);
    setState(() => isSubmitting = false);

    if (result['success'] == true) {
      if (Get.isRegistered<AdminHomeController>()) {
        await Get.find<AdminHomeController>().reloadCurrentUser();
      }
      Get.offAllNamed(Routes.ADMININBOX);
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
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                IconButton(
                  onPressed: () => Get.offAllNamed(Routes.LOGIN),
                  icon: const Icon(Icons.arrow_back, color: Colors.white),
                ),
                const SizedBox(height: 10),
                const Icon(Icons.shield_outlined, color: Colors.white, size: 56),
                const SizedBox(height: 16),
                const Text(
                  'Verify Login',
                  style: TextStyle(color: Colors.white, fontSize: 28, fontWeight: FontWeight.bold),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 10),
                Text(
                  'For your account\'s security, staff logins always need a code sent to $email.',
                  style: const TextStyle(color: Colors.white70, fontSize: 14),
                  textAlign: TextAlign.center,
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
                    onChanged: (value) {
                      if (value.length == 6 && !isSubmitting) {
                        Future.delayed(const Duration(milliseconds: 300), _submit);
                      }
                    },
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
                          child: CircularProgressIndicator(strokeWidth: 2.4, color: Colors.red),
                        )
                      : const Text('Verify & Continue', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
