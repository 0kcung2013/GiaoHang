import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:giaohang_design/giaohang_design.dart';

import '../../support_reviews/twin/review_hud_theme.dart';
import '../constants/support_ticket_strings.dart';
import '../models/support_ticket.dart';
import 'support_work_hud.dart';
import 'support_work_theme.dart';

class SupportLiveComposer extends StatelessWidget {
  const SupportLiveComposer({
    required this.controller,
    required this.visibility,
    required this.sending,
    required this.onVisibilityChanged,
    required this.onSend,
    this.error,
    this.recipientLabel = 'người yêu cầu',
    this.replyTemplate,
    this.workQueue = false,
    this.monitoring = false,
    this.claimOnReply = false,
    super.key,
  });

  final TextEditingController controller;
  final CaseMessageVisibility visibility;
  final bool sending;
  final String? error;
  final String recipientLabel;
  final String? replyTemplate;
  final bool workQueue;
  final bool monitoring;
  final bool claimOnReply;
  final ValueChanged<CaseMessageVisibility> onVisibilityChanged;
  final VoidCallback onSend;

  bool get _internal => visibility == CaseMessageVisibility.internal;

  /// 3 chip trả lời nhanh gọn hiển thị trực tiếp (đầy đủ 4 mẫu + mẫu hồ sơ nằm ở nút tia sét).
  static const _inlineQuickReplies = <({String label, String body})>[
    (
      label: 'Đã tiếp nhận',
      body:
          'CSKH đã tiếp nhận yêu cầu của bạn và đang kiểm tra thông tin đơn hàng. Vui lòng chờ trong ít phút nhé.',
    ),
    (
      label: 'Xác nhận SĐT/địa chỉ',
      body:
          'Bạn vui lòng xác nhận lại số điện thoại và địa chỉ giao nhận chính xác để CSKH hỗ trợ tài xế kịp thời nhé.',
    ),
    (
      label: 'Đối soát COD',
      body:
          'CSKH đang đối soát khoản thu hộ COD và chứng từ giao nhận của đơn hàng, sẽ phản hồi chi tiết cho bạn ngay.',
    ),
  ];

  static const _monitoringQuickReplies = <({String label, String body})>[
    (
      label: 'Yêu cầu bật GPS',
      body:
          'CSKH ghi nhận tín hiệu GPS của bạn bị gián đoạn. Bạn vui lòng bật lại định vị (GPS) trên ứng dụng và phản hồi tình trạng đơn hàng ngay nhé.',
    ),
    (
      label: 'Xác minh hàng hóa',
      body:
          'CSKH đang xác minh tình trạng kiện hàng và vị trí giao nhận hiện tại. Bạn vui lòng cho biết vị trí hiện tại và thời gian dự kiến giao nhé.',
    ),
    (
      label: 'Cập nhật khách hàng',
      body:
          'CSKH đã liên hệ tài xế và đang giám sát trực tiếp hành trình đơn hàng của bạn, sẽ cập nhật ngay khi có tiến triển mới.',
    ),
  ];

  List<({String label, String body})> get _activeQuickReplies =>
      monitoring ? _monitoringQuickReplies : _inlineQuickReplies;

  @override
  Widget build(BuildContext context) {
    final darkHud = workQueue || Theme.of(context).brightness == Brightness.dark;
    return Container(
      decoration: workQueue
          ? BoxDecoration(
              color: _internal
                  ? SupportWorkColors.warningSoft
                  : SupportWorkColors.panel,
              border: Border(
                top: BorderSide(
                  color: _internal
                      ? SupportWorkColors.warningBorder
                      : SupportWorkColors.border,
                ),
              ),
            )
          : darkHud
          ? BoxDecoration(
              color: _internal
                  ? const Color(0x24F59E0B)
                  : ReviewHudColors.surfaceStrong,
              border: const Border(
                top: BorderSide(color: ReviewHudColors.border),
              ),
            )
          : BoxDecoration(
              color: _internal
                  ? AppColors.warning.withValues(alpha: .06)
                  : SoftMinimalismColors.surface,
            ),
      padding: EdgeInsets.fromLTRB(
        workQueue ? 12 : 12,
        workQueue ? 10 : 10,
        workQueue ? 12 : 12,
        workQueue ? 10 : 12,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (workQueue) ...[
            if (!_internal) ...[_quickReplyStrip(), const SizedBox(height: 8)],
            _workMode(),
          ] else ...[
            _modeChoices(darkHud),
            if (replyTemplate != null && !_internal) _replyTemplateButton(),
          ],
          const SizedBox(height: 8),
          LayoutBuilder(
            builder: (context, constraints) {
              final field = _messageField(context, darkHud);
              final action = _sendButton(darkHud);
              final scale = MediaQuery.textScalerOf(context).scale(14) / 14;
              if (workQueue && constraints.maxWidth < 380 * scale) {
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    field,
                    const SizedBox(height: 8),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.end,
                      children: [
                        if (!_internal) ...[
                          _workReplyMenu(),
                          const SizedBox(width: 8),
                        ],
                        action,
                      ],
                    ),
                  ],
                );
              }
              return Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Expanded(child: field),
                  if (workQueue && !_internal) ...[
                    const SizedBox(width: 8),
                    _workReplyMenu(),
                  ],
                  const SizedBox(width: 8),
                  action,
                ],
              );
            },
          ),
        ],
      ),
    );
  }

  Widget _quickReplyStrip() {
    final replies = _activeQuickReplies;
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: [
          for (var i = 0; i < replies.length; i++) ...[
            if (i > 0) const SizedBox(width: 6),
            ActionChip(
              onPressed: sending ? null : () => _fillTemplate(replies[i].body),
              materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
              visualDensity: const VisualDensity(horizontal: -1, vertical: -2),
              backgroundColor: SupportWorkColors.panelElevated,
              side: const BorderSide(color: SupportWorkColors.border),
              shape: const StadiumBorder(),
              labelStyle: SupportWorkText.sans(
                fontSize: 12.5,
                fontWeight: FontWeight.w500,
                color: SupportWorkColors.textSecondary,
              ),
              label: Text(replies[i].label),
            ),
          ],
        ],
      ),
    );
  }

  Widget _workReplyMenu() => PopupMenuButton<String>(
    key: const Key('support-reply-template-menu'),
    tooltip: SupportTicketStrings.shortReplyTemplate,
    enabled: !sending,
    color: SupportWorkColors.panel,
    offset: const Offset(0, -196),
    onSelected: _fillTemplate,
    itemBuilder: (_) => [
      if (replyTemplate case final template?)
        PopupMenuItem(
          value: template,
          enabled: controller.text.isEmpty,
          height: 38,
          child: Row(
            children: [
              const Icon(
                CupertinoIcons.sparkles,
                size: 14,
                color: SupportWorkColors.cyan,
              ),
              const SizedBox(width: 8),
              Text(
                SupportTicketStrings.useCaseReplyTemplate,
                style: SupportWorkText.sans(
                  fontSize: 13,
                  color: SupportWorkColors.cyan,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
      for (final item in supportWorkQuickReplies)
        PopupMenuItem(
          value: item.body,
          height: 38,
          child: Text(
            item.label,
            style: SupportWorkText.sans(
              fontSize: 13,
              color: SupportWorkColors.text,
            ),
          ),
        ),
    ],
    child: Container(
      width: 40,
      height: 40,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: SupportWorkColors.panelElevated,
        borderRadius: SupportWorkRadius.controlBorder,
        border: Border.all(color: SupportWorkColors.border),
      ),
      child: const Icon(
        CupertinoIcons.bolt,
        size: 16,
        color: SupportWorkColors.textSecondary,
      ),
    ),
  );

  void _fillTemplate(String template) {
    controller.value = TextEditingValue(
      text: template,
      selection: TextSelection.collapsed(offset: template.length),
    );
  }

  Widget _workMode() => Row(
    children: [
      Icon(
        _internal ? CupertinoIcons.lock_fill : CupertinoIcons.arrow_turn_up_right,
        size: 13.5,
        color: _internal
            ? SupportWorkColors.warning
            : SupportWorkColors.textMuted,
      ),
      const SizedBox(width: 6),
      Expanded(
        child: Tooltip(
          message: _internal
              ? SupportTicketStrings.internalHint
              : SupportTicketStrings.replyTo(recipientLabel),
          child: Text(
            _internal
                ? SupportTicketStrings.internalNote
                : SupportTicketStrings.replyTo(recipientLabel),
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: SupportWorkText.sans(
              fontSize: 12.5,
              fontWeight: FontWeight.w600,
              color: _internal
                  ? SupportWorkColors.warning
                  : SupportWorkColors.textSecondary,
            ),
          ),
        ),
      ),
      if (!claimOnReply) ...[
        const SizedBox(width: 8),
        Tooltip(
          message: _internal
              ? SupportTicketStrings.sendReply
              : SupportTicketStrings.internalNote,
          child: Material(
            color: _internal
                ? SupportWorkColors.warningSoft
                : SupportWorkColors.panelElevated,
            borderRadius: SupportWorkRadius.controlBorder,
            child: InkWell(
              borderRadius: SupportWorkRadius.controlBorder,
              hoverColor: SupportWorkColors.panelElevated,
              onTap: sending
                  ? null
                  : () => onVisibilityChanged(
                      _internal
                          ? CaseMessageVisibility.public
                          : CaseMessageVisibility.internal,
                    ),
              child: Container(
                height: 28,
                padding: const EdgeInsets.symmetric(horizontal: 8),
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  borderRadius: SupportWorkRadius.controlBorder,
                  border: Border.all(
                    color: _internal
                        ? SupportWorkColors.warningBorder
                        : SupportWorkColors.border,
                  ),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      _internal
                          ? CupertinoIcons.lock_fill
                          : CupertinoIcons.lock,
                      size: 13,
                      color: _internal
                          ? SupportWorkColors.warning
                          : SupportWorkColors.textSecondary,
                    ),
                    const SizedBox(width: 5),
                    Text(
                      _internal
                          ? SupportTicketStrings.sendReply
                          : SupportTicketStrings.internalNote,
                      style: SupportWorkText.sans(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w600,
                        color: _internal
                            ? SupportWorkColors.warning
                            : SupportWorkColors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ],
    ],
  );

  Widget _modeChoices(bool darkHud) => Wrap(
    spacing: AppSpacing.sm,
    runSpacing: AppSpacing.sm,
    children: [
      _VisibilityChip(
        icon: Icons.person_outline_rounded,
        label: SupportTicketStrings.replyTo(recipientLabel),
        tone: darkHud ? ReviewHudColors.cyan : AppColors.primary,
        darkHud: darkHud,
        selected: !_internal,
        onTap: () => onVisibilityChanged(CaseMessageVisibility.public),
      ),
      _VisibilityChip(
        icon: Icons.lock_outline_rounded,
        label: SupportTicketStrings.internalNote,
        tone: darkHud ? ReviewHudColors.amber : AppColors.warning,
        darkHud: darkHud,
        selected: _internal,
        onTap: () => onVisibilityChanged(CaseMessageVisibility.internal),
      ),
    ],
  );

  Widget _replyTemplateButton() => ValueListenableBuilder<TextEditingValue>(
    valueListenable: controller,
    builder: (context, value, _) {
      return TextButton.icon(
        onPressed: sending || value.text.isNotEmpty
            ? null
            : () => _fillTemplate(replyTemplate!),
        icon: const Icon(Icons.edit_note_rounded),
        label: const Text(SupportTicketStrings.useReplyTemplate),
      );
    },
  );

  Widget _messageField(BuildContext context, bool darkHud) => TextField(
    key: const Key('support-case-message-field'),
    controller: controller,
    autofocus: workQueue && MediaQuery.sizeOf(context).width >= 960,
    enabled: !sending,
    minLines: 1,
    maxLines: 4,
    maxLength: 4000,
    style: workQueue
        ? SupportWorkText.sans(fontSize: 14, color: SupportWorkColors.text)
        : AppTextStyles.bodyMedium.copyWith(
            color: darkHud ? ReviewHudColors.text : null,
          ),
    decoration: InputDecoration(
      isDense: workQueue,
      constraints: workQueue ? const BoxConstraints(minHeight: 40) : null,
      hintText: _internal
          ? SupportTicketStrings.internalHint
          : workQueue
          ? SupportTicketStrings.shortReplyHint
          : SupportTicketStrings.replyHint,
      hintStyle: workQueue
          ? SupportWorkText.sans(
              fontSize: 13.5,
              color: SupportWorkColors.textMuted,
            )
          : darkHud
          ? AppTextStyles.bodySmall.copyWith(color: ReviewHudColors.textMuted)
          : null,
      counterText: '',
      errorText: error,
      errorMaxLines: 2,
      filled: true,
      fillColor: workQueue
          ? SupportWorkColors.bgPage
          : darkHud
          ? ReviewHudColors.surfaceSubtle
          : AppColors.bgLight,
      border: OutlineInputBorder(
        borderRadius: workQueue ? SupportWorkRadius.controlBorder : AppRadius.md,
        borderSide: BorderSide(
          color: workQueue
              ? SupportWorkColors.borderStrong
              : darkHud
              ? ReviewHudColors.border
              : AppColors.border,
        ),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: workQueue ? SupportWorkRadius.controlBorder : AppRadius.md,
        borderSide: BorderSide(
          color: workQueue
              ? (_internal
                    ? SupportWorkColors.warningBorder
                    : SupportWorkColors.borderStrong)
              : darkHud
              ? ReviewHudColors.border
              : AppColors.border,
        ),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: workQueue ? SupportWorkRadius.controlBorder : AppRadius.md,
        borderSide: BorderSide(
          color: workQueue
              ? (_internal ? SupportWorkColors.warning : SupportWorkColors.cyan)
              : darkHud
              ? ReviewHudColors.cyan
              : AppColors.borderFocus,
          width: 1.5,
        ),
      ),
      contentPadding: EdgeInsets.symmetric(
        horizontal: workQueue ? 12 : AppSpacing.lg,
        vertical: workQueue ? 10 : AppSpacing.md,
      ),
    ),
  );

  Widget _sendButton(bool darkHud) {
    const key = Key('send-support-case-message');
    if (workQueue) {
      final label = claimOnReply
          ? SupportTicketStrings.claimAndReply
          : _internal
          ? SupportTicketStrings.workSaveNote
          : SupportTicketStrings.workReplyLabel;
      return FilledButton.icon(
        key: key,
        onPressed: sending ? null : onSend,
        style: ButtonStyle(
          minimumSize: WidgetStateProperty.all(const Size(48, 40)),
          padding: WidgetStateProperty.all(
            const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
          ),
          backgroundColor: WidgetStateProperty.all(
            _internal ? SupportWorkColors.warning : SupportWorkColors.cyan,
          ),
          foregroundColor: WidgetStateProperty.all(
            SupportWorkColors.textOnCyan,
          ),
          side: supportWorkFocusSide(Colors.transparent),
          shape: WidgetStateProperty.all(
            const RoundedRectangleBorder(
              borderRadius: SupportWorkRadius.controlBorder,
            ),
          ),
          textStyle: WidgetStateProperty.all(
            SupportWorkText.sans(
              fontSize: 13.5,
              fontWeight: FontWeight.w700,
              color: SupportWorkColors.textOnCyan,
            ),
          ),
        ),
        icon: sending
            ? const SizedBox.square(
                dimension: 14,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  color: SupportWorkColors.textOnCyan,
                ),
              )
            : Icon(
                _internal
                    ? CupertinoIcons.lock_fill
                    : CupertinoIcons.paperplane_fill,
                size: 14.5,
                color: SupportWorkColors.textOnCyan,
              ),
        label: Text(label, textAlign: TextAlign.center),
      );
    }

    return IconButton.filled(
      key: key,
      tooltip: _internal
          ? SupportTicketStrings.saveInternalNote
          : SupportTicketStrings.sendReply,
      onPressed: sending ? null : onSend,
      style: IconButton.styleFrom(
        minimumSize: const Size(AppSpacing.xl5, AppSpacing.xl5),
        backgroundColor: darkHud
            ? (_internal ? ReviewHudColors.amber : ReviewHudColors.cyan)
            : AppColors.primary,
        foregroundColor: darkHud
            ? const Color(0xFF03101E)
            : AppColors.textOnAccent,
        shape: const RoundedRectangleBorder(borderRadius: AppRadius.md),
      ),
      icon: sending
          ? SizedBox.square(
              dimension: 18,
              child: CircularProgressIndicator(
                strokeWidth: 2,
                color: darkHud
                    ? const Color(0xFF03101E)
                    : AppColors.textOnAccent,
              ),
            )
          : Icon(
              _internal ? Icons.note_add_rounded : Icons.arrow_upward_rounded,
            ),
    );
  }
}

class SupportReplyLocked extends StatelessWidget {
  const SupportReplyLocked({
    this.message = 'Nhận xử lý hồ sơ để bắt đầu phản hồi',
    this.darkHud = false,
    super.key,
  });
  final String message;
  final bool darkHud;

  @override
  Widget build(BuildContext context) => Container(
    color: darkHud ? SupportWorkColors.panel : AppColors.bgCard,
    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
    child: Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Icon(
          CupertinoIcons.lock,
          size: 15,
          color: darkHud ? SupportWorkColors.cyan : AppColors.textMuted,
        ),
        const SizedBox(width: AppSpacing.sm),
        Flexible(
          child: Text(
            message,
            style: darkHud
                ? SupportWorkText.sans(
                    fontSize: 13,
                    color: SupportWorkColors.textSecondary,
                  )
                : AppTextStyles.bodySmall.copyWith(
                    color: AppColors.textSecondary,
                  ),
          ),
        ),
      ],
    ),
  );
}

class _VisibilityChip extends StatelessWidget {
  const _VisibilityChip({
    required this.icon,
    required this.label,
    required this.selected,
    required this.onTap,
    this.tone = AppColors.primary,
    this.darkHud = false,
  });

  final IconData icon;
  final String label;
  final bool selected;
  final VoidCallback onTap;
  final Color tone;
  final bool darkHud;

  @override
  Widget build(BuildContext context) => Semantics(
    selected: selected,
    button: true,
    child: Material(
      color: selected
          ? tone.withValues(alpha: darkHud ? .18 : .08)
          : Colors.transparent,
      borderRadius: AppRadius.sm,
      child: InkWell(
        onTap: onTap,
        borderRadius: AppRadius.sm,
        child: Container(
          constraints: const BoxConstraints(minHeight: 48),
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
          decoration: BoxDecoration(
            borderRadius: AppRadius.sm,
            border: Border.all(
              color: selected
                  ? tone.withValues(alpha: darkHud ? .65 : .35)
                  : (darkHud ? ReviewHudColors.border : AppColors.border),
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: 16, color: darkHud ? tone : AppColors.primary),
              const SizedBox(width: AppSpacing.xs),
              Flexible(
                child: Text(
                  label,
                  style: AppTextStyles.labelSmall.copyWith(
                    color: selected
                        ? (darkHud ? tone : AppColors.primary)
                        : (darkHud
                              ? ReviewHudColors.textSecondary
                              : AppColors.textSecondary),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}
