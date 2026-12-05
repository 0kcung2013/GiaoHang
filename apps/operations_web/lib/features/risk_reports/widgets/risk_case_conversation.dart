import 'package:flutter/material.dart';
import 'package:giaohang_design/giaohang_design.dart';

import '../../../core/widgets/stored_media_image.dart';
import '../../support_reviews/twin/review_hud_theme.dart';
import '../models/risk_report.dart';
import '../constants/risk_report_strings.dart';
import '../utils/risk_report_ui.dart';

typedef RiskMessageSender =
    Future<void> Function(String body, CaseMessageVisibility visibility);

class RiskCaseConversation extends StatefulWidget {
  const RiskCaseConversation({
    required this.messages,
    required this.currentUserId,
    required this.canReply,
    required this.onSend,
    this.publicRecipient = 'người báo cáo',
    this.recipientName,
    this.allowInternal = true,
    this.claimOnReply = false,
    this.submitting = false,
    this.lockedMessage,
    super.key,
  });

  final List<CaseMessage>? messages;
  final String currentUserId;
  final bool canReply;
  final RiskMessageSender onSend;
  final String? publicRecipient;
  final String? recipientName;
  final bool allowInternal;
  final bool claimOnReply;
  final bool submitting;
  final String? lockedMessage;

  @override
  State<RiskCaseConversation> createState() => _RiskCaseConversationState();
}

class _RiskCaseConversationState extends State<RiskCaseConversation> {
  final _controller = TextEditingController();
  final _scrollController = ScrollController();
  CaseMessageVisibility _visibility = CaseMessageVisibility.public;
  bool _sending = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    if (widget.publicRecipient == null) {
      _visibility = CaseMessageVisibility.internal;
    }
    WidgetsBinding.instance.addPostFrameCallback(
      (_) => _scrollToBottom(animate: false),
    );
  }

  @override
  void didUpdateWidget(covariant RiskCaseConversation oldWidget) {
    super.didUpdateWidget(oldWidget);
    final oldCount = oldWidget.messages?.length ?? 0;
    final newCount = widget.messages?.length ?? 0;
    if (newCount != oldCount ||
        widget.messages?.lastOrNull?.id != oldWidget.messages?.lastOrNull?.id) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _scrollToBottom());
    }
  }

  void _scrollToBottom({bool animate = true}) {
    if (!mounted || !_scrollController.hasClients) return;
    final target = _scrollController.position.maxScrollExtent;
    if (animate) {
      _scrollController.animateTo(
        target,
        duration: AppDuration.fast,
        curve: Curves.easeOut,
      );
    } else {
      _scrollController.jumpTo(target);
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    final body = _controller.text.trim();
    if (body.isEmpty) {
      setState(() => _error = 'Vui lòng nhập nội dung phản hồi.');
      return;
    }
    setState(() {
      _sending = true;
      _error = null;
    });
    try {
      await widget.onSend(body, _visibility);
      if (!mounted) return;
      _controller.clear();
      WidgetsBinding.instance.addPostFrameCallback((_) => _scrollToBottom());
    } catch (_) {
      if (mounted) setState(() => _error = 'Chưa gửi được phản hồi.');
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final cleanRecipientName = widget.recipientName?.trim();
    final sortedMessages = widget.messages == null
        ? null
        : ([...widget.messages!]
            ..sort((a, b) => a.createdAt.compareTo(b.createdAt)));
    final count = sortedMessages?.length ?? 0;

    return Container(
      decoration: BoxDecoration(
        color: isDark ? ReviewHudColors.surface : AppColors.bgCard,
        borderRadius: AppRadius.lg,
        border: Border.all(
          color: isDark ? ReviewHudColors.border : AppColors.border,
        ),
        boxShadow: isDark ? null : AppShadow.subtle,
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.lg,
              vertical: AppSpacing.md,
            ),
            decoration: BoxDecoration(
              color: isDark
                  ? ReviewHudColors.surfaceStrong
                  : AppColors.bgLight.withValues(alpha: 0.7),
              border: Border(
                bottom: BorderSide(
                  color: isDark
                      ? ReviewHudColors.borderSubtle
                      : AppColors.border,
                ),
              ),
            ),
            child: Row(
              children: [
                Icon(
                  Icons.forum_outlined,
                  size: 18,
                  color: isDark ? ReviewHudColors.cyan : AppColors.accent,
                ),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: Wrap(
                    spacing: AppSpacing.sm,
                    runSpacing: 2,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      Text(
                        widget.allowInternal
                            ? 'Trao đổi hồ sơ'
                            : 'Trao đổi với ${widget.publicRecipient}',
                        style: AppTextStyles.labelMedium.copyWith(
                          color: isDark
                              ? ReviewHudColors.cyan
                              : AppColors.textPrimary,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      if (cleanRecipientName != null &&
                          cleanRecipientName.isNotEmpty)
                        Text(
                          '· $cleanRecipientName',
                          style: AppTextStyles.bodySmall.copyWith(
                            color: isDark
                                ? ReviewHudColors.textSecondary
                                : AppColors.textSecondary,
                          ),
                        ),
                    ],
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 2,
                  ),
                  decoration: BoxDecoration(
                    color: (isDark ? ReviewHudColors.cyan : AppColors.accent)
                        .withValues(alpha: 0.14),
                    borderRadius: AppRadius.full,
                  ),
                  child: Text(
                    '$count tin',
                    style: AppTextStyles.labelSmall.copyWith(
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      color: isDark ? ReviewHudColors.cyan : AppColors.accent,
                    ),
                  ),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(AppSpacing.lg),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (sortedMessages == null)
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: AppSpacing.lg),
                    child: Center(child: CircularProgressIndicator()),
                  )
                else if (sortedMessages.isEmpty)
                  Container(
                    padding: const EdgeInsets.all(AppSpacing.md),
                    decoration: BoxDecoration(
                      color: isDark
                          ? ReviewHudColors.surfaceSubtle
                          : AppColors.bgLight,
                      borderRadius: AppRadius.md,
                      border: Border.all(
                        color: isDark
                            ? ReviewHudColors.borderSubtle
                            : AppColors.border,
                      ),
                    ),
                    child: Row(
                      children: [
                        Icon(
                          Icons.chat_bubble_outline_rounded,
                          size: 18,
                          color: isDark
                              ? ReviewHudColors.textMuted
                              : AppColors.textMuted,
                        ),
                        const SizedBox(width: AppSpacing.sm),
                        Expanded(
                          child: Text(
                            'Chưa có trao đổi trong hồ sơ này. Gửi tin nhắn trực tiếp bên dưới để làm rõ và xử lý sự cố.',
                            style: AppTextStyles.bodySmall.copyWith(
                              color: isDark
                                  ? ReviewHudColors.textSecondary
                                  : AppColors.textSecondary,
                            ),
                          ),
                        ),
                      ],
                    ),
                  )
                else
                  ConstrainedBox(
                    constraints: const BoxConstraints(maxHeight: 340),
                    child: ListView.builder(
                      key: const Key('risk-case-message-list'),
                      controller: _scrollController,
                      shrinkWrap: true,
                      itemCount: sortedMessages.length,
                      itemBuilder: (context, index) {
                        final message = sortedMessages[index];
                        return _MessageBubble(
                          message: message,
                          mine: message.senderId == widget.currentUserId,
                        );
                      },
                    ),
                  ),
                const SizedBox(height: AppSpacing.md),
                if (!widget.canReply)
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.md,
                      vertical: AppSpacing.sm,
                    ),
                    decoration: BoxDecoration(
                      color:
                          (isDark ? ReviewHudColors.amber : AppColors.warning)
                              .withValues(alpha: isDark ? 0.1 : 0.08),
                      borderRadius: AppRadius.md,
                      border: Border.all(
                        color:
                            (isDark ? ReviewHudColors.amber : AppColors.warning)
                                .withValues(alpha: 0.35),
                      ),
                    ),
                    child: Row(
                      children: [
                        Icon(
                          Icons.info_outline_rounded,
                          size: 17,
                          color: isDark
                              ? ReviewHudColors.amber
                              : AppColors.warning,
                        ),
                        const SizedBox(width: AppSpacing.sm),
                        Expanded(
                          child: Text(
                            widget.lockedMessage ??
                                RiskReportStrings.acceptBeforeReply,
                            style: AppTextStyles.bodySmall.copyWith(
                              color: isDark
                                  ? ReviewHudColors.text
                                  : AppColors.textPrimary,
                            ),
                          ),
                        ),
                      ],
                    ),
                  )
                else ...[
                  if (widget.publicRecipient != null && widget.allowInternal)
                    Padding(
                      padding: const EdgeInsets.only(bottom: AppSpacing.sm),
                      child: SegmentedButton<CaseMessageVisibility>(
                        segments: [
                          ButtonSegment(
                            value: CaseMessageVisibility.public,
                            icon: const Icon(Icons.person_outline_rounded),
                            label: Text('Gửi ${widget.publicRecipient}'),
                          ),
                          const ButtonSegment(
                            value: CaseMessageVisibility.internal,
                            icon: Icon(Icons.lock_outline_rounded),
                            label: Text('Nội bộ'),
                          ),
                        ],
                        selected: {_visibility},
                        onSelectionChanged: _sending
                            ? null
                            : (values) =>
                                  setState(() => _visibility = values.first),
                      ),
                    ),
                  if (widget.publicRecipient == null)
                    Padding(
                      padding: const EdgeInsets.only(bottom: AppSpacing.sm),
                      child: Text(
                        'Ghi chú nội bộ. Trao đổi với khách/tài xế qua yêu cầu liên quan.',
                        style: AppTextStyles.bodySmall.copyWith(
                          color: isDark ? ReviewHudColors.textSecondary : null,
                        ),
                      ),
                    ),
                  TextField(
                    key: const Key('risk-case-message-field'),
                    controller: _controller,
                    readOnly: _sending,
                    minLines: 2,
                    maxLines: 5,
                    maxLength: 4000,
                    style: isDark
                        ? AppTextStyles.bodyMedium.copyWith(
                            color: ReviewHudColors.text,
                          )
                        : null,
                    decoration: InputDecoration(
                      hintText: _visibility == CaseMessageVisibility.internal
                          ? 'Ghi chú chỉ Support/Admin nhìn thấy'
                          : 'Nhắn cho ${widget.publicRecipient} để xác minh hoặc hướng dẫn xử lý...',
                      hintStyle: isDark
                          ? AppTextStyles.bodySmall.copyWith(
                              color: ReviewHudColors.textMuted,
                            )
                          : null,
                      errorText: _error,
                      filled: true,
                      fillColor: isDark
                          ? ReviewHudColors.surfaceSubtle
                          : AppColors.bgLight,
                      border: OutlineInputBorder(
                        borderRadius: AppRadius.md,
                        borderSide: BorderSide(
                          color: isDark
                              ? ReviewHudColors.border
                              : AppColors.border,
                        ),
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: AppRadius.md,
                        borderSide: BorderSide(
                          color: isDark
                              ? ReviewHudColors.border
                              : AppColors.border,
                        ),
                      ),
                    ),
                  ),
                  Align(
                    alignment: Alignment.centerRight,
                    child: FilledButton.icon(
                      key: const Key('send-risk-case-message'),
                      onPressed: _sending || widget.submitting ? null : _send,
                      style: isDark
                          ? FilledButton.styleFrom(
                              backgroundColor: ReviewHudColors.cyan,
                              foregroundColor: const Color(0xFF03101E),
                              minimumSize: const Size(48, 44),
                            )
                          : FilledButton.styleFrom(
                              minimumSize: const Size(48, 44),
                            ),
                      icon: _sending
                          ? const SizedBox.square(
                              dimension: 16,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : const Icon(Icons.send_rounded, size: 17),
                      label: Text(
                        widget.claimOnReply
                            ? RiskReportStrings.claimAndReply
                            : 'Gửi phản hồi',
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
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
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final color = message.isInternal
        ? (isDark ? ReviewHudColors.amber : AppColors.warning)
        : (isDark ? ReviewHudColors.cyan : AppColors.accent);
    return Align(
      alignment: mine ? Alignment.centerRight : Alignment.centerLeft,
      child: Container(
        constraints: const BoxConstraints(maxWidth: 560),
        margin: const EdgeInsets.only(bottom: AppSpacing.sm),
        padding: const EdgeInsets.all(AppSpacing.md),
        decoration: BoxDecoration(
          color: color.withValues(alpha: mine ? 0.16 : 0.09),
          borderRadius: AppRadius.md,
          border: Border.all(
            color: color.withValues(alpha: isDark ? 0.35 : 0.2),
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  _roleLabel(message.senderRole),
                  style: AppTextStyles.labelSmall.copyWith(color: color),
                ),
                if (message.isInternal) ...[
                  const SizedBox(width: AppSpacing.xs),
                  Icon(Icons.lock_outline_rounded, size: 14, color: color),
                ],
              ],
            ),
            const SizedBox(height: AppSpacing.xs),
            _messageContent(
              message.body,
              AppTextStyles.bodySmall.copyWith(
                color: isDark ? ReviewHudColors.text : null,
              ),
              isDark: isDark,
            ),
            const SizedBox(height: AppSpacing.xs),
            Text(
              RiskReportUi.formatDateTime(message.createdAt),
              style: AppTextStyles.labelSmall.copyWith(
                color: isDark ? ReviewHudColors.textMuted : AppColors.textMuted,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

String _roleLabel(String role) => switch (role) {
  'customer' => 'Khách hàng',
  'driver' => 'Tài xế',
  'support' => 'CSKH',
  'admin' => 'Admin',
  _ => 'Hệ thống',
};

Widget _messageContent(
  String body,
  TextStyle style, {
  required bool isDark,
}) {
  final content = CaseMessageContent.decode(body);
  return ChatMessageBody(
    text: content.text,
    images: content.images,
    textStyle: style,
    imageBuilder: (uri, fit) => StoredMediaImage(
      storedValue: uri,
      fit: fit,
      semanticLabel: 'Ảnh đính kèm',
      fallback: Center(
        child: Icon(
          Icons.broken_image_outlined,
          color: isDark
              ? ReviewHudColors.textSecondary
              : AppColors.textSecondary,
        ),
      ),
    ),
  );
}
