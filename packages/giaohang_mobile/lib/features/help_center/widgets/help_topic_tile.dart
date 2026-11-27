import 'package:flutter/material.dart';
import '../../../core/theme/mobile_ui_style.dart';
import 'package:giaohang_design/giaohang_design.dart';

import '../help_center_strings.dart';
import '../models/help_topic.dart';

class HelpTopicTile extends StatelessWidget {
  const HelpTopicTile({required this.topic, required this.onChat, super.key});

  final HelpTopic topic;
  final VoidCallback onChat;

  @override
  Widget build(BuildContext context) => Material(
    color: MobileUiStyle.of(context).bgCard,
    shape: RoundedRectangleBorder(
      borderRadius: MobileUiStyle.of(context).radius.lg,
      side: BorderSide(color: MobileUiStyle.of(context).border),
    ),
    clipBehavior: Clip.antiAlias,
    child: ExpansionTile(
      key: PageStorageKey(topic.id),
      tilePadding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.lg,
        vertical: AppSpacing.xs,
      ),
      childrenPadding: const EdgeInsets.fromLTRB(
        AppSpacing.lg,
        0,
        AppSpacing.lg,
        AppSpacing.lg,
      ),
      shape: const Border(),
      collapsedShape: const Border(),
      iconColor: MobileUiStyle.of(context).accent,
      collapsedIconColor: MobileUiStyle.of(context).textSecondary,
      title: Text(
        topic.question,
        style: AppTextStyles.labelLarge.copyWith(
          color: MobileUiStyle.of(context).textPrimary,
        ),
      ),
      children: [
        Align(
          alignment: Alignment.centerLeft,
          child: Text(
            topic.answer,
            style: AppTextStyles.bodyMedium.copyWith(
              color: MobileUiStyle.of(context).textSecondary,
            ),
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        Align(
          alignment: Alignment.centerLeft,
          child: Text(
            HelpCenterStrings.stillNeedHelp,
            style: AppTextStyles.labelSmall.copyWith(
              color: MobileUiStyle.of(context).textSecondary,
            ),
          ),
        ),
        Align(
          alignment: Alignment.centerLeft,
          child: TextButton.icon(
            onPressed: onChat,
            style: TextButton.styleFrom(
              foregroundColor: MobileUiStyle.of(context).accentInk,
              textStyle: AppTextStyles.labelMedium,
              minimumSize: const Size(48, 48),
            ),
            icon: const Icon(Icons.support_agent_rounded, size: 20),
            label: const Text(HelpCenterStrings.chat),
          ),
        ),
      ],
    ),
  );
}
