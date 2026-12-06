import 'package:flutter/material.dart';

class AppColors {
  AppColors._();

  static const Color primaryDark = Color(0xFF0B4F4A);
  static const Color primary = Color(0xFF00897B);
  static const Color accent = Color(0xFF26A69A);

  static const Color background = Color(0xFFF5F7F6);
  static const Color surface = Colors.white;

  static const Color textPrimary = Color(0xFF1E293B);
  static const Color textSecondary = Color(0xFF64748B);

  static const Color backgroundDark = Color(0xFF0F1A19);
  static const Color surfaceDark = Color(0xFF16221F);
  static const Color textPrimaryDark = Color(0xFFE2E8F0);
  static const Color textSecondaryDark = Color(0xFF94A3B8);

  /// Theme-aware accessors. Prefer these over the raw `background`/`surface`/
  /// `textPrimary`/`textSecondary` constants in any widget that should
  /// actually respond to dark mode.
  static Color backgroundFor(BuildContext context) =>
      Theme.of(context).brightness == Brightness.dark ? backgroundDark : background;

  static Color surfaceFor(BuildContext context) =>
      Theme.of(context).brightness == Brightness.dark ? surfaceDark : surface;

  static Color textPrimaryFor(BuildContext context) =>
      Theme.of(context).brightness == Brightness.dark ? textPrimaryDark : textPrimary;

  static Color textSecondaryFor(BuildContext context) =>
      Theme.of(context).brightness == Brightness.dark ? textSecondaryDark : textSecondary;

  static const Color statusPending = Color(0xFFF59E0B);
  static const Color statusMoneyReceived = Color(0xFF16A34A);
  static const Color statusReceiverContacted = Color(0xFF2563EB);
  static const Color statusDelivered = Color(0xFF0B4F4A);
  static const Color statusRejected = Color(0xFFDC2626);

  static Color statusColorFor(String status) {
    switch (status) {
      case 'pending':
        return statusPending;
      case 'money_received':
        return statusMoneyReceived;
      case 'receiver_contacted':
        return statusReceiverContacted;
      case 'money_delivered':
        return statusDelivered;
      case 'rejected':
        return statusRejected;
      default:
        return statusPending;
    }
  }
}
