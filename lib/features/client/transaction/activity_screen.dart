import 'package:flutter/material.dart';
import 'package:get/get.dart';

import 'package:bilSend/core/routing/app_pages.dart';
import 'package:bilSend/core/theme/app_colors.dart';
import 'package:bilSend/common/widgets/app_avatar.dart';
import 'package:bilSend/common/widgets/bottom_nav_bar.dart';
import 'package:bilSend/common/widgets/status_chip.dart';
import 'package:bilSend/features/client/home/client_home_controller.dart';
import 'package:bilSend/features/client/upload_proofs/proofs_controller.dart';
import 'package:bilSend/core/utils/currency_formatter.dart';
import 'activity_controller.dart';

class ActivityScreen extends StatelessWidget {
  const ActivityScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final controller = Get.put(ActivityController(
      uploadProofController: Get.find<UploadProofController>(),
      clientHomeController: Get.find<ClientHomeController>(),
    ));

    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('Activity', style: TextStyle(fontSize: 28, fontWeight: FontWeight.bold)),
              const SizedBox(height: 14),
              Obx(() => controller.isOffline.value
                  ? Container(
                      width: double.infinity,
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                      margin: const EdgeInsets.only(bottom: 14),
                      decoration: BoxDecoration(
                        color: AppColors.backgroundFor(context),
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: Row(
                        children: [
                          Icon(Icons.wifi_off, size: 18, color: AppColors.textSecondaryFor(context)),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text("You're offline. Showing your saved history.",
                                style: TextStyle(color: AppColors.textSecondaryFor(context), fontSize: 13)),
                          ),
                        ],
                      ),
                    )
                  : const SizedBox.shrink()),
              Obx(() => _buildSegmentedToggle(context, controller)),
              const SizedBox(height: 16),
              Expanded(
                child: Obx(() {
                  if (controller.tabIndex.value == 0) {
                    return _buildInProgressList(context, controller);
                  }
                  return _buildCompletedList(context, controller);
                }),
              ),
            ],
          ),
        ),
      ),
      bottomNavigationBar: ClientBottomNavBar(
        currentIndex: 1,
        onTap: (index) {
          if (index == 0) {
            Get.offNamed(Routes.CLIENTHOMESCEEN);
          } else if (index == 2) {
            Get.offNamed(Routes.PROFILE);
          }
        },
      ),
    );
  }

  Widget _buildSegmentedToggle(BuildContext context, ActivityController controller) {
    Widget segment(String label, int index) {
      final selected = controller.tabIndex.value == index;
      return Expanded(
        child: InkWell(
          onTap: () => controller.tabIndex.value = index,
          borderRadius: BorderRadius.circular(14),
          child: Container(
            padding: const EdgeInsets.symmetric(vertical: 10),
            decoration: BoxDecoration(
              color: selected ? Theme.of(context).cardColor : Colors.transparent,
              borderRadius: BorderRadius.circular(14),
            ),
            alignment: Alignment.center,
            child: Text(
              label,
              style: TextStyle(
                fontWeight: FontWeight.bold,
                color: selected ? AppColors.textPrimaryFor(context) : AppColors.textSecondaryFor(context),
              ),
            ),
          ),
        ),
      );
    }

    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: AppColors.backgroundFor(context),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        children: [
          segment('In progress · ${controller.inProgressCount}', 0),
          segment('Completed', 1),
        ],
      ),
    );
  }

  Widget _buildInProgressList(BuildContext context, ActivityController controller) {
    return Obx(() {
      final proofs = controller.uploadProofController.proofs
          .where((p) => p.status.value != 'money_delivered')
          .toList();

      if (proofs.isEmpty) {
        return Center(child: Text('Nothing in progress', style: TextStyle(color: AppColors.textSecondaryFor(context))));
      }

      return ListView.separated(
        itemCount: proofs.length,
        separatorBuilder: (_, __) => const SizedBox(height: 12),
        itemBuilder: (context, index) {
          final proof = proofs[index];
          return InkWell(
            borderRadius: BorderRadius.circular(16),
            onTap: () => Get.toNamed(Routes.TRANSACTION_DETAIL, arguments: {'proofId': proof.id}),
            child: Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(color: Theme.of(context).cardColor, borderRadius: BorderRadius.circular(16)),
              child: Row(
                children: [
                  AppAvatar(name: proof.receiverName ?? '?'),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(proof.receiverName ?? '', style: const TextStyle(fontWeight: FontWeight.bold)),
                        const SizedBox(height: 4),
                        StatusChip(status: proof.status.value.isEmpty ? 'pending' : proof.status.value),
                      ],
                    ),
                  ),
                  Text('${proof.currency} ${formatAmount(proof.amount)}', style: const TextStyle(fontWeight: FontWeight.bold)),
                ],
              ),
            ),
          );
        },
      );
    });
  }

  Widget _buildCompletedList(BuildContext context, ActivityController controller) {
    return Obx(() {
      final transactions = controller.clientHomeController.transactions;
      if (transactions.isEmpty) {
        return Center(child: Text('No completed transfers yet', style: TextStyle(color: AppColors.textSecondaryFor(context))));
      }

      return ListView.separated(
        itemCount: transactions.length,
        separatorBuilder: (_, __) => const SizedBox(height: 12),
        itemBuilder: (context, index) {
          final t = transactions[index];
          return InkWell(
            borderRadius: BorderRadius.circular(16),
            onTap: () => Get.toNamed(Routes.RECEIPT, arguments: {'transactionId': t.id}),
            child: Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(color: Theme.of(context).cardColor, borderRadius: BorderRadius.circular(16)),
              child: Row(
                children: [
                  AppAvatar(name: t.receiverName),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(t.receiverName, style: const TextStyle(fontWeight: FontWeight.bold)),
                        Text('Delivered · ${t.confirmedAt.day}/${t.confirmedAt.month}',
                            style: const TextStyle(color: AppColors.statusMoneyReceived, fontSize: 13)),
                      ],
                    ),
                  ),
                  Text('${t.currency} ${formatAmount(t.amount)}', style: const TextStyle(fontWeight: FontWeight.bold)),
                ],
              ),
            ),
          );
        },
      );
    });
  }
}
