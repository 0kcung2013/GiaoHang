part of 'order_contact_chat_sheet.dart';

class _ChatHeader extends StatelessWidget {
  const _ChatHeader({
    required this.counterpartName,
    required this.connected,
    required this.connectionFailed,
    required this.onClose,
    this.onReport,
  });

  final String counterpartName;
  final bool connected;
  final bool connectionFailed;
  final VoidCallback onClose;
  final VoidCallback? onReport;

  @override
  Widget build(BuildContext context) {
    final status = connectionFailed
        ? 'Mất kết nối'
        : connected
        ? 'Đang trực tuyến'
        : 'Đang kết nối...';
    final statusColor = connectionFailed
        ? MobileUiStyle.of(context).error
        : connected
        ? MobileUiStyle.of(context).success
        : MobileUiStyle.of(context).warning;
    return Container(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.lg,
        AppSpacing.md,
        AppSpacing.sm,
        AppSpacing.md,
      ),
      decoration: BoxDecoration(
        border: Border(
          bottom: BorderSide(color: MobileUiStyle.of(context).border),
        ),
      ),
      child: Row(
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: MobileUiStyle.of(context).info.withValues(alpha: 0.12),
              borderRadius: MobileUiStyle.of(context).radius.md,
            ),
            child: Icon(
              Icons.forum_rounded,
              color: MobileUiStyle.of(context).info,
              size: 23,
            ),
          ),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  counterpartName,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTextStyles.headingSmall.copyWith(
                    color: MobileUiStyle.of(context).textPrimary,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 2),
                Row(
                  children: [
                    Container(
                      width: 7,
                      height: 7,
                      decoration: BoxDecoration(
                        color: statusColor,
                        shape: BoxShape.circle,
                      ),
                    ),
                    const SizedBox(width: AppSpacing.xs),
                    Flexible(
                      child: Text(
                        status,
                        style: AppTextStyles.labelSmall.copyWith(
                          color: MobileUiStyle.of(context).textSecondary,
                          letterSpacing: 0,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          if (onReport != null)
            IconButton(
              key: const Key('order-chat-report'),
              onPressed: onReport,
              tooltip: OrderContactStrings.reportToSupport,
              icon: const Icon(Icons.flag_outlined),
            ),
          IconButton(
            onPressed: onClose,
            tooltip: 'Đóng chat',
            icon: const Icon(Icons.close_rounded),
          ),
        ],
      ),
    );
  }
}

class _MessageList extends StatelessWidget {
  const _MessageList({required this.messages, required this.currentUserId});

  final List<OrderContactMessage> messages;
  final String currentUserId;

  @override
  Widget build(BuildContext context) {
    if (messages.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.xl),
          child: Text(
            'Chọn một câu bên dưới để gửi nhanh.',
            textAlign: TextAlign.center,
            style: AppTextStyles.bodyMedium.copyWith(
              color: MobileUiStyle.of(context).textMuted,
            ),
          ),
        ),
      );
    }
    return ListView.separated(
      reverse: true,
      padding: const EdgeInsets.all(AppSpacing.lg),
      itemCount: messages.length,
      separatorBuilder: (_, _) => const SizedBox(height: AppSpacing.sm),
      itemBuilder: (context, reverseIndex) {
        final message = messages[messages.length - reverseIndex - 1];
        final isMine = message.senderId == currentUserId;
        return Align(
          alignment: isMine ? Alignment.centerRight : Alignment.centerLeft,
          child: Container(
            constraints: BoxConstraints(
              maxWidth: MediaQuery.sizeOf(context).width * 0.76,
            ),
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.md,
              vertical: AppSpacing.sm,
            ),
            decoration: BoxDecoration(
              color: isMine
                  ? MobileUiStyle.of(context).primary
                  : MobileUiStyle.of(context).bgLight,
              borderRadius: MobileUiStyle.of(context).radius.lg,
              border: isMine
                  ? null
                  : Border.all(color: MobileUiStyle.of(context).border),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: isMine
                  ? CrossAxisAlignment.end
                  : CrossAxisAlignment.start,
              children: [
                Text(
                  message.body,
                  style: AppTextStyles.bodyMedium.copyWith(
                    color: isMine
                        ? MobileUiStyle.of(context).textOnDark
                        : MobileUiStyle.of(context).textPrimary,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  formatOrderContactTime(message.sentAt),
                  style: AppTextStyles.labelSmall.copyWith(
                    color: isMine
                        ? MobileUiStyle.of(
                            context,
                          ).textOnDark.withValues(alpha: 0.68)
                        : MobileUiStyle.of(context).textMuted,
                    fontWeight: FontWeight.w500,
                    letterSpacing: 0,
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _QuickMessages extends StatelessWidget {
  const _QuickMessages({
    required this.title,
    required this.messages,
    required this.enabled,
    required this.onSend,
  });

  final String title;
  final List<String> messages;
  final bool enabled;
  final ValueChanged<String> onSend;

  @override
  Widget build(BuildContext context) {
    final compactHeight = MediaQuery.sizeOf(context).height < 600;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.lg,
        AppSpacing.md,
        AppSpacing.lg,
        AppSpacing.sm,
      ),
      decoration: BoxDecoration(
        color: MobileUiStyle.of(context).bgLight,
        border: Border(
          top: BorderSide(color: MobileUiStyle.of(context).border),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: AppTextStyles.labelSmall.copyWith(
              color: MobileUiStyle.of(context).textSecondary,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          if (compactHeight)
            SizedBox(
              height: 48,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                itemCount: messages.length,
                separatorBuilder: (_, _) =>
                    const SizedBox(width: AppSpacing.sm),
                itemBuilder: (context, index) => SizedBox(
                  width: MediaQuery.sizeOf(context).width * 0.68,
                  child: _QuickMessageButton(
                    message: messages[index],
                    enabled: enabled,
                    onSend: onSend,
                  ),
                ),
              ),
            )
          else
            ...messages.map(
              (message) => Padding(
                padding: const EdgeInsets.only(bottom: AppSpacing.sm),
                child: SizedBox(
                  width: double.infinity,
                  height: 48,
                  child: _QuickMessageButton(
                    message: message,
                    enabled: enabled,
                    onSend: onSend,
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _QuickMessageButton extends StatelessWidget {
  const _QuickMessageButton({
    required this.message,
    required this.enabled,
    required this.onSend,
  });

  final String message;
  final bool enabled;
  final ValueChanged<String> onSend;

  @override
  Widget build(BuildContext context) {
    return OutlinedButton.icon(
      onPressed: enabled ? () => onSend(message) : null,
      icon: const Icon(Icons.send_rounded, size: 17),
      label: Align(
        alignment: Alignment.centerLeft,
        child: Text(message, maxLines: 1, overflow: TextOverflow.ellipsis),
      ),
      style: OutlinedButton.styleFrom(
        foregroundColor: MobileUiStyle.of(context).primary,
        backgroundColor: MobileUiStyle.of(context).bgCard,
        side: BorderSide(color: MobileUiStyle.of(context).border),
        shape: RoundedRectangleBorder(
          borderRadius: MobileUiStyle.of(context).radius.md,
        ),
        textStyle: AppTextStyles.labelMedium,
      ),
    );
  }
}

class _MessageComposer extends StatelessWidget {
  const _MessageComposer({
    required this.controller,
    required this.enabled,
    required this.onSend,
  });

  final TextEditingController controller;
  final bool enabled;
  final VoidCallback onSend;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.lg,
          AppSpacing.sm,
          AppSpacing.lg,
          AppSpacing.md,
        ),
        child: Row(
          children: [
            Expanded(
              child: TextField(
                key: const Key('order-contact-message-field'),
                controller: controller,
                enabled: enabled,
                textInputAction: TextInputAction.send,
                onSubmitted: (_) => onSend(),
                decoration: InputDecoration(
                  hintText: 'Nhập tin nhắn khác',
                  filled: true,
                  fillColor: MobileUiStyle.of(context).bgLight,
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.md,
                    vertical: AppSpacing.sm,
                  ),
                  border: OutlineInputBorder(
                    borderRadius: MobileUiStyle.of(context).radius.full,
                    borderSide: BorderSide(
                      color: MobileUiStyle.of(context).border,
                    ),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: MobileUiStyle.of(context).radius.full,
                    borderSide: BorderSide(
                      color: MobileUiStyle.of(context).border,
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(width: AppSpacing.sm),
            IconButton.filled(
              onPressed: enabled ? onSend : null,
              tooltip: 'Gửi tin nhắn',
              style: IconButton.styleFrom(
                minimumSize: const Size(48, 48),
                backgroundColor: MobileUiStyle.of(context).accent,
                foregroundColor: MobileUiStyle.of(context).textOnAccent,
              ),
              icon: const Icon(Icons.send_rounded, size: 20),
            ),
          ],
        ),
      ),
    );
  }
}

class _ReadOnlyConversationNotice extends StatelessWidget {
  const _ReadOnlyConversationNotice({required this.assignmentChanged});

  final bool assignmentChanged;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      top: false,
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(AppSpacing.lg),
        decoration: BoxDecoration(
          color: MobileUiStyle.of(context).bgLight,
          border: Border(
            top: BorderSide(color: MobileUiStyle.of(context).border),
          ),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.lock_clock_rounded,
              size: 18,
              color: MobileUiStyle.of(context).textSecondary,
            ),
            const SizedBox(width: AppSpacing.sm),
            Flexible(
              child: Text(
                assignmentChanged
                    ? OrderContactStrings.assignmentChanged
                    : 'Đơn đã kết thúc · Chat chỉ đọc',
                textAlign: TextAlign.center,
                style: AppTextStyles.labelMedium.copyWith(
                  color: MobileUiStyle.of(context).textSecondary,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
