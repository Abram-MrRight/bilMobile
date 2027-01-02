import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

import 'package:bilSend/core/routing/app_pages.dart';
import 'package:bilSend/core/theme/app_colors.dart';
import 'package:bilSend/common/widgets/auth_header.dart';
import 'package:bilSend/common/widgets/bottom_nav_bar.dart';
import 'package:bilSend/common/widgets/primary_button.dart';
import 'package:bilSend/common/widgets/status_chip.dart';
import 'package:bilSend/common/widgets/zoomable_image_viewer.dart';
import 'package:bilSend/features/client/home/client_home_controller.dart';
import 'package:bilSend/core/utils/currency_formatter.dart';
import 'package:bilSend/data/models/upload_proof_model.dart';
import 'package:bilSend/features/client/upload_proofs/edit_proof_screen.dart';
import 'transaction_detail_controller.dart';

const _stages = ['Proof sent', 'Received', 'Contacted', 'Delivered'];

int _stageIndexFor(String status) {
  switch (status) {
    case 'pending':
      return 0;
    case 'money_received':
      return 1;
    case 'receiver_contacted':
      return 2;
    case 'money_delivered':
      return 3;
    default:
      return 0;
  }
}

/// A status-aware WhatsApp opener for this proof, in place of a bare
/// "Hello!" — gives support the proof's reference and amount up front
/// instead of a reply round-trip just to ask what the client means.
String _supportMessageFor(Proof proof) {
  final ref = proof.id != null ? 'BS-${proof.id}' : 'my transfer';
  final amount = '${proof.currency} ${formatAmount(proof.amount)}';
  final receiver = proof.receiverName ?? 'the receiver';

  switch (proof.status.value) {
    case 'money_received':
      return "Hi, checking in on $ref ($amount to $receiver) — I see you've received my payment. "
          "Please let me know once $receiver has been contacted.";
    case 'receiver_contacted':
      return "Hi, checking in on $ref ($amount to $receiver) — I understand $receiver has been contacted. "
          "When should the money be delivered?";
    case 'money_delivered':
      return "Hi, thank you for delivering $ref ($amount to $receiver)!";
    case 'rejected':
      return "Hi, I noticed $ref ($amount to $receiver) was rejected. Could you help me understand why and how to proceed?";
    case 'pending':
    default:
      return "Hi, I just submitted $ref ($amount to $receiver). Could you confirm you've received my proof of payment?";
  }
}

class TransactionDetailScreen extends StatelessWidget {
  const TransactionDetailScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final controller = Get.find<TransactionDetailController>();

    return Scaffold(
      body: Obx(() {
        if (controller.isLoading.value) {
          return const Center(child: CircularProgressIndicator());
        }

        if (controller.wasDelivered.value) {
          return _buildDeliveredRedirect(controller);
        }

        final proof = controller.proof.value;
        if (proof == null) {
          return const Center(child: Text('Transaction not found'));
        }

        final stageIndex = _stageIndexFor(proof.status.value);

        return SafeArea(
          child: Column(
            children: [
              _buildHeader(proof, stageIndex),
              Expanded(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _buildProofImageCard(context, proof),
                      const SizedBox(height: 16),
                      _buildUpdatesCard(context, controller),
                      const SizedBox(height: 16),
                      _buildSupportCard(context, proof),
                    ],
                  ),
                ),
              ),
            ],
          ),
        );
      }),
      bottomNavigationBar: ClientBottomNavBar(
        currentIndex: 1,
        onTap: (index) {
          if (index == 0) {
            Get.offNamed(Routes.CLIENTHOMESCEEN);
          } else if (index == 1) {
            Get.offNamed(Routes.ACTIVITY);
          } else {
            Get.offNamed(Routes.PROFILE);
          }
        },
      ),
    );
  }

  Widget _buildDeliveredRedirect(TransactionDetailController controller) {
    return FutureBuilder<int?>(
      future: controller.findDeliveredTransactionId(),
      builder: (context, snapshot) {
        if (!snapshot.hasData) {
          return const Center(child: CircularProgressIndicator());
        }
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (snapshot.data != null) {
            Get.offNamed(Routes.RECEIPT, arguments: {'transactionId': snapshot.data});
          } else {
            Get.offNamed(Routes.ACTIVITY);
          }
        });
        return const Center(child: CircularProgressIndicator());
      },
    );
  }

  Widget _buildHeader(proof, int stageIndex) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
      decoration: const BoxDecoration(
        color: AppColors.primaryDark,
        borderRadius: BorderRadius.vertical(bottom: Radius.circular(28)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              HeaderBackButton(onPressed: () => Get.back()),
              Expanded(
                child: Text(
                  'Transaction BS-${proof.id}',
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold),
                ),
              ),
              const SizedBox(width: 28),
            ],
          ),
          const SizedBox(height: 16),
          Text(
            '${proof.currency} ${formatAmount(proof.amount)} to ${proof.receiverName ?? ''}',
            style: const TextStyle(color: Colors.white70),
          ),
          const SizedBox(height: 6),
          Text(
            StatusChip.labelFor(proof.status.value.isEmpty ? 'pending' : proof.status.value),
            style: const TextStyle(color: Colors.white, fontSize: 26, fontWeight: FontWeight.bold),
          ),
          if (proof.statusNote.value.isNotEmpty) ...[
            const SizedBox(height: 4),
            Text(proof.statusNote.value, style: const TextStyle(color: Colors.white70)),
          ],
          const SizedBox(height: 20),
          Row(
            children: List.generate(_stages.length, (index) {
              final reached = index <= stageIndex;
              return Expanded(
                child: Padding(
                  padding: EdgeInsets.only(right: index == _stages.length - 1 ? 0 : 6),
                  child: Column(
                    children: [
                      Container(
                        height: 4,
                        decoration: BoxDecoration(
                          color: reached ? Colors.white : Colors.white24,
                          borderRadius: BorderRadius.circular(2),
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        _stages[index],
                        style: TextStyle(
                          color: reached ? Colors.white : Colors.white54,
                          fontSize: 11,
                          fontWeight: index == stageIndex ? FontWeight.bold : FontWeight.normal,
                        ),
                      ),
                    ],
                  ),
                ),
              );
            }),
          ),
        ],
      ),
    );
  }

  Widget _buildProofImageCard(BuildContext context, proof) {
    final imageUrl = proof.fullImageUrl as String;
    final heroTag = 'proof-image-${proof.id}';

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(color: Theme.of(context).cardColor, borderRadius: BorderRadius.circular(18)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text('Payment screenshot', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
              if (proof.status.value == 'pending')
                TextButton.icon(
                  onPressed: () => Get.to(() => EditProofScreen(proof: proof)),
                  icon: const Icon(Icons.edit_outlined, size: 16),
                  label: const Text('Edit'),
                ),
            ],
          ),
          const SizedBox(height: 12),
          GestureDetector(
            onTap: () => ZoomableImageViewer.open(context, imageUrl, heroTag: heroTag),
            child: Hero(
              tag: heroTag,
              child: ClipRRect(
                borderRadius: BorderRadius.circular(14),
                child: CachedNetworkImage(
                  imageUrl: imageUrl,
                  height: 200,
                  width: double.infinity,
                  fit: BoxFit.cover,
                  placeholder: (context, url) => const SizedBox(
                    height: 200,
                    child: Center(child: CircularProgressIndicator()),
                  ),
                  errorWidget: (context, url, error) => Container(
                    height: 200,
                    color: AppColors.backgroundFor(context),
                    alignment: Alignment.center,
                    child: Icon(Icons.broken_image_outlined, color: AppColors.textSecondaryFor(context), size: 36),
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(height: 6),
          Text('Tap to zoom', style: TextStyle(color: AppColors.textSecondaryFor(context), fontSize: 12)),
        ],
      ),
    );
  }

  Widget _buildUpdatesCard(BuildContext context, TransactionDetailController controller) {
    return Obx(() {
      final updates = controller.updates;
      return Container(
        width: double.infinity,
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(color: Theme.of(context).cardColor, borderRadius: BorderRadius.circular(18)),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Updates', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
            const SizedBox(height: 14),
            if (updates.isEmpty && controller.isLoadingUpdates.value)
              const Center(
                child: Padding(
                  padding: EdgeInsets.symmetric(vertical: 8),
                  child: SizedBox(height: 18, width: 18, child: CircularProgressIndicator(strokeWidth: 2.2)),
                ),
              )
            else if (updates.isEmpty)
              Text('No updates yet.', style: TextStyle(color: AppColors.textSecondaryFor(context)))
            else
              ...updates.map((update) {
                final time = update.createdAt;
                return Padding(
                  padding: const EdgeInsets.only(bottom: 14),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                        margin: const EdgeInsets.only(top: 4, right: 10),
                        width: 10,
                        height: 10,
                        decoration: const BoxDecoration(
                          color: AppColors.primary,
                          shape: BoxShape.circle,
                        ),
                      ),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              '${StatusChip.labelFor(update.status)}'
                              '${time != null ? ' · ${time.hour.toString().padLeft(2, '0')}:${time.minute.toString().padLeft(2, '0')}' : ''}',
                              style: const TextStyle(fontWeight: FontWeight.bold),
                            ),
                            if (update.statusNote != null && update.statusNote!.isNotEmpty)
                              Padding(
                                padding: const EdgeInsets.only(top: 2),
                                child: Text('"${update.statusNote}"',
                                    style: TextStyle(color: AppColors.textSecondaryFor(context))),
                              ),
                          ],
                        ),
                      ),
                    ],
                  ),
                );
              }),
          ],
        ),
      );
    });
  }

  Widget _buildSupportCard(BuildContext context, Proof proof) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(color: Theme.of(context).cardColor, borderRadius: BorderRadius.circular(18)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const CircleAvatar(backgroundColor: AppColors.primaryDark, child: Text('GA', style: TextStyle(color: Colors.white, fontSize: 12))),
              const SizedBox(width: 10),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('BilSend support is handling this', style: TextStyle(fontWeight: FontWeight.bold)),
                  Text('BilSend support', style: TextStyle(color: AppColors.textSecondaryFor(context), fontSize: 12)),
                ],
              ),
            ],
          ),
          const SizedBox(height: 16),
          Builder(builder: (context) {
            if (!Get.isRegistered<ClientHomeController>()) {
              return PrimaryButton(
                label: 'Message on WhatsApp',
                icon: Icons.chat_bubble_outline,
                color: AppColors.statusMoneyReceived,
                onPressed: null,
              );
            }
            final homeController = Get.find<ClientHomeController>();
            return Obx(() => PrimaryButton(
                  label: 'Message on WhatsApp',
                  icon: Icons.chat_bubble_outline,
                  color: AppColors.statusMoneyReceived,
                  isLoading: homeController.isLoading.value,
                  onPressed: () => homeController.launchWhatsAppDynamic(
                    message: _supportMessageFor(proof),
                  ),
                ));
          }),
        ],
      ),
    );
  }
}
