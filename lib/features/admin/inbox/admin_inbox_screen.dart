import 'package:flutter/material.dart';
import 'package:get/get.dart';

import 'package:bilSend/core/routing/app_pages.dart';
import 'package:bilSend/core/theme/app_colors.dart';
import 'package:bilSend/common/widgets/admin_bottom_nav_bar.dart';
import 'package:bilSend/common/widgets/announcement_banner.dart';
import 'package:bilSend/common/widgets/app_avatar.dart';
import 'package:bilSend/data/models/upload_proof_model.dart';
import 'package:bilSend/features/admin/home/admin_home_controller.dart';
import 'package:bilSend/core/utils/currency_formatter.dart';
import 'admin_proofs_controller.dart';

String _actionLabelFor(String status) {
  switch (status) {
    case 'pending':
      return 'Check payment';
    case 'money_received':
      return 'Confirm delivery';
    case 'receiver_contacted':
      return 'Call receiver';
    default:
      return 'Review';
  }
}

String _elapsedLabel(DateTime? since) {
  if (since == null) return '';
  final diff = DateTime.now().difference(since);
  if (diff.inMinutes < 60) return '${diff.inMinutes} min';
  if (diff.inHours < 24) return '${diff.inHours} hr ${diff.inMinutes % 60} min';
  return '${diff.inDays} d';
}

class AdminInboxScreen extends StatelessWidget {
  const AdminInboxScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final controller = Get.find<AdminProofsController>();
    final homeController = Get.find<AdminHomeController>();

    return Scaffold(
      body: SafeArea(
        child: RefreshIndicator(
          onRefresh: controller.fetchProofsFromApiAndSync,
          child: ListView(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 100),
            children: [
              _buildHeader(homeController),
              const SizedBox(height: 20),
              const AnnouncementBanner(),
              const SizedBox(height: 20),
              Obx(() => _buildStatsRow(context, controller)),
              const SizedBox(height: 24),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text('Needs your action', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                  Text('Oldest first', style: TextStyle(color: AppColors.textSecondaryFor(context), fontSize: 12)),
                ],
              ),
              const SizedBox(height: 14),
              Obx(() => _buildActionList(context, controller)),
            ],
          ),
        ),
      ),
      bottomNavigationBar: AdminBottomNavBar(
        currentIndex: 0,
        onTap: (index) {
          if (index == 0) return;
          if (index == 1) {
            Get.offNamed(Routes.ADMINTRANSACTIONS);
          } else {
            Get.offNamed(Routes.ADMINPROFILE);
          }
        },
      ),
    );
  }

  Widget _buildHeader(AdminHomeController homeController) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: const BoxDecoration(
        color: AppColors.primaryDark,
        borderRadius: BorderRadius.all(Radius.circular(24)),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: const [
                Text('BILSEND STAFF',
                    style: TextStyle(color: Colors.white70, fontWeight: FontWeight.bold, fontSize: 11, letterSpacing: 0.6)),
                SizedBox(height: 4),
                Text('Home', style: TextStyle(color: Colors.white, fontSize: 26, fontWeight: FontWeight.bold)),
              ],
            ),
          ),
          InkWell(
            onTap: () => Get.toNamed(Routes.ADMINNEWS),
            borderRadius: BorderRadius.circular(20),
            child: Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(color: Colors.white.withValues(alpha: 0.15), shape: BoxShape.circle),
              child: const Icon(Icons.campaign_outlined, color: Colors.white),
            ),
          ),
          const SizedBox(width: 12),
          Obx(() => AppAvatar(
                name: homeController.currentUserName.value.isNotEmpty ? homeController.currentUserName.value : 'A',
                imageUrl: homeController.profileImage.value,
              )),
        ],
      ),
    );
  }

  Widget _buildStatsRow(BuildContext context, AdminProofsController controller) {
    Widget stat(String value, String label) => Expanded(
          child: Container(
            padding: const EdgeInsets.symmetric(vertical: 16),
            margin: const EdgeInsets.symmetric(horizontal: 4),
            decoration: BoxDecoration(color: Theme.of(context).cardColor, borderRadius: BorderRadius.circular(16)),
            child: Column(
              children: [
                Text(value, style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold)),
                const SizedBox(height: 2),
                Text(label, style: TextStyle(color: AppColors.textSecondaryFor(context), fontSize: 12), textAlign: TextAlign.center),
              ],
            ),
          ),
        );

    return Row(
      children: [
        stat('${controller.toCheckCount}', 'To check'),
        stat('${controller.inProgressCount}', 'In progress'),
        stat('${controller.doneTodayCount.value}', 'Done today'),
      ],
    );
  }

  Widget _buildActionList(BuildContext context, AdminProofsController controller) {
    final items = controller.allProofs.where((p) => p.status.value != 'money_delivered').toList()
      ..sort((a, b) => (a.updatedAt ?? a.createdAt ?? DateTime.now())
          .compareTo(b.updatedAt ?? b.createdAt ?? DateTime.now()));

    if (items.isEmpty) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 24),
        child: Center(child: Text('Nothing needs your action', style: TextStyle(color: AppColors.textSecondaryFor(context)))),
      );
    }

    return Column(
      children: items.map((proof) => _buildProofCard(context, proof)).toList(),
    );
  }

  Widget _buildProofCard(BuildContext context, Proof proof) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: () => Get.toNamed(Routes.ADMINPROOFREVIEW, arguments: {'proofId': proof.id}),
        child: Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(color: Theme.of(context).cardColor, borderRadius: BorderRadius.circular(16)),
          child: Row(
            children: [
              AppAvatar(name: proof.senderName ?? '?'),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(proof.senderName ?? '', style: const TextStyle(fontWeight: FontWeight.bold)),
                    Text('To ${proof.receiverName ?? ''}', style: TextStyle(color: AppColors.textSecondaryFor(context), fontSize: 13)),
                    const SizedBox(height: 6),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                      decoration: BoxDecoration(
                        color: AppColors.primary.withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Text(_actionLabelFor(proof.status.value),
                          style: const TextStyle(color: AppColors.primary, fontSize: 12, fontWeight: FontWeight.w600)),
                    ),
                  ],
                ),
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text('${proof.currency} ${formatAmount(proof.amount)}', style: const TextStyle(fontWeight: FontWeight.bold)),
                  const SizedBox(height: 6),
                  Text(_elapsedLabel(proof.updatedAt ?? proof.createdAt),
                      style: const TextStyle(color: Colors.red, fontSize: 12)),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
