import 'package:flutter/material.dart';
import 'package:get/get.dart';

import 'package:bilSend/core/theme/app_colors.dart';

/// Branded replacement for the default GetX snackbar look (plain colored
/// rectangle with no icon). Used for brief, non-blocking confirmations —
/// e.g. "Proof uploaded", "Profile updated" — as a floating rounded card
/// with an icon badge, title and message.
class AppToast {
  AppToast._();

  static void success(String message, {String title = 'Success'}) {
    _show(title: title, message: message, icon: Icons.check_circle, accent: AppColors.statusMoneyReceived);
  }

  static void error(String message, {String title = 'Something went wrong'}) {
    _show(title: title, message: message, icon: Icons.error_outline, accent: AppColors.statusRejected);
  }

  static void info(String message, {String title = 'Info'}) {
    _show(title: title, message: message, icon: Icons.info_outline, accent: AppColors.primary);
  }

  static void _show({
    required String title,
    required String message,
    required IconData icon,
    required Color accent,
  }) {
    if (Get.isSnackbarOpen) Get.closeCurrentSnackbar();

    Get.rawSnackbar(
      messageText: _ToastCard(title: title, message: message, icon: icon, accent: accent),
      backgroundColor: Colors.transparent,
      snackPosition: SnackPosition.TOP,
      margin: const EdgeInsets.fromLTRB(16, 8, 16, 0),
      padding: EdgeInsets.zero,
      borderRadius: 16,
      duration: const Duration(seconds: 3),
      animationDuration: const Duration(milliseconds: 280),
      forwardAnimationCurve: Curves.easeOutCubic,
      reverseAnimationCurve: Curves.easeInCubic,
    );
  }
}

class _ToastCard extends StatelessWidget {
  final String title;
  final String message;
  final IconData icon;
  final Color accent;

  const _ToastCard({required this.title, required this.message, required this.icon, required this.accent});

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: Container(
        padding: const EdgeInsets.fromLTRB(14, 14, 16, 14),
        decoration: BoxDecoration(
          color: Theme.of(context).cardColor,
          borderRadius: BorderRadius.circular(16),
          boxShadow: [
            BoxShadow(color: Colors.black.withValues(alpha: 0.14), blurRadius: 20, offset: const Offset(0, 8)),
          ],
          border: Border(left: BorderSide(color: accent, width: 4)),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: 34,
              height: 34,
              decoration: BoxDecoration(color: accent.withValues(alpha: 0.14), shape: BoxShape.circle),
              child: Icon(icon, color: accent, size: 19),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14.5, color: AppColors.textPrimaryFor(context))),
                  const SizedBox(height: 2),
                  Text(message, style: TextStyle(fontSize: 13, color: AppColors.textSecondaryFor(context))),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
