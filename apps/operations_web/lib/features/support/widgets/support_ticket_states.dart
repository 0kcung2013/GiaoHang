import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:giaohang_design/giaohang_design.dart';

import '../constants/support_ticket_strings.dart';
import 'support_work_theme.dart';

class SupportTicketLoading extends StatelessWidget {
  const SupportTicketLoading({super.key});

  @override
  Widget build(BuildContext context) {
    return Semantics(
      liveRegion: true,
      label: 'Đang tải yêu cầu hỗ trợ',
      child: Column(
        children: List.generate(
          3,
          (index) => Container(
            height: 112,
            margin: const EdgeInsets.only(bottom: AppSpacing.sm),
            padding: const EdgeInsets.all(AppSpacing.lg),
            decoration: BoxDecoration(
              color: AppColors.bgCard,
              borderRadius: AppRadius.md,
              border: Border.all(color: AppColors.border),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _Skeleton(width: index == 1 ? 220 : 280, height: 18),
                const SizedBox(height: AppSpacing.md),
                const _Skeleton(width: double.infinity, height: 12),
                const SizedBox(height: AppSpacing.sm),
                const _Skeleton(width: 190, height: 12),
                const Spacer(),
                const _Skeleton(width: 140, height: 16),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class SupportTicketEmpty extends StatelessWidget {
  const SupportTicketEmpty({
    required this.title,
    required this.subtitle,
    this.onRetry,
    super.key,
  });

  final String title;
  final String subtitle;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Center(
      child: SingleChildScrollView(
        primary: false,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 420),
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.xl2),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
              if (isDark)
                const SupportWorkIconBadge(
                  icon: CupertinoIcons.tray,
                  size: 48,
                  iconSize: 22,
                )
              else
                Container(
                  width: 72,
                  height: 72,
                  decoration: const BoxDecoration(
                    color: AppColors.accentLight,
                    borderRadius: AppRadius.xl,
                  ),
                  child: const Icon(
                    Icons.forum_outlined,
                    size: 34,
                    color: AppColors.accent,
                  ),
                ),
              const SizedBox(height: AppSpacing.lg),
              Text(
                title,
                textAlign: TextAlign.center,
                style: isDark
                    ? SupportWorkText.sans(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                        color: SupportWorkColors.text,
                      )
                    : AppTextStyles.headingMedium.copyWith(
                        color: AppColors.textPrimary,
                      ),
              ),
              const SizedBox(height: AppSpacing.sm),
              Text(
                subtitle,
                textAlign: TextAlign.center,
                style: isDark
                    ? SupportWorkText.sans(
                        fontSize: 13,
                        color: SupportWorkColors.textSecondary,
                      )
                    : AppTextStyles.bodyMedium.copyWith(
                        color: AppColors.textSecondary,
                      ),
              ),
              if (onRetry != null) ...[
                const SizedBox(height: AppSpacing.lg),
                SizedBox(
                  height: 44,
                  child: OutlinedButton.icon(
                    onPressed: onRetry,
                    style: OutlinedButton.styleFrom(
                      foregroundColor: isDark
                          ? SupportWorkColors.cyan
                          : AppColors.accent,
                      side: BorderSide(
                        color: isDark
                            ? SupportWorkColors.cyanBorder
                            : AppColors.border,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: isDark
                            ? SupportWorkRadius.controlBorder
                            : AppRadius.md,
                      ),
                    ),
                    icon: Icon(
                      isDark
                          ? CupertinoIcons.arrow_2_circlepath
                          : Icons.refresh_rounded,
                      size: 16,
                    ),
                    label: const Text(SupportTicketStrings.retry),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
      ),
    );
  }
}

class _Skeleton extends StatelessWidget {
  const _Skeleton({required this.width, required this.height});

  final double width;
  final double height;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: width,
      height: height,
      decoration: BoxDecoration(
        color: AppColors.border.withValues(alpha: 0.7),
        borderRadius: AppRadius.full,
      ),
    );
  }
}
