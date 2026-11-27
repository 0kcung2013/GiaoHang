import 'package:flutter/material.dart';
import 'package:giaohang_design/giaohang_design.dart';

import '../models/support_ticket.dart';
import '../constants/support_ticket_strings.dart';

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
  final bool claimOnReply;
  final ValueChanged<CaseMessageVisibility> onVisibilityChanged;
  final VoidCallback onSend;

  bool get _internal => visibility == CaseMessageVisibility.internal;

  @override
  Widget build(BuildContext context) => Container(
    color: _internal
        ? AppColors.warning.withValues(alpha: .06)
        : SoftMinimalismColors.surface,
    padding: const EdgeInsets.fromLTRB(
      AppSpacing.lg,
      AppSpacing.sm,
      AppSpacing.lg,
      AppSpacing.md,
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (workQueue)
          _workMode()
        else ...[
          _modeChoices(),
          if (replyTemplate != null && !_internal)
            _replyTemplateButton(compact: false),
        ],
        const SizedBox(height: AppSpacing.sm),
        LayoutBuilder(
          builder: (context, constraints) {
            final field = _messageField(context);
            final action = _sendButton();
            final scale = MediaQuery.textScalerOf(context).scale(14) / 14;
            if (workQueue && constraints.maxWidth < 380 * scale) {
              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  field,
                  const SizedBox(height: AppSpacing.sm),
                  Align(
                    alignment: AlignmentDirectional.centerEnd,
                    child: action,
                  ),
                ],
              );
            }
            return Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Expanded(child: field),
                const SizedBox(width: AppSpacing.sm),
                action,
              ],
            );
          },
        ),
      ],
    ),
  );

  Widget _workMode() => Row(
    children: [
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
            style: AppTextStyles.labelSmall.copyWith(
              color: SoftMinimalismColors.muted,
            ),
          ),
        ),
      ),
      if (replyTemplate != null && !_internal)
        _replyTemplateButton(compact: true),
      if (!claimOnReply)
        IconButton(
          isSelected: _internal,
          tooltip: _internal
              ? SupportTicketStrings.sendReply
              : SupportTicketStrings.internalNote,
          icon: const Icon(Icons.lock_outline_rounded, size: 20),
          selectedIcon: const Icon(Icons.lock_rounded, size: 20),
          onPressed: sending
              ? null
              : () => onVisibilityChanged(
                  _internal
                      ? CaseMessageVisibility.public
                      : CaseMessageVisibility.internal,
                ),
        ),
    ],
  );

  Widget _modeChoices() => Wrap(
    spacing: AppSpacing.sm,
    runSpacing: AppSpacing.sm,
    children: [
      _VisibilityChip(
        icon: Icons.person_outline_rounded,
        label: SupportTicketStrings.replyTo(recipientLabel),
        selected: !_internal,
        onTap: () => onVisibilityChanged(CaseMessageVisibility.public),
      ),
      _VisibilityChip(
        icon: Icons.lock_outline_rounded,
        label: SupportTicketStrings.internalNote,
        tone: AppColors.warning,
        selected: _internal,
        onTap: () => onVisibilityChanged(CaseMessageVisibility.internal),
      ),
    ],
  );

  Widget _replyTemplateButton({required bool compact}) =>
      ValueListenableBuilder<TextEditingValue>(
        valueListenable: controller,
        builder: (context, value, _) {
          void fillTemplate() {
            controller.text = replyTemplate!;
            controller.selection = TextSelection.collapsed(
              offset: controller.text.length,
            );
          }

          final useTemplate = sending || value.text.isNotEmpty
              ? null
              : fillTemplate;
          return compact
              ? IconButton(
                  tooltip: SupportTicketStrings.shortReplyTemplate,
                  onPressed: useTemplate,
                  icon: const Icon(Icons.edit_note_rounded, size: 20),
                )
              : TextButton.icon(
                  onPressed: useTemplate,
                  icon: const Icon(Icons.edit_note_rounded),
                  label: const Text(SupportTicketStrings.useReplyTemplate),
                );
        },
      );

  Widget _messageField(BuildContext context) => TextField(
    key: const Key('support-case-message-field'),
    controller: controller,
    autofocus: workQueue && MediaQuery.sizeOf(context).width >= 960,
    enabled: !sending,
    minLines: 1,
    maxLines: 3,
    maxLength: 4000,
    style: AppTextStyles.bodyMedium,
    decoration: InputDecoration(
      hintText: _internal
          ? SupportTicketStrings.internalHint
          : workQueue
          ? SupportTicketStrings.shortReplyHint
          : SupportTicketStrings.replyHint,
      counterText: '',
      errorText: error,
      errorMaxLines: 2,
      filled: true,
      fillColor: workQueue
          ? SoftMinimalismColors.background
          : AppColors.bgLight,
      border: const OutlineInputBorder(
        borderRadius: AppRadius.md,
        borderSide: BorderSide(color: AppColors.border),
      ),
      enabledBorder: const OutlineInputBorder(
        borderRadius: AppRadius.md,
        borderSide: BorderSide(color: AppColors.border),
      ),
      focusedBorder: const OutlineInputBorder(
        borderRadius: AppRadius.md,
        borderSide: BorderSide(color: AppColors.borderFocus, width: 1.5),
      ),
      contentPadding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.lg,
        vertical: AppSpacing.md,
      ),
    ),
  );

  Widget _sendButton() {
    const key = Key('send-support-case-message');
    if (workQueue) {
      final label = claimOnReply
          ? SupportTicketStrings.claimAndReply
          : _internal
          ? SupportTicketStrings.workSaveNote
          : SupportTicketStrings.workReplyLabel;
      return FilledButton(
        key: key,
        onPressed: sending ? null : onSend,
        style: FilledButton.styleFrom(
          minimumSize: const Size(48, 48),
          backgroundColor: _internal
              ? SoftMinimalismColors.tint
              : SoftMinimalismColors.accent,
          foregroundColor: SoftMinimalismColors.ink,
        ),
        child: Text(label, textAlign: TextAlign.center),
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
        backgroundColor: AppColors.primary,
        foregroundColor: AppColors.textOnAccent,
        shape: const RoundedRectangleBorder(borderRadius: AppRadius.md),
      ),
      icon: sending
          ? const SizedBox.square(
              dimension: 18,
              child: CircularProgressIndicator(
                strokeWidth: 2,
                color: AppColors.textOnAccent,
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
    super.key,
  });
  final String message;

  @override
  Widget build(BuildContext context) => Container(
    color: AppColors.bgCard,
    padding: const EdgeInsets.all(AppSpacing.lg),
    child: Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        const Icon(
          Icons.lock_person_outlined,
          size: 18,
          color: AppColors.textMuted,
        ),
        const SizedBox(width: AppSpacing.sm),
        Flexible(
          child: Text(
            message,
            style: AppTextStyles.bodySmall.copyWith(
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
  });

  final IconData icon;
  final String label;
  final bool selected;
  final VoidCallback onTap;
  final Color tone;

  @override
  Widget build(BuildContext context) => Semantics(
    selected: selected,
    button: true,
    child: Material(
      color: selected ? tone.withValues(alpha: .08) : Colors.transparent,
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
              color: selected ? tone.withValues(alpha: .35) : AppColors.border,
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: 16, color: AppColors.primary),
              const SizedBox(width: AppSpacing.xs),
              Flexible(
                child: Text(
                  label,
                  style: AppTextStyles.labelSmall.copyWith(
                    color: selected
                        ? AppColors.primary
                        : AppColors.textSecondary,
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
