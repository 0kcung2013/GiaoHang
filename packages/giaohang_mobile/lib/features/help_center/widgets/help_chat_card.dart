import 'package:flutter/material.dart';
import '../../../core/theme/mobile_ui_style.dart';
import 'package:giaohang_design/giaohang_design.dart';

import '../help_center_strings.dart';

class HelpChatCard extends StatelessWidget {
  const HelpChatCard({required this.onChat, super.key});
  final VoidCallback onChat;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(AppSpacing.xl),
    decoration: BoxDecoration(
      color: MobileUiStyle.of(context).bgWarm,
      borderRadius: MobileUiStyle.of(context).radius.xl,
      border: Border.all(color: MobileUiStyle.of(context).accentLight),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Container(
              padding: const EdgeInsets.all(AppSpacing.md),
              decoration: BoxDecoration(
                color: MobileUiStyle.of(context).accentLight,
                borderRadius: MobileUiStyle.of(context).radius.lg,
              ),
              child: Icon(
                Icons.support_agent_rounded,
                color: MobileUiStyle.of(context).accent,
              ),
            ),
            const SizedBox(width: AppSpacing.md),
            Expanded(
              child: Text(
                HelpCenterStrings.chatTitle,
                style: AppTextStyles.headingMedium.copyWith(
                  color: MobileUiStyle.of(context).primary,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.md),
        Text(
          HelpCenterStrings.chatHint,
          style: AppTextStyles.bodyMedium.copyWith(
            color: MobileUiStyle.of(context).textSecondary,
          ),
        ),
        const SizedBox(height: AppSpacing.lg),
        FilledButton.icon(
          key: const Key('help-center-chat'),
          onPressed: onChat,
          style: FilledButton.styleFrom(
            backgroundColor: MobileUiStyle.of(context).accent,
            foregroundColor: MobileUiStyle.of(context).textOnAccent,
            minimumSize: const Size(48, 52),
            padding: const EdgeInsets.all(AppSpacing.md),
            shape: RoundedRectangleBorder(
              borderRadius: MobileUiStyle.of(context).radius.md,
            ),
            textStyle: AppTextStyles.labelLarge,
          ),
          icon: const Icon(Icons.forum_rounded, size: 20),
          label: const Text(HelpCenterStrings.chat),
        ),
      ],
    ),
  );
}
