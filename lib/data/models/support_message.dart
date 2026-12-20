/// One message in a [SupportConversation] -- from the user or the Bil
/// Assistant chatbot.
class SupportMessage {
  const SupportMessage({
    required this.id,
    required this.sender,
    required this.body,
    required this.createdAt,
  });

  final int id;
  final String sender;
  final String body;
  final String createdAt;

  bool get isUser => sender == 'user';

  factory SupportMessage.fromJson(Map<String, dynamic> json) {
    return SupportMessage(
      id: json['id'] as int,
      sender: json['sender'] as String? ?? 'bot',
      body: json['body'] as String? ?? '',
      createdAt: json['created_at'] as String? ?? '',
    );
  }
}
