enum NotificationKind { statusUpdate, news, message }

class NotificationItem {
  final String sourceType;
  final String sourceId;
  final NotificationKind kind;
  final String title;
  final String body;
  final String metaLabel;
  final DateTime timestamp;
  final bool isRead;

  NotificationItem({
    required this.sourceType,
    required this.sourceId,
    required this.kind,
    required this.title,
    required this.body,
    required this.metaLabel,
    required this.timestamp,
    required this.isRead,
  });

  NotificationItem copyWith({bool? isRead}) {
    return NotificationItem(
      sourceType: sourceType,
      sourceId: sourceId,
      kind: kind,
      title: title,
      body: body,
      metaLabel: metaLabel,
      timestamp: timestamp,
      isRead: isRead ?? this.isRead,
    );
  }
}
