import 'package:flutter/material.dart';
import '../../../../core/theme/mobile_ui_style.dart';
import 'package:giaohang_design/giaohang_design.dart';
import 'package:giaohang_domain/giaohang_domain.dart';
import '../../../../core/widgets/stored_media_image.dart';

class SupportChatMessages extends StatelessWidget {
  const SupportChatMessages({
    required this.messages,
    required this.requesterId,
    required this.scrollController,
    this.pendingBody,
    this.guidance,
    this.welcomeText,
    super.key,
  });

  final List<CaseMessage>? messages;
  final String requesterId;
  final ScrollController scrollController;
  final String? pendingBody;
  final String? guidance;
  final String? welcomeText;

  @override
  Widget build(BuildContext context) {
    final source = messages;
    // INSERT Realtime có thể lặp bản ghi đã có trong snapshot. Giữ riêng
    // các tin khác ID, kể cả khi người dùng cố ý gửi cùng nội dung.
    final items = source == null
        ? null
        : ({for (final message in source) message.id: message}.values.toList()
            ..sort((a, b) => a.createdAt.compareTo(b.createdAt)));
    if (items == null) {
      return ListView(
        controller: scrollController,
        padding: const EdgeInsets.all(AppSpacing.screenH),
        children: const [
          _ChatSkeleton(alignment: Alignment.centerLeft, width: 220),
          SizedBox(height: AppSpacing.md),
          _ChatSkeleton(alignment: Alignment.centerRight, width: 176),
          SizedBox(height: AppSpacing.md),
          _ChatSkeleton(alignment: Alignment.centerLeft, width: 192),
        ],
      );
    }

    return ListView(
      key: const Key('support-chat-message-list'),
      controller: scrollController,
      keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.screenH,
        AppSpacing.lg,
        AppSpacing.screenH,
        AppSpacing.xl2,
      ),
      children: [
        _WelcomeMessage(text: welcomeText),
        if (guidance != null)
          Padding(
            padding: const EdgeInsets.only(top: AppSpacing.md),
            child: Text(guidance!, style: AppTextStyles.bodyMedium),
          ),
        if (items.isNotEmpty) const SizedBox(height: AppSpacing.lg),
        for (var index = 0; index < items.length; index++) ...[
          if (_startsNewDay(items, index))
            _DateDivider(date: items[index].createdAt),
          _MessageBubble(
            message: items[index],
            mine:
                !items[index].isSystem && items[index].senderId == requesterId,
          ),
          if (index < items.length - 1) const SizedBox(height: AppSpacing.sm),
        ],
        if ((pendingBody ?? '').isNotEmpty) ...[
          if (items.isNotEmpty) const SizedBox(height: AppSpacing.sm),
          _PendingMessageBubble(body: pendingBody!),
        ],
      ],
    );
  }

  static bool _startsNewDay(List<CaseMessage> messages, int index) {
    if (index == 0) return true;
    final current = messages[index].createdAt;
    final previous = messages[index - 1].createdAt;
    return current.year != previous.year ||
        current.month != previous.month ||
        current.day != previous.day;
  }
}

class _WelcomeMessage extends StatelessWidget {
  const _WelcomeMessage({this.text});

  final String? text;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: 'Tin nhắn chào mừng từ CSKH',
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          const _SupportAvatar(),
          const SizedBox(width: AppSpacing.sm),
          Flexible(
            child: Container(
              padding: const EdgeInsets.all(AppSpacing.md),
              decoration: BoxDecoration(
                color: MobileUiStyle.of(context).bgCard,
                borderRadius: const BorderRadius.only(
                  topLeft: Radius.circular(16),
                  topRight: Radius.circular(16),
                  bottomRight: Radius.circular(16),
                  bottomLeft: Radius.circular(5),
                ),
                border: Border.all(color: MobileUiStyle.of(context).border),
              ),
              child: Text(
                text ??
                    'GiaoHang đang ở đây để hỗ trợ. Bạn hãy mô tả vấn đề, '
                        'CSKH sẽ phản hồi ngay trong cuộc trò chuyện.',
                style: AppTextStyles.bodyMedium.copyWith(
                  color: MobileUiStyle.of(context).textPrimary,
                ),
              ),
            ),
          ),
          const SizedBox(width: AppSpacing.xl4),
        ],
      ),
    );
  }
}

class _MessageBubble extends StatelessWidget {
  const _MessageBubble({required this.message, required this.mine});

  final CaseMessage message;
  final bool mine;

  @override
  Widget build(BuildContext context) {
    final label = message.isSystem
        ? DriverMonitoringStrings.systemAuthor
        : mine
        ? 'Bạn'
        : (message.senderName?.trim().isNotEmpty ?? false)
        ? message.senderName!
        : 'CSKH';
    final decodedText = CaseMessageContent.decode(message.body).text;
    final isAiHandoff = _isAiHandoffSummary(decodedText);
    return Semantics(
      label: '$label: $decodedText',
      child: Row(
        mainAxisAlignment: mine
            ? MainAxisAlignment.end
            : MainAxisAlignment.start,
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          if (!mine) ...[
            const _SupportAvatar(),
            const SizedBox(width: AppSpacing.sm),
          ] else
            SizedBox(width: isAiHandoff ? AppSpacing.lg : AppSpacing.xl4),
          Flexible(
            child: Column(
              crossAxisAlignment: mine
                  ? CrossAxisAlignment.end
                  : CrossAxisAlignment.start,
              children: [
                Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.xs,
                  ),
                  child: Text(
                    label,
                    style: AppTextStyles.labelSmall.copyWith(
                      color: MobileUiStyle.of(context).textMuted,
                    ),
                  ),
                ),
                const SizedBox(height: AppSpacing.xs),
                if (isAiHandoff)
                  _AiHandoffSummaryCard(text: decodedText)
                else
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.md,
                      vertical: AppSpacing.sm,
                    ),
                    decoration: BoxDecoration(
                      color: mine
                          ? MobileUiStyle.of(context).accent
                          : MobileUiStyle.of(context).bgCard,
                      borderRadius: BorderRadius.only(
                        topLeft: const Radius.circular(16),
                        topRight: const Radius.circular(16),
                        bottomLeft: Radius.circular(mine ? 16 : 5),
                        bottomRight: Radius.circular(mine ? 5 : 16),
                      ),
                      border: mine
                          ? null
                          : Border.all(color: MobileUiStyle.of(context).border),
                      boxShadow: mine ? null : AppShadow.subtle,
                    ),
                    child: _messageContent(
                      message.body,
                      AppTextStyles.bodyMedium.copyWith(
                        color: mine
                            ? MobileUiStyle.of(context).textOnAccent
                            : MobileUiStyle.of(context).textPrimary,
                      ),
                    ),
                  ),
                const SizedBox(height: AppSpacing.xs),
                Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.xs,
                  ),
                  child: Text(
                    _timeLabel(message.createdAt),
                    style: AppTextStyles.labelSmall.copyWith(
                      color: MobileUiStyle.of(context).textMuted,
                    ),
                  ),
                ),
              ],
            ),
          ),
          if (mine)
            const SizedBox(width: AppSpacing.sm)
          else
            const SizedBox(width: AppSpacing.xl4),
        ],
      ),
    );
  }

  static bool _isAiHandoffSummary(String text) =>
      text.contains('Nguồn: Chuyển từ Trợ lý AI') ||
      text.startsWith('[Chuyển từ Trợ lý AI');
}

class _AiHandoffSummaryCard extends StatelessWidget {
  const _AiHandoffSummaryCard({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    final style = MobileUiStyle.of(context);
    final rawLines = text
        .split('\n')
        .map((l) => l.trim())
        .where(
          (l) =>
              l.isNotEmpty &&
              !l.startsWith('[Chuyển từ Trợ lý AI') &&
              !l.contains('Nguồn: Chuyển từ Trợ lý AI'),
        )
        .toList();
    final headline = rawLines.isNotEmpty ? rawLines.first : text;
    final details = rawLines.length > 1 ? rawLines.sublist(1) : const <String>[];

    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: style.bgCard,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: style.accent.withValues(alpha: 0.45)),
        boxShadow: AppShadow.subtle,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.sm,
              vertical: 3,
            ),
            decoration: BoxDecoration(
              color: style.accentLight,
              borderRadius: AppRadius.full,
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  Icons.auto_awesome_rounded,
                  size: 13,
                  color: style.accentInk,
                ),
                const SizedBox(width: 4),
                Text(
                  'Tóm tắt từ Trợ lý AI',
                  style: AppTextStyles.labelSmall.copyWith(
                    color: style.accentInk,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          Text(
            headline,
            style: AppTextStyles.labelLarge.copyWith(
              color: style.textPrimary,
              height: 1.35,
            ),
          ),
          if (details.isNotEmpty) ...[
            const SizedBox(height: AppSpacing.sm),
            Divider(height: 1, color: style.border),
            const SizedBox(height: AppSpacing.sm),
            for (final line in details)
              Padding(
                padding: const EdgeInsets.only(bottom: 4),
                child: Text(
                  line.startsWith('• ') ? line.substring(2) : line,
                  style: AppTextStyles.bodySmall.copyWith(
                    color: style.textSecondary,
                    height: 1.4,
                  ),
                ),
              ),
          ],
        ],
      ),
    );
  }
}

class _PendingMessageBubble extends StatelessWidget {
  const _PendingMessageBubble({required this.body});

  final String body;

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: Alignment.centerRight,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          Container(
            constraints: const BoxConstraints(maxWidth: 280),
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.md,
              vertical: AppSpacing.sm,
            ),
            decoration: BoxDecoration(
              color: MobileUiStyle.of(context).accent.withValues(alpha: 0.72),
              borderRadius: const BorderRadius.only(
                topLeft: Radius.circular(16),
                topRight: Radius.circular(16),
                bottomLeft: Radius.circular(16),
                bottomRight: Radius.circular(5),
              ),
            ),
            child: _messageContent(
              body,
              AppTextStyles.bodyMedium.copyWith(
                color: MobileUiStyle.of(context).textOnAccent,
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.xs),
          Text(
            'Đang gửi...',
            style: AppTextStyles.labelSmall.copyWith(
              color: MobileUiStyle.of(context).textMuted,
            ),
          ),
        ],
      ),
    );
  }
}

Widget _messageContent(String body, TextStyle style) {
  final content = CaseMessageContent.decode(body);
  return ChatMessageBody(
    text: content.text,
    images: content.images,
    textStyle: style,
    imageBuilder: (uri, fit) => StoredMediaImage(
      storedValue: uri,
      fit: fit,
      fallback: const Center(
        child: Icon(
          Icons.broken_image_outlined,
          color: AppColors.textSecondary,
        ),
      ),
    ),
  );
}

class _SupportAvatar extends StatelessWidget {
  const _SupportAvatar();

  @override
  Widget build(BuildContext context) => Container(
    width: AppSpacing.xl3,
    height: AppSpacing.xl3,
    decoration: BoxDecoration(
      color: MobileUiStyle.of(context).accentLight,
      shape: BoxShape.circle,
    ),
    child: Icon(
      Icons.support_agent_rounded,
      color: MobileUiStyle.of(context).accent,
      size: 18,
    ),
  );
}

class _DateDivider extends StatelessWidget {
  const _DateDivider({required this.date});

  final DateTime date;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: AppSpacing.sm, bottom: AppSpacing.md),
    child: Row(
      children: [
        Expanded(child: Divider(color: MobileUiStyle.of(context).border)),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
          child: Text(
            _dateLabel(date),
            style: AppTextStyles.labelSmall.copyWith(
              color: MobileUiStyle.of(context).textMuted,
            ),
          ),
        ),
        Expanded(child: Divider(color: MobileUiStyle.of(context).border)),
      ],
    ),
  );
}

class _ChatSkeleton extends StatelessWidget {
  const _ChatSkeleton({required this.alignment, required this.width});

  final Alignment alignment;
  final double width;

  @override
  Widget build(BuildContext context) => Align(
    alignment: alignment,
    child: Container(
      width: width,
      height: 58,
      decoration: BoxDecoration(
        color: MobileUiStyle.of(context).border,
        borderRadius: MobileUiStyle.of(context).radius.lg,
      ),
    ),
  );
}

String _timeLabel(DateTime date) =>
    '${date.hour.toString().padLeft(2, '0')}:'
    '${date.minute.toString().padLeft(2, '0')}';

String _dateLabel(DateTime date) {
  final now = DateTime.now();
  if (date.year == now.year && date.month == now.month && date.day == now.day) {
    return 'Hôm nay';
  }
  return '${date.day.toString().padLeft(2, '0')}/'
      '${date.month.toString().padLeft(2, '0')}/${date.year}';
}
