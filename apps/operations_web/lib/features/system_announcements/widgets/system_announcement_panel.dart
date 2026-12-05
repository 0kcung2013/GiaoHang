import 'package:flutter/material.dart';
import 'package:giaohang_design/giaohang_design.dart';

import '../../support/widgets/support_ops_style.dart';
import '../../support_reviews/twin/review_hud_theme.dart';

class SystemAnnouncementPanel extends StatelessWidget {
  const SystemAnnouncementPanel({
    super.key,
    required this.title,
    required this.child,
    this.subtitle,
    this.action,
  });

  final String title;
  final String? subtitle;
  final Widget child;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final body = Container(
      padding: const EdgeInsets.all(AppSpacing.lg),
      decoration: BoxDecoration(
        color: isDark ? ReviewHudColors.surface : SupportOpsColors.cardBg,
        border: Border.all(
          color: isDark ? ReviewHudColors.border : SupportOpsColors.cardBorder,
        ),
        borderRadius: isDark ? BorderRadius.circular(6) : AppRadius.md,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              if (isDark) ...[
                Container(
                  width: 6,
                  height: 6,
                  decoration: const BoxDecoration(
                    color: ReviewHudColors.cyan,
                    boxShadow: [
                      BoxShadow(color: ReviewHudColors.cyan, blurRadius: 8),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
              ],
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Semantics(
                      header: true,
                      child: Text(
                        title,
                        style: AppTextStyles.headingSmall.copyWith(
                          color: isDark
                              ? ReviewHudColors.text
                              : SupportOpsColors.ink,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    if (subtitle != null) ...[
                      const SizedBox(height: 2),
                      Text(
                        subtitle!,
                        style: AppTextStyles.bodySmall.copyWith(
                          color: isDark
                              ? ReviewHudColors.textMuted
                              : SupportOpsColors.inkSecondary,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              ?action,
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          child,
        ],
      ),
    );
    return body;
  }
}
