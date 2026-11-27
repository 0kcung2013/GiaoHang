import 'package:flutter/material.dart';
import 'package:giaohang_design/giaohang_design.dart';

import 'support_ops_style.dart';

class SupportCaseInboxToolbar extends StatelessWidget {
  const SupportCaseInboxToolbar({
    required this.title,
    required this.search,
    required this.controls,
    required this.onRefresh,
    this.advanced,
    super.key,
  });

  final String title;
  final Widget search;
  final List<Widget> controls;
  final VoidCallback? onRefresh;
  final Widget? advanced;

  @override
  Widget build(BuildContext context) => Container(
    color: SupportOpsColors.cardBg,
    padding: const EdgeInsets.fromLTRB(
      AppSpacing.md,
      AppSpacing.md,
      AppSpacing.md,
      AppSpacing.sm,
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                title,
                style: AppTextStyles.headingMedium.copyWith(
                  color: SupportOpsColors.ink,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            IconButton(
              onPressed: onRefresh,
              tooltip: 'Làm mới',
              visualDensity: VisualDensity.compact,
              icon: const Icon(
                Icons.refresh_rounded,
                size: 19,
                color: SupportOpsColors.inkSecondary,
              ),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.sm),
        search,
        const SizedBox(height: AppSpacing.sm),
        Wrap(
          spacing: AppSpacing.sm,
          runSpacing: AppSpacing.xs,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: controls,
        ),
        if (advanced != null) advanced!,
      ],
    ),
  );
}

class SupportCaseInboxRow extends StatelessWidget {
  const SupportCaseInboxRow({
    required this.title,
    required this.reference,
    required this.status,
    required this.selected,
    required this.onOpen,
    super.key,
  });

  final String title;
  final String reference;
  final String status;
  final bool selected;
  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context) => Semantics(
    selected: selected,
    button: true,
    child: Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.md,
        AppSpacing.xs,
        AppSpacing.md,
        AppSpacing.xs,
      ),
      child: Material(
        color: selected ? SupportOpsColors.selectedBg : SupportOpsColors.cardBg,
        borderRadius: AppRadius.md,
        child: InkWell(
          borderRadius: AppRadius.md,
          hoverColor: SupportOpsColors.cardHover,
          onTap: onOpen,
          child: Container(
            width: double.infinity,
            constraints: const BoxConstraints(minHeight: 56),
            padding: const EdgeInsets.all(AppSpacing.md),
            decoration: BoxDecoration(
              borderRadius: AppRadius.md,
              border: Border.all(
                color: selected
                    ? SupportOpsColors.accent
                    : SupportOpsColors.cardBorder,
                width: selected ? 1.5 : 1,
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: AppTextStyles.labelMedium.copyWith(
                    color: SupportOpsColors.ink,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 6),
                Wrap(
                  spacing: AppSpacing.sm,
                  runSpacing: AppSpacing.xs,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    if (reference.isNotEmpty)
                      Text(
                        reference,
                        style: AppTextStyles.mono.copyWith(
                          fontSize: 12,
                          color: SupportOpsColors.inkSecondary,
                        ),
                      ),
                    if (status.isNotEmpty)
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 7,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: SupportOpsColors.subtleBg,
                          borderRadius: AppRadius.xs,
                          border: Border.all(
                            color: SupportOpsColors.cardBorder,
                          ),
                        ),
                        child: Text(
                          status,
                          style: AppTextStyles.labelSmall.copyWith(
                            color: SupportOpsColors.inkSecondary,
                            fontWeight: FontWeight.w600,
                            letterSpacing: 0,
                          ),
                        ),
                      ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    ),
  );
}
