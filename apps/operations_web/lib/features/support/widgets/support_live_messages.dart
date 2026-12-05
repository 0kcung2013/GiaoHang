import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:giaohang_design/giaohang_design.dart';
import 'package:giaohang_domain/giaohang_domain.dart';

import '../../../core/widgets/stored_media_image.dart';
import '../../support_reviews/twin/review_hud_theme.dart';
import '../utils/support_ticket_ui.dart';
import 'support_work_theme.dart';

class SupportLiveMessages extends StatelessWidget {
  const SupportLiveMessages({
    required this.messages,
    required this.currentUserId,
    required this.scrollController,
    this.workQueue = false,
    super.key,
  });

  final List<CaseMessage>? messages;
  final String currentUserId;
  final ScrollController scrollController;
  final bool workQueue;

  @override
  Widget build(BuildContext context) {
    final darkHud = workQueue || Theme.of(context).brightness == Brightness.dark;
    final items = messages;
    return Column(
      children: [
        if (!workQueue) ...[
          _Header(messageCount: items?.length, darkHud: darkHud),
          Divider(
            height: 1,
            color: darkHud ? ReviewHudColors.border : AppColors.border,
          ),
        ],
        Expanded(
          child: items == null
              ? Center(
                  child: CircularProgressIndicator(
                    strokeWidth: 2.2,
                    color: workQueue
                        ? SupportWorkColors.cyan
                        : darkHud
                        ? ReviewHudColors.cyan
                        : AppColors.accent,
                  ),
                )
              : items.isEmpty
              ? _Empty(darkHud: darkHud, workQueue: workQueue)
              : LayoutBuilder(
                  builder: (context, constraints) {
                    final maxBubbleWidth = workQueue
                        ? (constraints.maxWidth - 32).clamp(180.0, 900.0) * 0.78
                        : 480.0;
                    return ListView.builder(
                      key: const Key('support-conversation-list'),
                      controller: scrollController,
                      padding: EdgeInsets.fromLTRB(
                        workQueue ? 16 : AppSpacing.xl2,
                        16,
                        workQueue ? 16 : AppSpacing.xl2,
                        20,
                      ),
                      itemCount: items.length,
                      itemBuilder: (context, index) => Column(
                        children: [
                          if (_startsNewDay(items, index))
                            _DateDivider(
                              date: items[index].createdAt,
                              darkHud: darkHud,
                              workQueue: workQueue,
                            ),
                          _MessageBubble(
                            message: items[index],
                            mine:
                                !items[index].isSystem &&
                                items[index].senderId == currentUserId,
                            maxWidth: maxBubbleWidth,
                            darkHud: darkHud,
                            workQueue: workQueue,
                          ),
                          if (index < items.length - 1)
                            SizedBox(height: workQueue ? 12 : AppSpacing.sm),
                        ],
                      ),
                    );
                  },
                ),
        ),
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

class _Header extends StatelessWidget {
  const _Header({required this.messageCount, this.darkHud = false});

  final int? messageCount;
  final bool darkHud;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(
      horizontal: AppSpacing.xl2,
      vertical: AppSpacing.md,
    ),
    child: Row(
      children: [
        Icon(
          Icons.forum_outlined,
          size: 20,
          color: darkHud ? ReviewHudColors.cyan : AppColors.textSecondary,
        ),
        const SizedBox(width: AppSpacing.sm),
        Expanded(
          child: Text(
            'Hội thoại',
            style: AppTextStyles.headingSmall.copyWith(
              color: darkHud ? ReviewHudColors.text : null,
            ),
          ),
        ),
        if (messageCount != null) ...[
          const SizedBox(width: AppSpacing.sm),
          Text(
            '($messageCount)',
            style: AppTextStyles.bodySmall.copyWith(
              color: darkHud ? ReviewHudColors.textMuted : AppColors.textMuted,
            ),
          ),
        ],
        const SizedBox(width: AppSpacing.xs),
        Flexible(
          child: Text(
            'Lịch sử trao đổi',
            style: AppTextStyles.labelSmall.copyWith(
              color: darkHud
                  ? ReviewHudColors.textSecondary
                  : AppColors.textSecondary,
            ),
          ),
        ),
      ],
    ),
  );
}

class _MessageBubble extends StatelessWidget {
  const _MessageBubble({
    required this.message,
    required this.mine,
    required this.maxWidth,
    this.darkHud = false,
    this.workQueue = false,
  });

  final CaseMessage message;
  final bool mine;
  final double maxWidth;
  final bool darkHud;
  final bool workQueue;

  @override
  Widget build(BuildContext context) {
    if (message.isInternal) {
      return _InternalMessage(
        message: message,
        darkHud: darkHud,
        workQueue: workQueue,
      );
    }
    if (workQueue && message.isSystem) {
      return _SystemMessage(message: message, maxWidth: maxWidth);
    }

    final bubbleColor = workQueue
        ? (mine ? SupportWorkColors.cyan : SupportWorkColors.panelElevated)
        : darkHud
        ? (mine ? const Color(0xFF0B4F71) : ReviewHudColors.surfaceSubtle)
        : (mine ? AppColors.primary : AppColors.bgCard);
    final bubbleTextColor = workQueue
        ? (mine ? SupportWorkColors.textOnCyan : SupportWorkColors.text)
        : darkHud
        ? ReviewHudColors.text
        : mine
        ? AppColors.textOnAccent
        : AppColors.textPrimary;
    final bubbleBorder = workQueue
        ? (mine ? null : Border.all(color: SupportWorkColors.borderStrong))
        : darkHud
        ? Border.all(
            color: mine ? ReviewHudColors.borderStrong : ReviewHudColors.border,
          )
        : mine
        ? null
        : Border.all(color: AppColors.border);

    return Align(
      alignment: mine ? Alignment.centerRight : Alignment.centerLeft,
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: maxWidth),
        child: Column(
          crossAxisAlignment: mine
              ? CrossAxisAlignment.end
              : CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 4),
              child: Text(
                mine ? 'Bạn' : supportRoleLabel(message.senderRole),
                style: workQueue
                    ? SupportWorkText.sans(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w600,
                        color: SupportWorkColors.textSecondary,
                      )
                    : AppTextStyles.labelSmall.copyWith(
                        color: darkHud
                            ? ReviewHudColors.textMuted
                            : message.isSystem
                            ? AppColors.textSecondary
                            : AppColors.textMuted,
                      ),
              ),
            ),
            const SizedBox(height: 4),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              decoration: BoxDecoration(
                color: bubbleColor,
                borderRadius: BorderRadius.only(
                  topLeft: const Radius.circular(SupportWorkRadius.bubble),
                  topRight: const Radius.circular(SupportWorkRadius.bubble),
                  bottomLeft: Radius.circular(
                    mine ? SupportWorkRadius.bubble : 4,
                  ),
                  bottomRight: Radius.circular(
                    mine ? 4 : SupportWorkRadius.bubble,
                  ),
                ),
                border: bubbleBorder,
              ),
              child: _messageContent(
                message.body,
                workQueue
                    ? SupportWorkText.sans(
                        fontSize: 13.5,
                        fontWeight: mine ? FontWeight.w500 : FontWeight.w400,
                        color: bubbleTextColor,
                        height: 1.45,
                      )
                    : AppTextStyles.bodyMedium.copyWith(
                        color: bubbleTextColor,
                        height: 1.45,
                      ),
              ),
            ),
            const SizedBox(height: 4),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 4),
              child: Text(
                SupportTicketUi.dateTimeLabel(message.createdAt),
                style: workQueue
                    ? SupportWorkText.mono(
                        fontSize: 12,
                        color: SupportWorkColors.textMuted,
                      )
                    : AppTextStyles.labelSmall.copyWith(
                        color: darkHud
                            ? ReviewHudColors.textMuted
                            : AppColors.textMuted,
                      ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SystemMessage extends StatelessWidget {
  const _SystemMessage({required this.message, required this.maxWidth});

  final CaseMessage message;
  final double maxWidth;

  @override
  Widget build(BuildContext context) => Align(
    child: ConstrainedBox(
      constraints: BoxConstraints(maxWidth: maxWidth),
      child: Column(
        children: [
          CustomPaint(
            painter: const _DashedRoundedRectPainter(
              color: SupportWorkColors.borderStrong,
              radius: SupportWorkRadius.bubble,
            ),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              decoration: BoxDecoration(
                color: SupportWorkColors.bgPage.withValues(alpha: 0.7),
                borderRadius: BorderRadius.circular(SupportWorkRadius.bubble),
              ),
              child: Column(
                children: [
                  Text(
                    supportRoleLabel(message.senderRole),
                    style: SupportWorkText.sans(
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      color: SupportWorkColors.textMuted,
                    ),
                  ),
                  const SizedBox(height: 4),
                  _messageContent(
                    message.body,
                    SupportWorkText.sans(
                      fontSize: 13,
                      color: SupportWorkColors.textSecondary,
                      height: 1.45,
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 4),
          Text(
            SupportTicketUi.dateTimeLabel(message.createdAt),
            style: SupportWorkText.mono(
              fontSize: 12,
              color: SupportWorkColors.textMuted,
            ),
          ),
        ],
      ),
    ),
  );
}

class _DashedRoundedRectPainter extends CustomPainter {
  const _DashedRoundedRectPainter({required this.color, required this.radius});

  final Color color;
  final double radius;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..strokeWidth = 1
      ..style = PaintingStyle.stroke;
    final rrect = RRect.fromRectAndRadius(
      Offset.zero & size,
      Radius.circular(radius),
    );
    final path = Path()..addRRect(rrect);
    const dash = 5.0;
    const gap = 4.0;
    for (final metric in path.computeMetrics()) {
      var distance = 0.0;
      while (distance < metric.length) {
        final next = (distance + dash).clamp(0.0, metric.length);
        canvas.drawPath(metric.extractPath(distance, next), paint);
        distance += dash + gap;
      }
    }
  }

  @override
  bool shouldRepaint(covariant _DashedRoundedRectPainter old) =>
      old.color != color || old.radius != radius;
}

class _InternalMessage extends StatelessWidget {
  const _InternalMessage({
    required this.message,
    this.darkHud = false,
    this.workQueue = false,
  });

  final CaseMessage message;
  final bool darkHud;
  final bool workQueue;

  @override
  Widget build(BuildContext context) => Align(
    child: Container(
      constraints: const BoxConstraints(maxWidth: 560),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: workQueue
            ? SupportWorkColors.warningSoft
            : darkHud
            ? const Color(0x26F59E0B)
            : AppColors.warning.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(SupportWorkRadius.bubble),
        border: Border.all(
          color: workQueue
              ? SupportWorkColors.warningBorder
              : darkHud
              ? const Color(0x73F59E0B)
              : AppColors.warning.withValues(alpha: 0.26),
        ),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            workQueue ? CupertinoIcons.lock_fill : Icons.lock_outline_rounded,
            size: workQueue ? 15 : 17,
            color: workQueue
                ? SupportWorkColors.warning
                : darkHud
                ? ReviewHudColors.amber
                : AppColors.warning,
          ),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Ghi chú nội bộ · ${supportRoleLabel(message.senderRole)}',
                  style: workQueue
                      ? SupportWorkText.sans(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: SupportWorkColors.warning,
                        )
                      : AppTextStyles.labelSmall.copyWith(
                          color: darkHud
                              ? ReviewHudColors.amber
                              : AppColors.warning,
                        ),
                ),
                const SizedBox(height: 4),
                _messageContent(
                  message.body,
                  workQueue
                      ? SupportWorkText.sans(
                          fontSize: 13,
                          color: SupportWorkColors.text,
                          height: 1.45,
                        )
                      : AppTextStyles.bodySmall.copyWith(
                          color: darkHud ? ReviewHudColors.text : null,
                          height: 1.45,
                        ),
                ),
              ],
            ),
          ),
        ],
      ),
    ),
  );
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
      semanticLabel: 'Ảnh đính kèm',
      fallback: const Center(
        child: Icon(
          Icons.broken_image_outlined,
          color: SupportWorkColors.textSecondary,
        ),
      ),
    ),
  );
}

class _DateDivider extends StatelessWidget {
  const _DateDivider({
    required this.date,
    this.darkHud = false,
    this.workQueue = false,
  });

  final DateTime date;
  final bool darkHud;
  final bool workQueue;

  @override
  Widget build(BuildContext context) {
    final dividerColor = workQueue
        ? SupportWorkColors.border
        : darkHud
        ? ReviewHudColors.border
        : AppColors.border;
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Row(
        children: [
          Expanded(child: Divider(color: dividerColor)),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 10),
            child: workQueue
                ? Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 3,
                    ),
                    decoration: BoxDecoration(
                      color: SupportWorkColors.bgPage,
                      borderRadius: SupportWorkRadius.pillBorder,
                      border: Border.all(color: SupportWorkColors.border),
                    ),
                    child: Text(
                      _dateLabel(date),
                      style: SupportWorkText.sans(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w500,
                        color: SupportWorkColors.textSecondary,
                      ),
                    ),
                  )
                : Text(
                    _dateLabel(date),
                    style: AppTextStyles.labelSmall.copyWith(
                      color: darkHud
                          ? ReviewHudColors.textMuted
                          : AppColors.textMuted,
                    ),
                  ),
          ),
          Expanded(child: Divider(color: dividerColor)),
        ],
      ),
    );
  }
}

class _Empty extends StatelessWidget {
  const _Empty({this.darkHud = false, this.workQueue = false});

  final bool darkHud;
  final bool workQueue;

  @override
  Widget build(BuildContext context) => Center(
    child: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (workQueue)
          const SupportWorkIconBadge(
            icon: CupertinoIcons.chat_bubble_2,
            size: 44,
            iconSize: 20,
          )
        else
          Icon(
            Icons.chat_bubble_outline_rounded,
            size: 30,
            color: darkHud ? ReviewHudColors.textMuted : AppColors.textMuted,
          ),
        const SizedBox(height: 8),
        Text(
          'Chưa có tin nhắn',
          style: workQueue
              ? SupportWorkText.sans(
                  fontSize: 13,
                  color: SupportWorkColors.textSecondary,
                )
              : AppTextStyles.bodySmall.copyWith(
                  color: darkHud
                      ? ReviewHudColors.textSecondary
                      : AppColors.textSecondary,
                ),
        ),
      ],
    ),
  );
}

String supportRoleLabel(String role) => switch (role) {
  'customer' => 'Khách hàng',
  'driver' => 'Tài xế',
  'support' => 'CSKH',
  'admin' => 'Admin',
  'system' => DriverMonitoringStrings.systemAuthor,
  _ => 'Người dùng',
};

String _dateLabel(DateTime date) {
  final now = DateTime.now();
  if (date.year == now.year && date.month == now.month && date.day == now.day) {
    return 'Hôm nay';
  }
  return '${date.day.toString().padLeft(2, '0')}/'
      '${date.month.toString().padLeft(2, '0')}/${date.year}';
}
