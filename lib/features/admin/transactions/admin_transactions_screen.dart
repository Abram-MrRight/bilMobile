import 'package:flutter/material.dart';
import 'package:get/get.dart';

import 'package:bilSend/core/routing/app_pages.dart';
import 'package:bilSend/core/theme/app_colors.dart';
import 'package:bilSend/common/widgets/admin_bottom_nav_bar.dart';
import 'package:bilSend/common/widgets/app_avatar.dart';
import 'package:bilSend/data/models/transaction_model.dart';
import 'package:bilSend/core/utils/currency_formatter.dart';
import 'admin_transactions_controller.dart';

class AdminTransactionsScreen extends StatelessWidget {
  const AdminTransactionsScreen({super.key});

  String _formatDate(DateTime date) {
    const months = [
      'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'
    ];
    return '${date.day} ${months[date.month - 1]} ${date.year}';
  }

  @override
  Widget build(BuildContext context) {
    final controller = Get.find<AdminTransactionsController>();

    return Scaffold(
      body: SafeArea(
        child: RefreshIndicator(
          onRefresh: () => controller.loadTransactions(),
          child: ListView(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 100),
            children: [
              _buildHeader(context),
              const SizedBox(height: 20),
              Obx(() {
                if (controller.isLoading.value && controller.transactions.isEmpty) {
                  return const Padding(
                    padding: EdgeInsets.symmetric(vertical: 40),
                    child: Center(child: CircularProgressIndicator()),
                  );
                }

                if (controller.transactions.isEmpty) {
                  return Padding(
                    padding: const EdgeInsets.symmetric(vertical: 40),
                    child: Center(
                      child: Text('No transactions yet',
                          style: TextStyle(color: AppColors.textSecondaryFor(context))),
                    ),
                  );
                }

                return Column(
                  children: controller.transactions
                      .map((t) => _buildTransactionTile(context, t))
                      .toList(),
                );
              }),
            ],
          ),
        ),
      ),
      bottomNavigationBar: AdminBottomNavBar(
        currentIndex: 1,
        onTap: (index) {
          if (index == 0) {
            Get.offNamed(Routes.ADMININBOX);
          } else if (index == 1) {
            return;
          } else {
            Get.offNamed(Routes.ADMINPROFILE);
          }
        },
      ),
    );
  }

  Widget _buildHeader(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: const BoxDecoration(
        color: AppColors.primaryDark,
        borderRadius: BorderRadius.all(Radius.circular(24)),
      ),
      child: const Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('BILSEND STAFF',
              style: TextStyle(color: Colors.white70, fontWeight: FontWeight.bold, fontSize: 11, letterSpacing: 0.6)),
          SizedBox(height: 4),
          Text('Transactions', style: TextStyle(color: Colors.white, fontSize: 26, fontWeight: FontWeight.bold)),
        ],
      ),
    );
  }

  Widget _buildTransactionTile(BuildContext context, TransactionModel t) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: () => Get.toNamed(Routes.RECEIPT, arguments: {'transactionId': t.id, 'forBeneficiary': true}),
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
                    Text('${t.senderName} → ${t.receiverName}',
                        style: const TextStyle(fontWeight: FontWeight.bold)),
                    const SizedBox(height: 2),
                    Text('Delivered · ${_formatDate(t.confirmedAt)}',
                        style: TextStyle(color: AppColors.textSecondaryFor(context), fontSize: 13)),
                  ],
                ),
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text('${t.currency} ${formatAmount(t.amount)}', style: const TextStyle(fontWeight: FontWeight.bold)),
                  const SizedBox(height: 2),
                  Icon(Icons.chevron_right, color: AppColors.textSecondaryFor(context), size: 18),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
