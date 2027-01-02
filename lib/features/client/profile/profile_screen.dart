import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:bilSend/core/routing/app_pages.dart';
import 'package:bilSend/core/theme/app_colors.dart';
import 'package:bilSend/common/widgets/app_avatar.dart';
import 'package:bilSend/common/widgets/bottom_nav_bar.dart';
import 'package:bilSend/common/widgets/confirm_dialog.dart';
import 'package:bilSend/features/client/guide/transactions_screen.dart';
import 'package:bilSend/features/client/home/client_home_controller.dart';
import 'account_settings_screen.dart';
import 'edit_profile_screen.dart';
// import '../support/support_chat_sheet.dart'; // chatbot disabled

class UserProfileScreen extends StatefulWidget {
  const UserProfileScreen({super.key});

  @override
  State<UserProfileScreen> createState() => _UserProfileScreenState();
}

class _UserProfileScreenState extends State<UserProfileScreen> {
  final ClientHomeController controller = Get.find<ClientHomeController>();

  static const _notificationsPrefKey = 'status_notifications_enabled';
  bool _notificationsEnabled = true;

  @override
  void initState() {
    super.initState();
    _loadNotificationPref();
  }

  Future<void> _loadNotificationPref() async {
    final prefs = await SharedPreferences.getInstance();
    setState(() => _notificationsEnabled = prefs.getBool(_notificationsPrefKey) ?? true);
  }

  Future<void> _toggleNotifications(bool value) async {
    setState(() => _notificationsEnabled = value);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_notificationsPrefKey, value);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Obx(() => ListView(
              padding: const EdgeInsets.all(20),
              children: [
                _buildHeaderCard(),
                const SizedBox(height: 20),
                _buildSectionLabel('PREFERENCES'),
                _buildSectionCard([
                  _buildToggleRow(
                    label: 'Status notifications',
                    value: _notificationsEnabled,
                    onChanged: _toggleNotifications,
                  ),
                  _buildDivider(),
                  _buildRow(icon: Icons.language, label: 'Language', trailing: Text('English', style: TextStyle(color: AppColors.textSecondaryFor(context))), onTap: () {}),
                ]),
                const SizedBox(height: 20),
                _buildSectionLabel('HELP'),
                _buildSectionCard([
                  // Chatbot disabled -- see support_chat_sheet.dart import above.
                  // _buildRow(
                  //   icon: Icons.smart_toy_outlined,
                  //   label: 'Chat with Bil Assistant',
                  //   onTap: () => showSupportChatSheet(context),
                  // ),
                  // _buildDivider(),
                  _buildRow(
                    icon: Icons.chat_bubble_outline,
                    label: 'Chat with us on WhatsApp',
                    trailing: controller.isLoading.value
                        ? const SizedBox(
                            height: 18,
                            width: 18,
                            child: CircularProgressIndicator(strokeWidth: 2.2),
                          )
                        : null,
                    onTap: controller.isLoading.value ? () {} : () => controller.launchWhatsAppDynamic(),
                  ),
                ]),
                const SizedBox(height: 20),
                _buildSectionLabel('ACCOUNT'),
                _buildSectionCard([
                  _buildRow(
                    icon: Icons.receipt_long_outlined,
                    label: 'Transactions',
                    onTap: () => Get.to(() => const TransactionsScreen()),
                  ),
                  _buildDivider(),
                  _buildRow(
                    icon: Icons.manage_accounts_outlined,
                    label: 'Account settings',
                    onTap: () => Get.to(() => const AccountSettingsScreen()),
                  ),
                ]),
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
                const SizedBox(height: 100),
              ],
            )),
      ),
      bottomNavigationBar: ClientBottomNavBar(
        currentIndex: 2,
        onTap: (index) {
          if (index == 0) {
            Get.offNamed(Routes.CLIENTHOMESCEEN);
          } else if (index == 1) {
            Get.offNamed(Routes.ACTIVITY);
          }
        },
      ),
    );
  }

  Widget _buildHeaderCard() {
    return Container(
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
                Text(controller.currentUserName.value,
                    style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 17)),
                Text(
                  [
                    if (controller.currentUserPhone.value.isNotEmpty) controller.currentUserPhone.value,
                    if (controller.currentUserLocation.value.isNotEmpty) controller.currentUserLocation.value,
                  ].join(' · '),
                  style: TextStyle(color: AppColors.textSecondaryFor(context), fontSize: 13),
                ),
              ],
            ),
          ),
          TextButton(
            onPressed: () => Get.to(() => const UserProfileEditScreen()),
            child: const Text('Edit', style: TextStyle(color: AppColors.primary, fontWeight: FontWeight.bold)),
          ),
        ],
      ),
    );
  }

  Widget _buildSectionLabel(String label) {
    return Padding(
      padding: const EdgeInsets.only(left: 4, bottom: 8),
      child: Text(label,
          style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: AppColors.textSecondaryFor(context), letterSpacing: 0.6)),
    );
  }

  Widget _buildSectionCard(List<Widget> children) {
    return Container(
      decoration: BoxDecoration(color: Theme.of(context).cardColor, borderRadius: BorderRadius.circular(18)),
      child: Column(children: children),
    );
  }

  Widget _buildDivider() => const Divider(height: 1, indent: 16, endIndent: 16);

  Widget _buildRow({required IconData icon, required String label, Widget? trailing, required VoidCallback onTap}) {
    return ListTile(
      leading: Icon(icon, color: AppColors.primary),
      title: Text(label),
      trailing: trailing ?? Icon(Icons.chevron_right, color: AppColors.textSecondaryFor(context)),
      onTap: onTap,
    );
  }

  Widget _buildToggleRow({required String label, required bool value, required ValueChanged<bool> onChanged}) {
    return SwitchListTile(
      title: Text(label),
      value: value,
      activeColor: AppColors.primary,
      onChanged: onChanged,
    );
  }
}
