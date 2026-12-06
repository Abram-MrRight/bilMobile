import 'package:flutter/material.dart';
import 'package:get/get.dart';

import 'package:bilSend/core/routing/app_pages.dart';
import 'package:bilSend/core/theme/app_colors.dart';
import 'package:bilSend/core/theme/theme_controller.dart';
import 'package:bilSend/common/widgets/admin_bottom_nav_bar.dart';
import 'package:bilSend/common/widgets/app_avatar.dart';
import 'package:bilSend/common/widgets/confirm_dialog.dart';
import 'package:bilSend/features/admin/home/admin_home_controller.dart';

class AdminProfileScreen extends StatelessWidget {
  const AdminProfileScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final controller = Get.find<AdminHomeController>();
    final themeController = Get.find<ThemeController>();

    return Scaffold(
      body: SafeArea(
        child: Obx(() => ListView(
              padding: const EdgeInsets.all(20),
              children: [
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(color: Theme.of(context).cardColor, borderRadius: BorderRadius.circular(18)),
                  child: Row(
                    children: [
                      AppAvatar(
                        name: controller.currentUserName.value.isNotEmpty ? controller.currentUserName.value : 'A',
                        imageUrl: controller.profileImage.value,
                        radius: 28,
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(controller.currentUserName.value, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 17)),
                            Text('BilSend staff', style: TextStyle(color: AppColors.textSecondaryFor(context), fontSize: 13)),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 20),
                Container(
                  decoration: BoxDecoration(color: Theme.of(context).cardColor, borderRadius: BorderRadius.circular(18)),
                  child: SwitchListTile(
                    title: const Text('Dark theme'),
                    value: themeController.isDarkTheme,
                    activeColor: AppColors.primary,
                    onChanged: (_) => themeController.toggleTheme(),
                  ),
                ),
                const SizedBox(height: 24),
                OutlinedButton(
                  onPressed: () async {
                    final confirmed = await showConfirmDialog(
                      title: 'Log out',
                      message: 'Are you sure you want to log out?',
                      confirmLabel: 'Log out',
                      isDestructive: true,
                    );
                    if (!confirmed) return;
                    Get.dialog(
                      const Center(child: CircularProgressIndicator()),
                      barrierDismissible: false,
                    );
                    await controller.logout();
                  },
                  style: OutlinedButton.styleFrom(
                    foregroundColor: Colors.red,
                    side: const BorderSide(color: Colors.red),
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                  ),
                  child: const Text('Log out', style: TextStyle(fontWeight: FontWeight.bold)),
                ),
              ],
            )),
      ),
      bottomNavigationBar: AdminBottomNavBar(
        currentIndex: 2,
        onTap: (index) {
          if (index == 0) {
            Get.offNamed(Routes.ADMININBOX);
          } else if (index == 1) {
            Get.offNamed(Routes.ADMINTRANSACTIONS);
          }
        },
      ),
    );
  }
}
