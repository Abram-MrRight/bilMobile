import 'package:flutter/material.dart';

import '../../../core/network/api_repository.dart';
import '../../../core/theme/app_colors.dart';
import '../../../data/models/support_conversation.dart';

/// Opens the Bil Assistant as a half-height modal sheet, not a full screen
/// -- reads like a real chat widget popping up over whatever the viewer
/// was doing. Dismissing it any way (swipe down, tap outside, the close
/// button) discards the conversation entirely -- there's no memory across
/// opens by design.
Future<void> showSupportChatSheet(BuildContext context) {
  return showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (context) => const _SupportChatSheet(),
  );
}

class _SupportChatSheet extends StatefulWidget {
  const _SupportChatSheet();

  @override
  State<_SupportChatSheet> createState() => _SupportChatSheetState();
}

class _SupportChatSheetState extends State<_SupportChatSheet> {
  final _apiRepository = ApiRepository();
  final _controller = TextEditingController();
  final _scrollController = ScrollController();

  SupportConversation? _conversation;
  bool _isSending = false;
  String? _error;

  @override
  void dispose() {
    _controller.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  void _send() {
    final text = _controller.text.trim();
    if (text.isEmpty) return;
    _controller.clear();
    _sendText(text);
  }

  Future<void> _sendText(String text) async {
    if (_isSending) return;
    setState(() {
      _isSending = true;
      _error = null;
    });
    try {
      final conversation = _conversation;
      final result = conversation == null
          ? await _apiRepository.startSupportConversation(text)
          : await _apiRepository.addSupportMessage(
              conversationId: conversation.id,
              body: text,
            );
      if (!mounted) return;
      setState(() {
        _conversation = result;
        _isSending = false;
      });
      _scrollToEndSoon();
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _isSending = false;
        _error = e.toString().replaceFirst('Exception: ', '');
      });
    }
  }

  void _scrollToEndSoon() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!_scrollController.hasClients) return;
      _scrollController.animateTo(
        _scrollController.position.maxScrollExtent,
        duration: const Duration(milliseconds: 250),
        curve: Curves.easeOut,
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    final messages = _conversation?.messages ?? const [];
    final showQuickReplies = messages.isEmpty;
    final mq = MediaQuery.of(context);
    final sheetHeight = mq.size.height * 0.55 + mq.padding.bottom;

    return SizedBox(
      height: sheetHeight,
      child: Container(
        decoration: BoxDecoration(
          color: AppColors.surfaceFor(context),
          borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
        ),
        child: Column(
          children: [
            const SizedBox(height: 8),
            Container(
              width: 36,
              height: 4,
              decoration: BoxDecoration(
                color: AppColors.textSecondaryFor(context).withValues(alpha: 0.3),
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            _Header(onClose: () => Navigator.of(context).pop()),
            Expanded(
              child: ListView(
                controller: _scrollController,
                padding: const EdgeInsets.all(16),
                children: [
                  _BotBubble(
                    text:
                        "Hi! Ask me anything about sending money, receivers, "
                        "uploading proof of payment, or tracking a transfer.",
                    trailing: showQuickReplies
                        ? _QuickRepliesMenuButton(onSelect: _sendText)
                        : null,
                  ),
                  for (final message in messages)
                    message.isUser
                        ? _UserBubble(text: message.body)
                        : _BotBubble(text: message.body),
                  if (_isSending) const _TypingIndicator(),
                ],
              ),
            ),
            if (_error != null)
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
                child: Text(
                  _error!,
                  style: const TextStyle(color: Colors.red, fontSize: 12),
                ),
              ),
            _InputBar(
              controller: _controller,
              isSending: _isSending,
              onSend: _send,
              bottomInset: mq.padding.bottom,
            ),
          ],
        ),
      ),
    );
  }
}

class _Header extends StatelessWidget {
  const _Header({required this.onClose});

  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 4, 4),
      child: Row(
        children: [
          const _AssistantAvatar(size: 30),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              'Bil Assistant',
              style: TextStyle(
                fontWeight: FontWeight.w700,
                fontSize: 16,
                color: AppColors.textPrimaryFor(context),
              ),
              overflow: TextOverflow.ellipsis,
            ),
          ),
          IconButton(
            icon: const Icon(Icons.close_rounded),
            visualDensity: VisualDensity.compact,
            onPressed: onClose,
          ),
        ],
      ),
    );
  }
}

/// Primary-colored circle with a small green "online" dot.
class _AssistantAvatar extends StatelessWidget {
  const _AssistantAvatar({this.size = 38});

  final double size;

  @override
  Widget build(BuildContext context) {
    return Stack(
      clipBehavior: Clip.none,
      children: [
        Container(
          width: size,
          height: size,
          decoration: const BoxDecoration(
            shape: BoxShape.circle,
            color: AppColors.primary,
          ),
          child: Icon(
            Icons.smart_toy_rounded,
            color: Colors.white,
            size: size * 0.52,
          ),
        ),
        Positioned(
          right: -1,
          bottom: -1,
          child: Container(
            width: size * 0.32,
            height: size * 0.32,
            decoration: BoxDecoration(
              color: Colors.green,
              shape: BoxShape.circle,
              border: Border.all(
                color: AppColors.surfaceFor(context),
                width: 2,
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _UserBubble extends StatelessWidget {
  const _UserBubble({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: Alignment.centerRight,
      child: Container(
        margin: const EdgeInsets.only(bottom: 10),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        constraints: BoxConstraints(
          maxWidth: MediaQuery.of(context).size.width * 0.72,
        ),
        decoration: BoxDecoration(
          color: AppColors.primary,
          borderRadius: const BorderRadius.only(
            topLeft: Radius.circular(18),
            topRight: Radius.circular(18),
            bottomLeft: Radius.circular(18),
            bottomRight: Radius.circular(4),
          ),
        ),
        child: Text(text, style: const TextStyle(color: Colors.white)),
      ),
    );
  }
}

class _BotBubbleShell extends StatelessWidget {
  const _BotBubbleShell({required this.child, this.trailing});

  final Widget child;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: Alignment.centerLeft,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Padding(
            padding: EdgeInsets.only(top: 2, right: 8),
            child: _AssistantAvatar(size: 24),
          ),
          Flexible(
            child: Container(
              margin: const EdgeInsets.only(bottom: 10),
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              constraints: BoxConstraints(
                maxWidth: MediaQuery.of(context).size.width * 0.68,
              ),
              decoration: BoxDecoration(
                color: AppColors.backgroundFor(context),
                borderRadius: const BorderRadius.only(
                  topLeft: Radius.circular(4),
                  topRight: Radius.circular(18),
                  bottomLeft: Radius.circular(18),
                  bottomRight: Radius.circular(18),
                ),
              ),
              child: child,
            ),
          ),
          if (trailing != null)
            Padding(padding: const EdgeInsets.only(top: 2, left: 2), child: trailing),
        ],
      ),
    );
  }
}

class _BotBubble extends StatelessWidget {
  const _BotBubble({required this.text, this.trailing});

  final String text;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    return _BotBubbleShell(
      trailing: trailing,
      child: Text(
        text,
        style: TextStyle(color: AppColors.textPrimaryFor(context)),
      ),
    );
  }
}

class _QuickReply {
  const _QuickReply(this.icon, this.label, this.question);

  final IconData icon;
  final String label;
  final String question;
}

const _quickReplies = [
  _QuickReply(Icons.send_rounded, 'Send money', 'How do I send money?'),
  _QuickReply(Icons.group_outlined, 'Saved receivers', 'How do I add a receiver?'),
  _QuickReply(
    Icons.upload_file_outlined,
    'Upload proof',
    'How do I upload proof of payment?',
  ),
  _QuickReply(
    Icons.receipt_long_outlined,
    'Track a transfer',
    'How do I track my transfer?',
  ),
  _QuickReply(Icons.percent_rounded, 'Fees & rates', 'How much does it cost to send money?'),
];

/// Quick topics tucked behind a menu icon next to the welcome message,
/// instead of a standing list -- keeps the chat screen's first impression
/// clean.
class _QuickRepliesMenuButton extends StatelessWidget {
  const _QuickRepliesMenuButton({required this.onSelect});

  final ValueChanged<String> onSelect;

  @override
  Widget build(BuildContext context) {
    return PopupMenuButton<_QuickReply>(
      tooltip: 'Quick questions',
      icon: Icon(Icons.more_horiz_rounded, color: AppColors.textSecondaryFor(context)),
      padding: EdgeInsets.zero,
      splashRadius: 18,
      onSelected: (reply) => onSelect(reply.question),
      itemBuilder: (context) => [
        for (final reply in _quickReplies)
          PopupMenuItem(
            value: reply,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(reply.icon, size: 18, color: AppColors.primary),
                const SizedBox(width: 10),
                Text(reply.label),
              ],
            ),
          ),
      ],
    );
  }
}

/// Three dots pulsing in sequence -- "the assistant is typing".
class _TypingIndicator extends StatefulWidget {
  const _TypingIndicator();

  @override
  State<_TypingIndicator> createState() => _TypingIndicatorState();
}

class _TypingIndicatorState extends State<_TypingIndicator>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1000),
    )..repeat();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return _BotBubbleShell(
      child: AnimatedBuilder(
        animation: _controller,
        builder: (context, _) {
          return Row(
            mainAxisSize: MainAxisSize.min,
            children: List.generate(3, (i) {
              final t = (_controller.value + (2 - i) * 0.25) % 1.0;
              final scale = 0.55 + 0.45 * (1 - (2 * t - 1).abs());
              return Padding(
                padding: const EdgeInsets.symmetric(horizontal: 2),
                child: Transform.scale(
                  scale: scale,
                  child: Container(
                    width: 7,
                    height: 7,
                    decoration: BoxDecoration(
                      color: AppColors.textSecondaryFor(context),
                      shape: BoxShape.circle,
                    ),
                  ),
                ),
              );
            }),
          );
        },
      ),
    );
  }
}

class _InputBar extends StatelessWidget {
  const _InputBar({
    required this.controller,
    required this.isSending,
    required this.onSend,
    required this.bottomInset,
  });

  final TextEditingController controller;
  final bool isSending;
  final VoidCallback onSend;
  final double bottomInset;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.fromLTRB(16, 8, 16, 8 + bottomInset),
      decoration: BoxDecoration(
        color: AppColors.surfaceFor(context),
        border: Border(top: BorderSide(color: AppColors.textSecondaryFor(context).withValues(alpha: 0.15))),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          Expanded(
            child: Container(
              constraints: const BoxConstraints(maxHeight: 100),
              decoration: BoxDecoration(
                color: AppColors.backgroundFor(context),
                borderRadius: BorderRadius.circular(24),
              ),
              child: TextField(
                controller: controller,
                minLines: 1,
                maxLines: 3,
                textInputAction: TextInputAction.send,
                onSubmitted: (_) => onSend(),
                decoration: const InputDecoration(
                  hintText: 'Type a message…',
                  border: InputBorder.none,
                  contentPadding: EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                ),
              ),
            ),
          ),
          const SizedBox(width: 8),
          ValueListenableBuilder<TextEditingValue>(
            valueListenable: controller,
            builder: (context, value, _) {
              final enabled = value.text.trim().isNotEmpty && !isSending;
              return _SendButton(
                enabled: enabled,
                sending: isSending,
                onTap: enabled ? onSend : null,
              );
            },
          ),
        ],
      ),
    );
  }
}

class _SendButton extends StatelessWidget {
  const _SendButton({
    required this.enabled,
    required this.sending,
    required this.onTap,
  });

  final bool enabled;
  final bool sending;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 42,
      height: 42,
      child: Material(
        color: enabled ? AppColors.primary : AppColors.textSecondaryFor(context).withValues(alpha: 0.15),
        shape: const CircleBorder(),
        child: InkWell(
          customBorder: const CircleBorder(),
          onTap: onTap,
          child: Center(
            child: sending
                ? const SizedBox(
                    width: 17,
                    height: 17,
                    child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                  )
                : Icon(
                    Icons.send_rounded,
                    size: 19,
                    color: enabled ? Colors.white : AppColors.textSecondaryFor(context),
                  ),
          ),
        ),
      ),
    );
  }
}
