import 'package:flutter/material.dart';
import 'package:giaohang_design/giaohang_design.dart';

import '../business_strings.dart';

AppBar businessAppBar(String title) => AppBar(
  backgroundColor: AppColors.bgLight,
  foregroundColor: AppColors.primary,
  surfaceTintColor: AppColors.bgLight,
  elevation: 0,
  centerTitle: false,
  title: Text(title, style: AppTextStyles.headingMedium),
);

ButtonStyle businessPrimaryButtonStyle() => FilledButton.styleFrom(
  backgroundColor: AppColors.accent,
  foregroundColor: AppColors.primary,
  minimumSize: const Size(48, 52),
  padding: const EdgeInsets.symmetric(
    horizontal: AppSpacing.lg,
    vertical: AppSpacing.md,
  ),
  shape: const RoundedRectangleBorder(borderRadius: AppRadius.md),
  textStyle: AppTextStyles.labelLarge,
);

class BusinessSurface extends StatelessWidget {
  const BusinessSurface({super.key, required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) => Material(
    color: AppColors.bgCard,
    shape: const RoundedRectangleBorder(
      borderRadius: AppRadius.lg,
      side: BorderSide(color: AppColors.border),
    ),
    clipBehavior: Clip.antiAlias,
    child: child,
  );
}

class BusinessNavigationTile extends StatelessWidget {
  const BusinessNavigationTile({
    super.key,
    required this.title,
    required this.icon,
    required this.onTap,
    this.subtitle,
    this.trailing,
    this.art,
  });
  final String title;
  final IconData icon;
  final VoidCallback? onTap;
  final String? subtitle;
  final Widget? trailing;
  final BusinessRoomArt? art;

  @override
  Widget build(BuildContext context) => InkWell(
    onTap: onTap,
    child: Padding(
      padding: const EdgeInsets.all(AppSpacing.lg),
      child: Row(
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: const BoxDecoration(
              color: AppColors.bgLight,
              borderRadius: AppRadius.md,
            ),
            child: art != null
                ? BusinessRoomIllustration(room: art!, size: 42)
                : Icon(icon, color: AppColors.primary, size: 22),
          ),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: AppTextStyles.labelMedium),
                if (subtitle != null) ...[
                  const SizedBox(height: AppSpacing.xs),
                  Text(
                    subtitle!,
                    style: AppTextStyles.bodySmall.copyWith(
                      color: AppColors.textSecondary,
                    ),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(width: AppSpacing.sm),
          trailing ??
              const Icon(
                Icons.chevron_right_rounded,
                color: AppColors.textSecondary,
                size: 22,
              ),
        ],
      ),
    ),
  );
}

class BusinessStatusBadge extends StatelessWidget {
  const BusinessStatusBadge({
    super.key,
    required this.label,
    this.color = AppColors.info,
  });
  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(
      horizontal: AppSpacing.sm,
      vertical: AppSpacing.xs,
    ),
    decoration: BoxDecoration(
      color: color.withValues(alpha: 0.09),
      borderRadius: AppRadius.sm,
    ),
    child: Text(
      label,
      style: AppTextStyles.bodySmall.copyWith(color: AppColors.textPrimary),
    ),
  );
}

class BusinessStatePanel extends StatelessWidget {
  const BusinessStatePanel({
    super.key,
    required this.message,
    this.onRetry,
    this.icon = Icons.inbox_outlined,
  });
  final String message;
  final VoidCallback? onRetry;
  final IconData icon;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: AppSpacing.xl2),
    child: Column(
      children: [
        Icon(icon, color: AppColors.textSecondary, size: 32),
        const SizedBox(height: AppSpacing.md),
        Text(
          message,
          textAlign: TextAlign.center,
          style: AppTextStyles.bodyMedium.copyWith(
            color: AppColors.textSecondary,
          ),
        ),
        if (onRetry != null) ...[
          const SizedBox(height: AppSpacing.sm),
          TextButton.icon(
            onPressed: onRetry,
            icon: const Icon(Icons.refresh_rounded, size: 20),
            label: const Text(BusinessText.retry),
            style: TextButton.styleFrom(
              foregroundColor: AppColors.primary,
              minimumSize: const Size(48, 48),
              textStyle: AppTextStyles.labelMedium,
            ),
          ),
        ],
      ],
    ),
  );
}

class BusinessLoading extends StatelessWidget {
  const BusinessLoading({super.key});

  @override
  Widget build(BuildContext context) => Semantics(
    label: BusinessText.loading,
    liveRegion: true,
    child: const Padding(
      padding: EdgeInsets.symmetric(vertical: AppSpacing.lg),
      child: LinearProgressIndicator(
        color: AppColors.accent,
        backgroundColor: AppColors.accentLight,
        borderRadius: AppRadius.full,
        minHeight: 3,
      ),
    ),
  );
}
