import 'dart:io';

import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:image_picker/image_picker.dart';

import 'package:bilSend/core/routing/app_pages.dart';
import 'package:bilSend/core/theme/app_colors.dart';
import 'package:bilSend/common/widgets/app_toast.dart';
import 'package:bilSend/common/widgets/bottom_nav_bar.dart';
import 'package:bilSend/common/widgets/circle_icon_button.dart';
import 'package:bilSend/common/widgets/primary_button.dart';
import 'package:bilSend/core/utils/currency_formatter.dart';
import 'send_money_controller.dart';

class SendProofScreen extends StatelessWidget {
  const SendProofScreen({super.key});

  static bool _isPicking = false;

  Future<void> _pickImage(SendMoneyController controller, ImageSource source) async {
    if (_isPicking) return;
    _isPicking = true;
    try {
      final picker = ImagePicker();
      final file = await picker.pickImage(source: source, imageQuality: 85);
      if (file != null) {
        controller.setImagePath(file.path);
      }
    } catch (e) {
      Get.snackbar(
        'Could not open ${source == ImageSource.camera ? 'camera' : 'gallery'}',
        'Please try again.',
        backgroundColor: Colors.red,
        colorText: Colors.white,
      );
    } finally {
      _isPicking = false;
    }
  }

  @override
  Widget build(BuildContext context) {
    final controller = Get.find<SendMoneyController>();

    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 0),
              child: Row(
                children: [
                  CircleIconButton(icon: Icons.chevron_left, onPressed: () => Get.back()),
                  const Spacer(),
                  Text('2 of 2', style: TextStyle(color: AppColors.textSecondaryFor(context))),
                ],
              ),
            ),
            const SizedBox(height: 8),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: LinearProgressIndicator(
                value: 1,
                minHeight: 4,
                backgroundColor: const Color(0xFFE2E8F0),
                valueColor: const AlwaysStoppedAnimation(AppColors.primary),
                borderRadius: BorderRadius.circular(4),
              ),
            ),
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(20, 20, 20, 24),
                child: Obx(() => Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Add your payment screenshot',
                          style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
                        ),
                        const SizedBox(height: 16),
                        Container(
                          padding: const EdgeInsets.all(14),
                          decoration: BoxDecoration(
                            color: Theme.of(context).cardColor,
                            borderRadius: BorderRadius.circular(16),
                          ),
                          child: Text(
                            '${controller.selectedCountry.value?.code ?? ''} ${formatAmount(controller.amount.value)} to '
                            '${controller.receiverDisplayName}',
                            style: const TextStyle(fontWeight: FontWeight.bold),
                          ),
                        ),
                        const SizedBox(height: 20),
                        Row(
                          children: [
                            Expanded(
                              child: _PickTile(
                                dark: true,
                                icon: Icons.camera_alt_outlined,
                                title: 'Camera',
                                subtitle: 'Photograph a receipt',
                                onTap: () => _pickImage(controller, ImageSource.camera),
                              ),
                            ),
                            const SizedBox(width: 14),
                            Expanded(
                              child: _PickTile(
                                dark: false,
                                icon: Icons.image_outlined,
                                title: 'Gallery',
                                subtitle: 'Pick a screenshot',
                                onTap: () => _pickImage(controller, ImageSource.gallery),
                              ),
                            ),
                          ],
                        ),
                        if (controller.imagePath.value.isNotEmpty) ...[
                          const SizedBox(height: 14),
                          Row(
                            children: [
                              ClipRRect(
                                borderRadius: BorderRadius.circular(10),
                                child: Image.file(
                                  File(controller.imagePath.value),
                                  width: 48,
                                  height: 48,
                                  fit: BoxFit.cover,
                                ),
                              ),
                              const SizedBox(width: 10),
                              const Icon(Icons.check_circle, color: AppColors.statusMoneyReceived, size: 18),
                              const SizedBox(width: 6),
                              const Expanded(
                                child: Text('Screenshot attached', style: TextStyle(color: AppColors.statusMoneyReceived)),
                              ),
                              IconButton(
                                icon: Icon(Icons.close, size: 18, color: AppColors.textSecondaryFor(context)),
                                onPressed: () => controller.setImagePath(''),
                              ),
                            ],
                          ),
                        ],
                        const SizedBox(height: 24),
                        Container(
                          padding: const EdgeInsets.all(16),
                          decoration: BoxDecoration(
                            color: Theme.of(context).cardColor,
                            borderRadius: BorderRadius.circular(16),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text('For a quick check, make sure we can see:',
                                  style: TextStyle(fontWeight: FontWeight.bold)),
                              const SizedBox(height: 14),
                              Row(
                                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                children: const [
                                  _ChecklistItem(icon: Icons.attach_money, label: 'The amount'),
                                  _ChecklistItem(icon: Icons.calendar_today, label: 'The date'),
                                  _ChecklistItem(icon: Icons.person_outline, label: 'Who was paid'),
                                ],
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 20),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(Icons.lock_outline, size: 16, color: AppColors.textSecondaryFor(context)),
                            const SizedBox(width: 6),
                            Text('Encrypted · only BilSend staff can see it',
                                style: TextStyle(color: AppColors.textSecondaryFor(context), fontSize: 12)),
                          ],
                        ),
                        const SizedBox(height: 24),
                        PrimaryButton(
                          label: controller.imagePath.value.isEmpty
                              ? 'Add a screenshot to continue'
                              : 'Submit',
                          isLoading: controller.isSubmitting.value,
                          onPressed: controller.imagePath.value.isEmpty
                              ? null
                              : () async {
                                  final proof = await controller.submit();
                                  if (proof != null) {
                                    AppToast.success('Payment proof submitted — we\'ll keep you updated.');
                                    Get.offNamed(
                                      Routes.TRANSACTION_DETAIL,
                                      arguments: {'proofId': proof.id},
                                    );
                                  } else {
                                    AppToast.error('Upload failed. Please try again.');
                                  }
                                },
                        ),
                      ],
                    )),
              ),
            ),
          ],
        ),
      ),
      bottomNavigationBar: ClientBottomNavBar(
        currentIndex: 0,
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
}

class _PickTile extends StatelessWidget {
  final bool dark;
  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  const _PickTile({
    required this.dark,
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(20),
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 26),
        decoration: BoxDecoration(
          color: dark ? AppColors.primaryDark : Theme.of(context).cardColor,
          borderRadius: BorderRadius.circular(20),
          border: dark ? null : Border.all(color: const Color(0xFFCBD5E1), style: BorderStyle.solid),
        ),
        child: Column(
          children: [
            Icon(icon, color: dark ? Colors.white : AppColors.primary, size: 28),
            const SizedBox(height: 10),
            Text(title,
                style: TextStyle(
                    color: dark ? Colors.white : AppColors.textPrimaryFor(context),
                    fontWeight: FontWeight.bold)),
            const SizedBox(height: 2),
            Text(subtitle,
                style: TextStyle(
                    color: dark ? Colors.white70 : AppColors.textSecondaryFor(context), fontSize: 12)),
          ],
        ),
      ),
    );
  }
}

class _ChecklistItem extends StatelessWidget {
  final IconData icon;
  final String label;

  const _ChecklistItem({required this.icon, required this.label});

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        CircleAvatar(
          radius: 18,
          backgroundColor: AppColors.backgroundFor(context),
          child: Icon(icon, size: 18, color: AppColors.primary),
        ),
        const SizedBox(height: 6),
        Text(label, style: TextStyle(fontSize: 11, color: AppColors.textSecondaryFor(context))),
      ],
    );
  }
}
