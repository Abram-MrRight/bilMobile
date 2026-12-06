import 'package:get/get.dart';
import 'package:bilSend/core/network/api_repository.dart';
import 'package:bilSend/data/database/database_helper.dart';
import 'package:bilSend/data/models/notification_item.dart';
import 'package:bilSend/data/models/status_update.dart';

class NotificationsController extends GetxController {
  final ApiRepository apiRepository;

  NotificationsController({required this.apiRepository});

  final RxList<NotificationItem> items = <NotificationItem>[].obs;
  final RxBool isLoading = false.obs;

  int get unreadCount => items.where((item) => !item.isRead).length;

  @override
  void onInit() {
    super.onInit();
    load();
  }

  Future<void> load() async {
    isLoading.value = true;
    try {
      final announcements = await DatabaseHelper().getLocalAnnouncements();

      List<StatusUpdate> statusUpdates = [];
      try {
        final raw = await apiRepository.fetchProofUpdates();
        statusUpdates = raw.map((json) => StatusUpdate.fromJson(json)).toList();
      } catch (_) {
        // Offline or no updates yet — show announcements only.
      }

      final readKeys = await DatabaseHelper().getReadNotificationKeys();

      final merged = <NotificationItem>[
        ...announcements.map((a) => NotificationItem(
              sourceType: 'announcement',
              sourceId: a.id.toString(),
              kind: NotificationKind.news,
              title: a.title,
              body: a.description,
              metaLabel: 'News · BilSend',
              timestamp: a.createdAt,
              isRead: readKeys.contains('announcement:${a.id}'),
            )),
        ...statusUpdates.map((s) => NotificationItem(
              sourceType: 'status_update',
              sourceId: s.id.toString(),
              kind: NotificationKind.statusUpdate,
              title: _titleForStatus(s.status),
              body: s.statusNote?.isNotEmpty == true
                  ? s.statusNote!
                  : _titleForStatus(s.status),
              metaLabel: 'Status update · BilSend staff',
              timestamp: s.updatedAt ?? s.createdAt ?? DateTime.now(),
              isRead: readKeys.contains('status_update:${s.id}'),
            )),
      ];

      merged.sort((a, b) => b.timestamp.compareTo(a.timestamp));
      items.assignAll(merged);
    } finally {
      isLoading.value = false;
    }
  }

  String _titleForStatus(String status) {
    switch (status) {
      case 'pending':
        return 'Proof submitted';
      case 'money_received':
        return 'Money received';
      case 'receiver_contacted':
        return 'Receiver contacted';
      case 'money_delivered':
        return 'Money delivered';
      case 'rejected':
        return 'Proof rejected';
      default:
        return 'Status update';
    }
  }

  Future<void> markAllRead() async {
    final unread = items.where((item) => !item.isRead).toList();
    if (unread.isEmpty) return;

    await DatabaseHelper().markAllNotificationsRead(
      unread.map((item) => {'type': item.sourceType, 'id': item.sourceId}).toList(),
    );

    items.assignAll(items.map((item) => item.copyWith(isRead: true)).toList());
  }
}
