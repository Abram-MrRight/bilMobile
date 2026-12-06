import 'package:flutter/material.dart';
import 'package:get/get.dart';

import 'package:bilSend/core/routing/app_pages.dart';
import 'package:bilSend/core/theme/app_colors.dart';
import 'package:bilSend/core/network/api_repository.dart';
import 'package:bilSend/common/widgets/bottom_nav_bar.dart';
import 'package:bilSend/common/widgets/circle_icon_button.dart';
import 'package:bilSend/common/widgets/primary_button.dart';
import 'package:bilSend/data/database/database_helper.dart';
import 'package:bilSend/data/models/company_info.dart';
import 'package:bilSend/data/models/transaction_model.dart';
import 'package:bilSend/core/utils/currency_formatter.dart';
import 'receipt_pdf_service.dart';

class ReceiptScreen extends StatelessWidget {
  const ReceiptScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final args = Get.arguments as Map? ?? {};
    final transactionId = args['transactionId'] as int?;
    // The sender's own copy shows the full breakdown (amount sent, charge,
    // amount received). The copy staff print for the beneficiary to sign
    // should only show what the beneficiary is actually getting.
    final forBeneficiary = args['forBeneficiary'] == true;

    return Scaffold(
      body: SafeArea(
        child: FutureBuilder<List<dynamic>>(
          future: Future.wait([
            transactionId != null
                ? DatabaseHelper().getTransactionById(transactionId)
                : Future.value(null),
            ApiRepository().getCompanyInfo(),
          ]),
          builder: (context, snapshot) {
            if (snapshot.connectionState != ConnectionState.done) {
              return const Center(child: CircularProgressIndicator());
            }
            final txn = snapshot.data?[0] as TransactionModel?;
            final companyInfo = (snapshot.data?[1] as List<CompanyInfo>?) ?? const <CompanyInfo>[];
            if (txn == null) {
              return const Center(child: Text('Receipt not found'));
            }
            return _buildContent(context, txn, companyInfo, forBeneficiary);
          },
        ),
      ),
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

  Widget _buildContent(
      BuildContext context, TransactionModel txn, List<CompanyInfo> companyInfo, bool forBeneficiary) {
    String? contactFor(String type) {
      for (final info in companyInfo) {
        if (info.type == type && info.content.trim().isNotEmpty) return info.content.trim();
      }
      return null;
    }

    final phone = contactFor('phone');
    final email = contactFor('email');
    final address = contactFor('address');
    final hasContact = phone != null || email != null || address != null;

    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Column(
        children: [
          Row(
            children: [
              CircleIconButton(icon: Icons.chevron_left, onPressed: () => Get.back()),
              const Spacer(),
              const Text('Receipt', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
              const Spacer(),
              CircleIconButton(
                icon: Icons.ios_share,
                onPressed: () => ReceiptPdfService.generateAndShare(
                  txn,
                  companyInfo: companyInfo,
                  forBeneficiary: forBeneficiary,
                ),
              ),
            ],
          ),
          const SizedBox(height: 24),
          Container(
            width: 72,
            height: 72,
            decoration: BoxDecoration(
              color: AppColors.statusMoneyReceived.withValues(alpha: 0.12),
              shape: BoxShape.circle,
            ),
            child: const Icon(Icons.check, color: AppColors.statusMoneyReceived, size: 36),
          ),
          const SizedBox(height: 14),
          Text('Delivered to ${txn.receiverName}',
              style: const TextStyle(color: AppColors.statusMoneyReceived, fontWeight: FontWeight.bold)),
          const SizedBox(height: 10),
          Text('${txn.currency} ${formatAmount(forBeneficiary ? txn.netAmount : txn.amount)}',
              style: const TextStyle(fontSize: 34, fontWeight: FontWeight.bold)),
          const SizedBox(height: 6),
          Text(
            '${txn.confirmedAt.day}/${txn.confirmedAt.month}/${txn.confirmedAt.year} · '
            '${txn.confirmedAt.hour.toString().padLeft(2, '0')}:${txn.confirmedAt.minute.toString().padLeft(2, '0')}',
            style: TextStyle(color: AppColors.textSecondaryFor(context)),
          ),
          const SizedBox(height: 24),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(color: Theme.of(context).cardColor, borderRadius: BorderRadius.circular(18)),
            child: Column(
              children: [
                _detailRow(context, 'Reference', txn.transactionReference),
                _detailRow(context, 'From', txn.senderName),
                _detailRow(context, 'Receiver phone', txn.receiverContact ?? '-'),
                if (!forBeneficiary) ...[
                  _detailRow(context, 'Amount sent', '${txn.currency} ${formatAmount(txn.amount)}'),
                  _detailRow(context, 'Charge', '${txn.currency} ${formatAmount(txn.chargeAmount)}'),
                ],
                _detailRow(context, '${txn.receiverName} received', '${txn.currency} ${formatAmount(txn.netAmount)}', bold: true),
              ],
            ),
          ),
          if (hasContact) ...[
            const SizedBox(height: 16),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(color: Theme.of(context).cardColor, borderRadius: BorderRadius.circular(18)),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Need help?', style: TextStyle(fontWeight: FontWeight.bold, color: AppColors.textPrimaryFor(context))),
                  const SizedBox(height: 8),
                  if (phone != null) _detailRow(context, 'Phone', phone),
                  if (email != null) _detailRow(context, 'Email', email),
                  if (address != null) _detailRow(context, 'Address', address),
                ],
              ),
            ),
          ],
          const SizedBox(height: 20),
          PrimaryButton(
            label: 'Download receipt',
            icon: Icons.file_download_outlined,
            onPressed: () => ReceiptPdfService.generateAndShare(
              txn,
              companyInfo: companyInfo,
              forBeneficiary: forBeneficiary,
            ),
          ),
        ],
      ),
    );
  }

  Widget _detailRow(BuildContext context, String label, String value, {bool bold = false}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: TextStyle(color: bold ? AppColors.textPrimaryFor(context) : AppColors.textSecondaryFor(context), fontWeight: bold ? FontWeight.bold : FontWeight.normal)),
          Text(value, style: TextStyle(fontWeight: bold ? FontWeight.bold : FontWeight.w600)),
        ],
      ),
    );
  }
}
