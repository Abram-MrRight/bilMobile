import 'package:flutter/material.dart';
import 'package:get/get.dart';

import 'package:bilSend/core/theme/app_colors.dart';
import 'package:bilSend/common/widgets/app_toast.dart';
import 'package:bilSend/common/widgets/circle_icon_button.dart';
import 'package:bilSend/common/widgets/confirm_dialog.dart';
import 'package:bilSend/features/client/home/client_home_controller.dart';

/// Account-level settings, nested a level below the main Profile screen —
/// mirrors apps like WhatsApp where destructive account actions live under
/// their own screen rather than being one tap away from the main page.
class AccountSettingsScreen extends StatefulWidget {
  const AccountSettingsScreen({super.key});

  @override
  State<AccountSettingsScreen> createState() => _AccountSettingsScreenState();
}

class _AccountSettingsScreenState extends State<AccountSettingsScreen> {
  final ClientHomeController controller = Get.find<ClientHomeController>();
  bool _requestingOtp = false;

  Future<void> _startDeleteFlow() async {
    final warned = await showConfirmDialog(
      title: 'Delete your account?',
      message:
          'This permanently deletes your BilSend account, including your profile, saved receivers and '
          'transaction history. This cannot be undone.',
      confirmLabel: 'Continue',
      isDestructive: true,
    );
    if (!warned) return;

    if (controller.currentUserEmail.value.isEmpty) {
      AppToast.error('No email on file for verification — contact support to delete your account.');
      return;
    }

    if (!await _sendOtp()) return;

    final verified = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (_) => _DeleteOtpDialog(controller: controller, onResend: _sendOtp),
    );
    if (verified != true || !mounted) return;

    Get.dialog(const Center(child: CircularProgressIndicator()), barrierDismissible: false);
    await controller.deleteOwnAccount();
  }

  /// Returns whether the code was sent successfully.
  Future<bool> _sendOtp() async {
    if (_requestingOtp) return false;
    setState(() => _requestingOtp = true);
    try {
      final result = await controller.requestAccountDeletionOtp();
      if (result['success'] != true) {
        AppToast.error(result['message']?.toString() ?? 'Failed to send verification code.');
        return false;
      }
      AppToast.success('A verification code was sent to ${controller.currentUserEmail.value}');
      return true;
    } finally {
      if (mounted) setState(() => _requestingOtp = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 0),
              child: Row(
                children: [
                  CircleIconButton(icon: Icons.chevron_left, onPressed: () => Get.back()),
                  const SizedBox(width: 12),
                  const Text('Account', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18)),
                ],
              ),
            ),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.all(20),
                children: [
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(color: Theme.of(context).cardColor, borderRadius: BorderRadius.circular(18)),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text('Delete your account', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                        const SizedBox(height: 10),
                        Text(
                          'Deleting your account permanently removes your profile, saved receivers and transaction '
                          'history from BilSend. This cannot be undone.',
                          style: TextStyle(color: AppColors.textSecondaryFor(context), fontSize: 13, height: 1.4),
                        ),
                        const SizedBox(height: 18),
                        SizedBox(
                          width: double.infinity,
                          child: OutlinedButton.icon(
                            onPressed: _requestingOtp ? null : _startDeleteFlow,
                            icon: _requestingOtp
                                ? const SizedBox(
                                    height: 16,
                                    width: 16,
                                    child: CircularProgressIndicator(strokeWidth: 2),
                                  )
                                : const Icon(Icons.delete_forever_outlined),
                            label: const Text('Delete my account', style: TextStyle(fontWeight: FontWeight.bold)),
                            style: OutlinedButton.styleFrom(
                              foregroundColor: Colors.red,
                              side: const BorderSide(color: Colors.red),
                              padding: const EdgeInsets.symmetric(vertical: 14),
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Prompts for the emailed OTP and verifies it. Pops `true` only once the
/// code has actually been confirmed by the backend.
class _DeleteOtpDialog extends StatefulWidget {
  final ClientHomeController controller;
  final Future<bool> Function() onResend;

  const _DeleteOtpDialog({required this.controller, required this.onResend});

  @override
  State<_DeleteOtpDialog> createState() => _DeleteOtpDialogState();
}

class _DeleteOtpDialogState extends State<_DeleteOtpDialog> {
  final _codeController = TextEditingController();
  bool _verifying = false;
  bool _resending = false;
  String? _error;

  @override
  void dispose() {
    _codeController.dispose();
    super.dispose();
  }

  Future<void> _verify() async {
    final code = _codeController.text.trim();
    if (code.isEmpty) {
      setState(() => _error = 'Enter the code sent to your email');
      return;
    }

    setState(() {
      _verifying = true;
      _error = null;
    });
    try {
      final result = await widget.controller.confirmAccountDeletionOtp(code);
      if (result['success'] == true) {
        if (mounted) Navigator.of(context).pop(true);
      } else {
        setState(() => _error = result['message']?.toString() ?? 'Invalid code');
      }
    } finally {
      if (mounted) setState(() => _verifying = false);
    }
  }

  Future<void> _resend() async {
    setState(() => _resending = true);
    await widget.onResend();
    if (mounted) setState(() => _resending = false);
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Verify it\'s you'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Enter the verification code sent to ${widget.controller.currentUserEmail.value}.'),
          const SizedBox(height: 12),
          TextField(
            controller: _codeController,
            autofocus: true,
            keyboardType: TextInputType.number,
            decoration: InputDecoration(
              hintText: '6-digit code',
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
              errorText: _error,
            ),
          ),
          const SizedBox(height: 4),
          Align(
            alignment: Alignment.centerRight,
            child: TextButton(
              onPressed: _resending ? null : _resend,
              child: Text(_resending ? 'Sending...' : 'Resend code'),
            ),
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: _verifying ? null : () => Navigator.of(context).pop(false),
          child: const Text('Cancel'),
        ),
        TextButton(
          onPressed: _verifying ? null : _verify,
          child: _verifying
              ? const SizedBox(height: 16, width: 16, child: CircularProgressIndicator(strokeWidth: 2))
              : const Text('Verify & delete', style: TextStyle(color: Colors.red, fontWeight: FontWeight.bold)),
        ),
      ],
    );
  }
}
