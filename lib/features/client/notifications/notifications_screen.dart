import 'package:flutter/material.dart';
import 'package:get/get.dart';

import 'package:bilSend/core/routing/app_pages.dart';
import 'package:bilSend/core/theme/app_colors.dart';
import 'package:bilSend/common/widgets/bottom_nav_bar.dart';
import 'package:bilSend/common/widgets/circle_icon_button.dart';
import 'package:bilSend/data/models/notification_item.dart';
import 'notifications_controller.dart';

class NotificationsScreen extends StatelessWidget {
  const NotificationsScreen({super.key});

  IconData _iconFor(NotificationKind kind) {
    switch (kind) {
      case NotificationKind.statusUpdate:
        return Icons.check;
      case NotificationKind.news:
        return Icons.campaign;
      case NotificationKind.message:
        return Icons.chat_bubble_outline;
    }
  }

  Color _colorFor(NotificationKind kind) {
    switch (kind) {
      case NotificationKind.statusUpdate:
        return AppColors.statusMoneyReceived;
      case NotificationKind.news:
        return AppColors.accent;
      case NotificationKind.message:
        return const Color(0xFFF59E0B);
    }
  }

  String _timeAgo(DateTime date) {
    final diff = DateTime.now().difference(date);
    if (diff.inMinutes < 1) return 'now';
    if (diff.inMinutes < 60) return '${diff.inMinutes}m';
    if (diff.inHours < 24) return '${diff.inHours}h';
    return '${diff.inDays}d';
  }

  @override
  Widget build(BuildContext context) {
    final controller = Get.find<NotificationsController>();

    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 0),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  CircleIconButton(icon: Icons.chevron_left, onPressed: () => Get.back()),
                  const SizedBox(width: 4),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text('Notifications', style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold)),
                        Obx(() => Text('${controller.unreadCount} new from staff',
                            style: TextStyle(color: AppColors.textSecondaryFor(context)))),
                      ],
                    ),
                  ),
                  TextButton(
                    onPressed: () => controller.markAllRead(),
                    child: const Text('Mark all read'),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 8),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: Align(
                alignment: Alignment.centerLeft,
                child: Text('FROM BILSEND STAFF',
                    style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: AppColors.textSecondaryFor(context), letterSpacing: 0.6)),
              ),
            ),
            const SizedBox(height: 8),
            Expanded(
              child: Obx(() {
                if (controller.isLoading.value) {
                  return const Center(child: CircularProgressIndicator());
                }
                if (controller.items.isEmpty) {
                  return Center(child: Text('No notifications yet', style: TextStyle(color: AppColors.textSecondaryFor(context))));
                }
                return ListView.separated(
                  padding: const EdgeInsets.all(20),
                  itemCount: controller.items.length,
                  separatorBuilder: (_, __) => const Divider(height: 1),
                  itemBuilder: (context, index) {
                    final item = controller.items[index];
                    return Container(
                      color: item.isRead ? Colors.transparent : AppColors.backgroundFor(context),
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          CircleAvatar(
                            radius: 18,
                            backgroundColor: _colorFor(item.kind).withValues(alpha: 0.14),
                            child: Icon(_iconFor(item.kind), color: _colorFor(item.kind), size: 18),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(item.title, style: const TextStyle(fontWeight: FontWeight.bold)),
                                const SizedBox(height: 2),
                                Text(item.body, style: TextStyle(color: AppColors.textSecondaryFor(context))),
                                const SizedBox(height: 4),
                                Text(item.metaLabel,
                                    style: TextStyle(color: AppColors.textSecondaryFor(context), fontSize: 12)),
                              ],
                            ),
                          ),
                          const SizedBox(width: 8),
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.end,
                            children: [
                              Text(_timeAgo(item.timestamp), style: TextStyle(color: AppColors.textSecondaryFor(context), fontSize: 12)),
                              const SizedBox(height: 6),
                              if (!item.isRead)
                                Container(
                                  width: 8,
                                  height: 8,
                                  decoration: const BoxDecoration(color: Colors.red, shape: BoxShape.circle),
                                ),
                            ],
                          ),
                        ],
                      ),
                    );
                  },
                );
              }),
            ),
          ],
        ),
      ),
      bottomNavigationBar: ClientBottomNavBar(
        currentIndex: -1,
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
