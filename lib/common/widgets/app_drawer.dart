import 'package:flutter/material.dart';
import 'package:get/get.dart';

import 'package:bilSend/core/theme/app_colors.dart';
import 'package:bilSend/core/theme/theme_controller.dart';
import 'package:bilSend/features/auth/login/forgot_password.dart';
import 'package:bilSend/features/client/guide/transactions_screen.dart';
import 'package:bilSend/features/client/home/client_home_controller.dart';
import 'package:bilSend/features/client/notifications/notifications_screen.dart';
import 'package:bilSend/features/client/receivers/saved_receivers_screen.dart';
import 'app_avatar.dart';
import 'confirm_dialog.dart';

/// Shared secondary-navigation drawer, opened from the hamburger icon on the
/// client home screen. Houses the less-frequently-used actions that used to
/// crowd the Profile screen (saved receivers, reset password, app guide,
/// dark theme) so Profile itself stays to core account info.
class AppDrawer extends StatelessWidget {
  const AppDrawer({super.key});

  @override
  Widget build(BuildContext context) {
    final controller = Get.find<ClientHomeController>();
    final themeController = Get.find<ThemeController>();

    return Drawer(
      width: MediaQuery.of(context).size.width * 0.82,
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      child: Column(
        children: [
          _buildHeader(context, controller),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 20, 16, 8),
              children: [
                _sectionLabel(context, 'ACCOUNT'),
                _menuCard([
                  _menuTile(
                    context,
                    icon: Icons.people_outline,
                    label: 'Saved receivers',
                    onTap: () {
                      Get.back();
                      Get.to(() => const SavedReceiversScreen());
                    },
                  ),
                  _menuDivider(),
                  _menuTile(
                    context,
                    icon: Icons.lock_outline,
                    label: 'Reset Password',
                    onTap: () {
                      Get.back();
                      Get.to(() => const ForgetPassword());
                    },
                  ),
                ]),
                const SizedBox(height: 20),
                _sectionLabel(context, 'PREFERENCES'),
                _menuCard([
                  _menuTile(
                    context,
                    icon: Icons.notifications_none,
                    label: 'Notifications',
                    onTap: () {
                      Get.back();
                      Get.to(() => const NotificationsScreen());
                    },
                  ),
                  _menuDivider(),
                  Obx(() => _switchTile(
                        context,
                        icon: Icons.dark_mode_outlined,
                        label: 'Dark theme',
                        value: themeController.isDarkTheme,
                        onChanged: (_) => themeController.toggleTheme(),
                      )),
                ]),
                const SizedBox(height: 20),
                _sectionLabel(context, 'SUPPORT'),
                _menuCard([
                  _menuTile(
                    context,
                    icon: Icons.receipt_long_outlined,
                    label: 'Transactions',
                    onTap: () {
                      Get.back();
                      Get.to(() => const TransactionsScreen());
                    },
                  ),
                ]),
              ],
            ),
          ),
          _buildLogout(context, controller),
          Padding(
            padding: const EdgeInsets.only(bottom: 16, top: 4),
            child: Text(
              'BilSend · v1.0',
              style: TextStyle(color: AppColors.textSecondaryFor(context), fontSize: 11),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildHeader(BuildContext context, ClientHomeController controller) {
    return Container(
      width: double.infinity,
      padding: EdgeInsets.fromLTRB(20, MediaQuery.of(context).padding.top + 24, 20, 24),
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          colors: [AppColors.primaryDark, Color(0xFF0E3E3A)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.only(bottomRight: Radius.circular(28)),
      ),
      child: Obx(() => Row(
            children: [
              Container(
                padding: const EdgeInsets.all(3),
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(color: Colors.white.withValues(alpha: 0.4), width: 1.5),
                ),
                child: AppAvatar(
                  name: controller.currentUserName.value.isNotEmpty
                      ? controller.currentUserName.value
                      : 'A',
                  imageUrl: controller.profileImage.value,
                  radius: 28,
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      controller.currentUserName.value.isNotEmpty
                          ? controller.currentUserName.value
                          : 'there',
                      style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 17, color: Colors.white),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 2),
                    if (controller.currentUserEmail.value.isNotEmpty)
                      Text(
                        controller.currentUserEmail.value,
                        style: const TextStyle(color: Colors.white70, fontSize: 12.5),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                  ],
                ),
              ),
            ],
          )),
    );
  }

  Widget _sectionLabel(BuildContext context, String label) {
    return Padding(
      padding: const EdgeInsets.only(left: 6, bottom: 8),
      child: Text(
        label,
        style: TextStyle(
          fontSize: 11.5,
          fontWeight: FontWeight.bold,
          letterSpacing: 0.6,
          color: AppColors.textSecondaryFor(context),
        ),
      ),
    );
  }

  Widget _menuCard(List<Widget> children) {
    return Builder(
      builder: (context) => Container(
        decoration: BoxDecoration(
          color: Theme.of(context).cardColor,
          borderRadius: BorderRadius.circular(16),
        ),
        child: Column(children: children),
      ),
    );
  }

  Widget _menuDivider() => const Divider(height: 1, indent: 56);

  Widget _menuTile(
    BuildContext context, {
    required IconData icon,
    required String label,
    required VoidCallback onTap,
    Color? accentColor,
  }) {
    final color = accentColor ?? AppColors.primary;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        child: Row(
          children: [
            Container(
              width: 34,
              height: 34,
              decoration: BoxDecoration(
                color: color.withValues(alpha: 0.12),
                shape: BoxShape.circle,
              ),
              child: Icon(icon, color: color, size: 18),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Text(
                label,
                style: TextStyle(
                  fontWeight: FontWeight.w600,
                  fontSize: 14.5,
                  color: accentColor ?? AppColors.textPrimaryFor(context),
                ),
              ),
            ),
            Icon(Icons.chevron_right, size: 18, color: AppColors.textSecondaryFor(context)),
          ],
        ),
      ),
    );
  }

  Widget _switchTile(
    BuildContext context, {
    required IconData icon,
    required String label,
    required bool value,
    required ValueChanged<bool> onChanged,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      child: Row(
        children: [
          Container(
            width: 34,
            height: 34,
            decoration: BoxDecoration(
              color: AppColors.primary.withValues(alpha: 0.12),
              shape: BoxShape.circle,
            ),
            child: Icon(icon, color: AppColors.primary, size: 18),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Text(
              label,
              style: TextStyle(fontWeight: FontWeight.w600, fontSize: 14.5, color: AppColors.textPrimaryFor(context)),
            ),
          ),
          Switch(value: value, activeColor: AppColors.primary, onChanged: onChanged),
        ],
      ),
    );
  }

  Widget _buildLogout(BuildContext context, ClientHomeController controller) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: () async {
          final confirmed = await showConfirmDialog(
            title: 'Log out',
            message: 'Are you sure you want to log out?',
            confirmLabel: 'Log out',
            isDestructive: true,
          );
          if (!confirmed) return;
          Get.back(); // close the drawer
          Get.dialog(
            const Center(child: CircularProgressIndicator()),
            barrierDismissible: false,
          );
          await controller.logout();
        },
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
          decoration: BoxDecoration(
            color: Colors.red.withValues(alpha: 0.08),
            borderRadius: BorderRadius.circular(16),
          ),
          child: Row(
            children: [
              Container(
                width: 34,
                height: 34,
                decoration: BoxDecoration(color: Colors.red.withValues(alpha: 0.12), shape: BoxShape.circle),
                child: const Icon(Icons.logout, color: Colors.red, size: 18),
              ),
              const SizedBox(width: 14),
              const Text('Log out', style: TextStyle(fontWeight: FontWeight.w600, fontSize: 14.5, color: Colors.red)),
            ],
          ),
        ),
      ),
    );
  }
}
