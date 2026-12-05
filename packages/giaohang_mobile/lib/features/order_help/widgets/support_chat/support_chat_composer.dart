import 'package:flutter/material.dart';
import '../../../../core/theme/mobile_ui_style.dart';
import 'package:giaohang_design/giaohang_design.dart';

import '../../order_help_strings.dart';

class SupportChatComposer extends StatelessWidget {
  const SupportChatComposer({
    required this.controller,
    required this.sending,
    required this.started,
    required this.closed,
    required this.onSend,
    this.error,
    this.onNewRequest,
    this.unrestricted = false,
    this.onAttach,
    this.attachmentPreview,
    super.key,
  });

  final TextEditingController controller;
  final bool sending;
  final bool started;
  final bool closed;
  final String? error;
  final VoidCallback onSend;
  final VoidCallback? onNewRequest;
  final bool unrestricted;
  final VoidCallback? onAttach;
  final Widget? attachmentPreview;

  @override
  Widget build(BuildContext context) {
    if (closed) {
      return Container(
        width: double.infinity,
        padding: const EdgeInsets.all(AppSpacing.lg),
        decoration: BoxDecoration(
          color: MobileUiStyle.of(context).bgCard,
          border: Border(
            top: BorderSide(color: MobileUiStyle.of(context).border),
          ),
        ),
        child: SafeArea(
          top: false,
          child: Wrap(
            alignment: WrapAlignment.center,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: AppSpacing.sm,
            children: [
              Icon(
                Icons.check_circle_outline_rounded,
                color: MobileUiStyle.of(context).success,
                size: 20,
              ),
              const SizedBox(width: AppSpacing.sm),
              Text(
                OrderHelpStrings.supportConversationClosed,
                style: AppTextStyles.labelMedium.copyWith(
                  color: MobileUiStyle.of(context).textSecondary,
                ),
              ),
              if (onNewRequest != null)
                TextButton(
                  onPressed: sending ? null : onNewRequest,
                  child: const Text(OrderHelpStrings.sendNewSupportRequest),
                ),
            ],
          ),
        ),
      );
    }

    return Container(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.md,
        AppSpacing.sm,
        AppSpacing.md,
        AppSpacing.md,
      ),
      decoration: BoxDecoration(
        color: MobileUiStyle.of(context).bgCard,
        border: Border(
          top: BorderSide(color: MobileUiStyle.of(context).border),
        ),
        boxShadow: AppShadow.subtle,
      ),
      child: SafeArea(
        top: false,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            AnimatedSize(
              duration: AppDuration.fast,
              child: error == null
                  ? const SizedBox.shrink()
                  : Padding(
                      padding: const EdgeInsets.fromLTRB(
                        AppSpacing.xs,
                        0,
                        AppSpacing.xs,
                        AppSpacing.sm,
                      ),
                      child: Row(
                        children: [
                          Icon(
                            Icons.error_outline_rounded,
                            color: MobileUiStyle.of(context).error,
                            size: 17,
                          ),
                          const SizedBox(width: AppSpacing.xs),
                          Expanded(
                            child: Text(
                              error!,
                              style: AppTextStyles.bodySmall.copyWith(
                                color: MobileUiStyle.of(context).error,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
            ),
            if (attachmentPreview != null) attachmentPreview!,
            Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                if (onAttach != null) ...[
                  IconButton(
                    key: const Key('attach-support-chat-image'),
                    tooltip: 'Đính kèm ảnh',
                    onPressed: sending ? null : onAttach,
                    style: IconButton.styleFrom(
                      foregroundColor: MobileUiStyle.of(context).accentInk,
                      minimumSize: const Size.square(AppSpacing.xl5),
                    ),
                    icon: const Icon(Icons.add_photo_alternate_outlined),
                  ),
                  const SizedBox(width: AppSpacing.sm),
                ],
                Expanded(
                  child: TextField(
                    key: const Key('support-chat-composer'),
                    style: AppTextStyles.bodyMedium.copyWith(
                      color: MobileUiStyle.of(context).textPrimary,
                    ),
                    controller: controller,
                    enabled: !sending,
                    minLines: 1,
                    maxLines: 4,
                    maxLength: unrestricted ? null : 4000,
                    textCapitalization: TextCapitalization.sentences,
                    keyboardType: TextInputType.multiline,
                    decoration: InputDecoration(
                      hintStyle: AppTextStyles.bodyMedium.copyWith(
                        color: MobileUiStyle.of(context).textSecondary,
                      ),
                      hintMaxLines: 1,
                      hintText: started || unrestricted
                          ? 'Nhập tin nhắn...'
                          : 'Mô tả vấn đề cần hỗ trợ...',
                      counterText: '',
                      filled: true,
                      fillColor: MobileUiStyle.of(context).bgLight,
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: AppSpacing.lg,
                        vertical: AppSpacing.md,
                      ),
                      border: OutlineInputBorder(
                        borderRadius: MobileUiStyle.of(context).radius.lg,
                        borderSide: BorderSide(
                          color: MobileUiStyle.of(context).border,
                        ),
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: MobileUiStyle.of(context).radius.lg,
                        borderSide: BorderSide(
                          color: MobileUiStyle.of(context).border,
                        ),
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: MobileUiStyle.of(context).radius.lg,
                        borderSide: BorderSide(
                          color: MobileUiStyle.of(context).accent,
                          width: 1.5,
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: AppSpacing.sm),
                IconButton.filled(
                  key: const Key('send-support-chat-message'),
                  tooltip: started ? 'Gửi tin nhắn' : 'Bắt đầu trao đổi',
                  onPressed: sending ? null : onSend,
                  style: IconButton.styleFrom(
                    minimumSize: const Size(AppSpacing.xl5, AppSpacing.xl5),
                    backgroundColor: MobileUiStyle.of(context).accent,
                    foregroundColor: MobileUiStyle.of(context).textOnAccent,
                    disabledBackgroundColor: MobileUiStyle.of(
                      context,
                    ).accentLight,
                    disabledForegroundColor: MobileUiStyle.of(context).accent,
                  ),
                  icon: sending
                      ? SizedBox.square(
                          dimension: 18,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: MobileUiStyle.of(context).accent,
                          ),
                        )
                      : const Icon(Icons.arrow_upward_rounded),
                ),
              ],
            ),
            if (!started && !unrestricted) ...[
              const SizedBox(height: AppSpacing.sm),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xs),
                child: Text(
                  'Tin nhắn đầu tiên sẽ mở yêu cầu hỗ trợ cho đơn này.',
                  style: AppTextStyles.labelSmall.copyWith(
                    color: MobileUiStyle.of(context).textMuted,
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
