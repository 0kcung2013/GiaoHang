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
                        workQueue ? 14 : AppSpacing.xl2,
                        14,
                        workQueue ? 14 : AppSpacing.xl2,
                        16,
                      ),
                      itemCount: items.length,
                      itemBuilder: (context, index) {
                        final startsDay = _startsNewDay(items, index);
                        final groupedWithPrev =
                            workQueue &&
                            !startsDay &&
                            _isSameGroup(items[index - 1], items[index]);
                        final groupedWithNext =
                            workQueue &&
                            index < items.length - 1 &&
                            !_startsNewDay(items, index + 1) &&
                            _isSameGroup(items[index], items[index + 1]);
                        return Column(
                          children: [
                            if (startsDay)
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
                              showSender: !groupedWithPrev,
                              showTimestamp: !groupedWithNext,
                            ),
                            if (index < items.length - 1)
                              SizedBox(
                                height: workQueue
                                    ? (groupedWithNext ? 6 : 16)
                                    : AppSpacing.sm,
                              ),
                          ],
                        );
                      },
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

  static bool _isSameGroup(CaseMessage prev, CaseMessage next) {
    if (prev.isInternal || next.isInternal || prev.isSystem || next.isSystem) {
      return false;
    }
    if (prev.senderId != next.senderId || prev.senderRole != next.senderRole) {
      return false;
    }
    return next.createdAt.difference(prev.createdAt).inMinutes.abs() <= 5;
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
    this.showSender = true,
    this.showTimestamp = true,
  });

  final CaseMessage message;
  final bool mine;
  final double maxWidth;
  final bool darkHud;
  final bool workQueue;
  final bool showSender;
  final bool showTimestamp;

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
        ? (mine ? SupportWorkColors.ownBubble : SupportWorkColors.panel)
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
        ? (mine ? null : Border.all(color: SupportWorkColors.border))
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
            if (showSender) ...[
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 4),
                child: Text(
                  mine ? 'Bạn' : supportRoleLabel(message.senderRole),
                  style: workQueue
                      ? SupportWorkText.sans(
                          fontSize: 12,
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
              const SizedBox(height: 5),
            ],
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
                boxShadow: workQueue && !mine
                    ? SupportWorkColors.cardShadow
                    : null,
              ),
              child: _messageContent(
                context,
                message.body,
                workQueue
                    ? SupportWorkText.sans(
                        fontSize: 14,
                        fontWeight: FontWeight.w400,
                        color: bubbleTextColor,
                        height: 1.5,
                      )
                    : AppTextStyles.bodyMedium.copyWith(
                        color: bubbleTextColor,
                        height: 1.45,
                      ),
                workQueue: workQueue,
              ),
            ),
            if (showTimestamp) ...[
              const SizedBox(height: 4),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 4),
                child: Text(
                  workQueue
                      ? _timeOnlyLabel(message.createdAt)
                      : SupportTicketUi.dateTimeLabel(message.createdAt),
                  style: workQueue
                      ? SupportWorkText.mono(
                          fontSize: 11.5,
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
                    context,
                    message.body,
                    SupportWorkText.sans(
                      fontSize: 13.5,
                      color: SupportWorkColors.textSecondary,
                      height: 1.45,
                    ),
                    workQueue: true,
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 4),
          Text(
            _timeOnlyLabel(message.createdAt),
            style: SupportWorkText.mono(
              fontSize: 11.5,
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
                  context,
                  message.body,
                  workQueue
                      ? SupportWorkText.sans(
                          fontSize: 13.5,
                          color: SupportWorkColors.text,
                          height: 1.45,
                        )
                      : AppTextStyles.bodySmall.copyWith(
                          color: darkHud ? ReviewHudColors.text : null,
                          height: 1.45,
                        ),
                  workQueue: workQueue,
                ),
              ],
            ),
          ),
        ],
      ),
    ),
  );
}

Widget _messageContent(
  BuildContext context,
  String body,
  TextStyle style, {
  bool workQueue = false,
}) {
  final content = CaseMessageContent.decode(body);
  final handoff = workQueue ? _parseAiHandoff(content.text) : null;
  if (handoff != null && content.images.isEmpty) {
    return _StructuredHandoffBody(handoff: handoff);
  }
  if (!workQueue || content.images.isEmpty) {
    return ChatMessageBody(
      text: content.text,
      images: content.images,
      textStyle: style,
      imageBuilder: (uri, fit) => _storedAttachmentImage(uri, fit),
    );
  }
  return Column(
    mainAxisSize: MainAxisSize.min,
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      if (handoff != null)
        _StructuredHandoffBody(handoff: handoff)
      else if (content.text.isNotEmpty)
        Text(content.text, style: style),
      if (content.text.isNotEmpty) const SizedBox(height: 10),
      Wrap(
        spacing: 8,
        runSpacing: 8,
        children: [
          for (var index = 0; index < content.images.length; index++)
            Semantics(
              label: 'Xem ảnh đính kèm ${index + 1}',
              button: true,
              child: Material(
                color: SupportWorkColors.panel,
                borderRadius: BorderRadius.circular(10),
                clipBehavior: Clip.antiAlias,
                child: InkWell(
                  key: ValueKey('chat-image-$index'),
                  onTap: () => _openAttachment(context, content.images[index]),
                  child: Container(
                    width: 132,
                    height: 132,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: SupportWorkColors.borderStrong),
                    ),
                    clipBehavior: Clip.antiAlias,
                    child: Stack(
                      fit: StackFit.expand,
                      children: [
                        _storedAttachmentImage(
                          content.images[index],
                          BoxFit.cover,
                        ),
                        Positioned(
                          right: 6,
                          bottom: 6,
                          child: Container(
                            padding: const EdgeInsets.all(4),
                            decoration: BoxDecoration(
                              color: SupportWorkColors.bgPage.withValues(
                                alpha: 0.78,
                              ),
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: const Icon(
                              CupertinoIcons.zoom_in,
                              size: 13,
                              color: SupportWorkColors.text,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    ],
  );
}

Widget _storedAttachmentImage(String uri, BoxFit fit) => StoredMediaImage(
  storedValue: uri,
  fit: fit,
  semanticLabel: 'Ảnh đính kèm',
  fallback: const Center(
    child: Icon(
      Icons.broken_image_outlined,
      color: SupportWorkColors.textSecondary,
    ),
  ),
);

void _openAttachment(BuildContext context, String value) {
  showDialog<void>(
    context: context,
    barrierColor: SupportWorkColors.modalOverlay,
    builder: (context) => Dialog.fullscreen(
      backgroundColor: SupportWorkColors.bgPage,
      child: SafeArea(
        child: Column(
          children: [
            Align(
              alignment: Alignment.centerRight,
              child: IconButton(
                tooltip: 'Đóng ảnh',
                color: SupportWorkColors.text,
                onPressed: () => Navigator.pop(context),
                icon: const Icon(CupertinoIcons.xmark),
              ),
            ),
            Expanded(
              child: InteractiveViewer(
                minScale: 0.5,
                maxScale: 5,
                child: SizedBox.expand(
                  child: _storedAttachmentImage(value, BoxFit.contain),
                ),
              ),
            ),
          ],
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
  final local = VietnamTime.toWallClock(date);
  final now = VietnamTime.toWallClock(DateTime.now());
  if (local.year == now.year &&
      local.month == now.month &&
      local.day == now.day) {
    return 'Hôm nay';
  }
  return '${local.day.toString().padLeft(2, '0')}/'
      '${local.month.toString().padLeft(2, '0')}/${local.year}';
}

String _timeOnlyLabel(DateTime date) {
  final local = VietnamTime.toWallClock(date);
  final h = local.hour.toString().padLeft(2, '0');
  final m = local.minute.toString().padLeft(2, '0');
  return '$h:$m';
}

class _AiHandoffSummary {
  const _AiHandoffSummary({
    required this.headline,
    required this.fields,
    this.note,
  });

  final String headline;
  final List<({String label, String value})> fields;
  final String? note;
}

_AiHandoffSummary? _parseAiHandoff(String text) {
  if (!text.contains('Chuyển từ Trợ lý AI')) return null;
  final lines = text
      .split('\n')
      .map((line) => line.trim())
      .where((line) => line.isNotEmpty)
      .toList();
  if (lines.length < 3) return null;

  var headline = '';
  String? note;
  final fields = <({String label, String value})>[];
  for (final line in lines) {
    if (line.startsWith('•')) {
      final clean = line.substring(1).trim();
      final sep = clean.indexOf(':');
      if (sep <= 0) continue;
      final key = clean.substring(0, sep).trim();
      final value = clean.substring(sep + 1).trim();
      if (value.isEmpty) continue;
      if (key == 'Nguồn') continue;
      if (key == 'Ghi chú') {
        note = value;
      } else {
        fields.add((label: key, value: value));
      }
    } else if (headline.isEmpty) {
      headline = line;
    }
  }
  if (headline.isEmpty && fields.isEmpty) return null;
  return _AiHandoffSummary(headline: headline, fields: fields, note: note);
}

class _StructuredHandoffBody extends StatelessWidget {
  const _StructuredHandoffBody({required this.handoff});

  final _AiHandoffSummary handoff;

  @override
  Widget build(BuildContext context) => Column(
    mainAxisSize: MainAxisSize.min,
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      const SupportWorkTag(
        icon: CupertinoIcons.sparkles,
        label: 'Chuyển từ Trợ lý AI',
        foreground: SupportWorkColors.cyan,
        background: SupportWorkColors.cyanSoft,
        border: SupportWorkColors.cyanBorder,
      ),
      if (handoff.headline.isNotEmpty) ...[
        const SizedBox(height: 8),
        Text(
          handoff.headline,
          style: SupportWorkText.sans(
            fontSize: 13.5,
            fontWeight: FontWeight.w700,
            color: SupportWorkColors.text,
            height: 1.35,
          ),
        ),
      ],
      if (handoff.note != null && handoff.note!.isNotEmpty) ...[
        const SizedBox(height: 8),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
          decoration: BoxDecoration(
            color: SupportWorkColors.warningSoft.withValues(alpha: 0.7),
            borderRadius: SupportWorkRadius.controlBorder,
            border: Border.all(color: SupportWorkColors.warningBorder),
          ),
          child: Text(
            'Ghi chú: ${handoff.note!}',
            style: SupportWorkText.sans(
              fontSize: 12.5,
              fontWeight: FontWeight.w600,
              color: SupportWorkColors.text,
              height: 1.35,
            ),
          ),
        ),
      ],
      if (handoff.fields.isNotEmpty) ...[
        const SizedBox(height: 8),
        const Divider(height: 1, color: SupportWorkColors.border),
        const SizedBox(height: 7),
        for (var i = 0; i < handoff.fields.length; i++) ...[
          if (i > 0) const SizedBox(height: 5),
          RichText(
            text: TextSpan(
              children: [
                TextSpan(
                  text: '${handoff.fields[i].label}: ',
                  style: SupportWorkText.sans(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: SupportWorkColors.textMuted,
                  ),
                ),
                TextSpan(
                  text: handoff.fields[i].value,
                  style: SupportWorkText.sans(
                    fontSize: 12.5,
                    color: SupportWorkColors.textSecondary,
                    height: 1.4,
                  ),
                ),
              ],
            ),
          ),
        ],
      ],
    ],
  );
}
