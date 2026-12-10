import 'package:flutter/material.dart';
import 'package:giaohang_design/giaohang_design.dart';

import '../../../core/theme/mobile_ui_style.dart';
import '../assistant_strings.dart';

class AssistantEntryCard extends StatelessWidget {
  const AssistantEntryCard({required this.onOpen, super.key});

  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context) {
    final style = MobileUiStyle.of(context);
    return Material(
      color: style.bgCard,
      shape: RoundedRectangleBorder(
        borderRadius: style.radius.lg,
        side: BorderSide(color: style.border),
      ),
      child: InkWell(
        key: const Key('help-center-ai-assistant'),
        onTap: onOpen,
        borderRadius: style.radius.lg,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 56),
          child: Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.lg,
              vertical: AppSpacing.md,
            ),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(AppSpacing.sm),
                  decoration: BoxDecoration(
                    color: style.accentLight,
                    borderRadius: style.radius.md,
                  ),
                  child: Icon(
                    Icons.auto_awesome_rounded,
                    color: style.accent,
                    size: 20,
                  ),
                ),
                const SizedBox(width: AppSpacing.md),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        AssistantStrings.entryTitle,
                        style: AppTextStyles.labelLarge.copyWith(
                          color: style.primary,
                        ),
                      ),
                      Text(
                        AssistantStrings.subtitle,
                        style: AppTextStyles.bodySmall.copyWith(
                          color: style.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: AppSpacing.sm),
                Icon(Icons.chevron_right_rounded, color: style.textSecondary),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
