import 'support_message.dart';

/// A chat with the in-app Bil Assistant chatbot. Every conversation is
/// answered by the bot -- there's no in-app hand-off to a human; when the
/// bot can't help, its own reply points the user at WhatsApp support
/// instead (see Profile's "Chat with us on WhatsApp").
class SupportConversation {
  const SupportConversation({required this.id, required this.messages});

  final int id;
  final List<SupportMessage> messages;

  factory SupportConversation.fromJson(Map<String, dynamic> json) {
    return SupportConversation(
      id: json['id'] as int,
      messages: (json['messages'] as List? ?? [])
          .map((e) => SupportMessage.fromJson(e as Map<String, dynamic>))
          .toList(),
    );
  }
}
