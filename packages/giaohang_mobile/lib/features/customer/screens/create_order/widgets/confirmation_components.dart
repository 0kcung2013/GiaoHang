import 'package:flutter/material.dart';

import 'package:giaohang_design/giaohang_design.dart';

class ConfirmationCard extends StatelessWidget {
  const ConfirmationCard({
    super.key,
    required this.children,
    this.backgroundColor = AppColors.bgCard,
    this.borderColor,
  });

  final List<Widget> children;
  final Color backgroundColor;
  final Color? borderColor;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(AppSpacing.lg),
      decoration: BoxDecoration(
        color: backgroundColor,
        borderRadius: SoftMinimalismRadius.card,
        border: Border.all(color: borderColor ?? SoftMinimalismColors.outline),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: children,
      ),
    );
  }
}

class ConfirmationCardTitle extends StatelessWidget {
  const ConfirmationCardTitle({
    super.key,
    required this.icon,
    required this.title,
    this.accentColor = SoftMinimalismColors.accent,
    this.onEdit,
    this.editButtonKey,
  });

  final IconData icon;
  final String title;
  final Color accentColor;
  final VoidCallback? onEdit;
  final Key? editButtonKey;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          width: 32,
          height: 32,
          decoration: BoxDecoration(
            color: accentColor.withValues(alpha: 0.1),
            borderRadius: AppRadius.sm,
          ),
          child: Icon(icon, color: accentColor, size: 18),
        ),
        const SizedBox(width: AppSpacing.md),
        Expanded(
          child: Text(
            title,
            style: AppTextStyles.labelLarge.copyWith(
              color: SoftMinimalismColors.ink,
            ),
          ),
        ),
        if (onEdit != null)
          TextButton.icon(
            key: editButtonKey,
            onPressed: onEdit,
            icon: const Icon(Icons.edit_outlined, size: 16),
            label: const Text('Chỉnh sửa'),
            style: TextButton.styleFrom(
              foregroundColor: SoftMinimalismColors.accentInk,
              minimumSize: const Size(48, 40),
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.sm),
              visualDensity: VisualDensity.compact,
              textStyle: AppTextStyles.labelSmall.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
      ],
    );
  }
}

class ConfirmationRouteStep extends StatelessWidget {
  const ConfirmationRouteStep({
    super.key,
    required this.icon,
    required this.iconColor,
    required this.label,
    required this.address,
    required this.isEmpty,
  });

  final IconData icon;
  final Color iconColor;
  final String label;
  final String address;
  final bool isEmpty;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.xs),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: iconColor.withValues(alpha: 0.12),
              borderRadius: AppRadius.sm,
            ),
            child: Icon(icon, color: iconColor, size: 20),
          ),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: AppTextStyles.labelSmall.copyWith(
                    color: SoftMinimalismColors.muted,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  address,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: AppTextStyles.bodyMedium.copyWith(
                    color: isEmpty
                        ? SoftMinimalismColors.muted
                        : SoftMinimalismColors.ink,
                    height: 1.4,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class ConfirmationInfoRow extends StatelessWidget {
  const ConfirmationInfoRow({
    super.key,
    required this.icon,
    required this.label,
    required this.value,
  });

  final IconData icon;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: 18, color: SoftMinimalismColors.muted),
        const SizedBox(width: AppSpacing.md),
        Text(
          label,
          style: AppTextStyles.labelSmall.copyWith(
            color: SoftMinimalismColors.muted,
          ),
        ),
        const SizedBox(width: AppSpacing.sm),
        Expanded(
          child: Text(
            value,
            textAlign: TextAlign.end,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: AppTextStyles.bodyMedium.copyWith(
              color: SoftMinimalismColors.ink,
              height: 1.4,
            ),
          ),
        ),
      ],
    );
  }
}
