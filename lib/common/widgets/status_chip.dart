import 'package:flutter/material.dart';
import 'package:bilSend/core/theme/app_colors.dart';

/// Color-coded status pill used on Activity rows, the transaction-detail
/// tracker, and the admin Inbox list.
class StatusChip extends StatelessWidget {
  final String status;
  final String? labelOverride;

  const StatusChip({super.key, required this.status, this.labelOverride});

  static String labelFor(String status) {
    switch (status) {
      case 'pending':
        return 'Pending';
      case 'money_received':
        return 'Money received';
      case 'receiver_contacted':
        return 'Receiver contacted';
      case 'money_delivered':
        return 'Delivered';
      case 'rejected':
        return 'Rejected';
      default:
        return status;
    }
  }

  @override
  Widget build(BuildContext context) {
    final color = AppColors.statusColorFor(status);
    final label = labelOverride ?? labelFor(status);

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        label,
        style: TextStyle(
          color: color,
          fontWeight: FontWeight.w600,
          fontSize: 12,
        ),
      ),
    );
  }
}
