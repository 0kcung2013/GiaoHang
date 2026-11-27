import 'package:flutter/material.dart';
import '../../widgets/driver_ui_tokens.dart';

import 'package:giaohang_design/giaohang_design.dart';
import '../utils/driver_home_formatters.dart';
import '../driver_home_strings.dart';
import 'driver_order_offer_summary.dart';

class DriverContinueDeliveryButton extends StatelessWidget {
  const DriverContinueDeliveryButton({
    super.key,
    required this.status,
    required this.onTap,
    this.prominent = false,
    this.soft = true,
  });

  final String status;
  final VoidCallback onTap;
  final bool prominent;
  final bool soft;

  @override
  Widget build(BuildContext context) {
    final (label, icon) = switch (status) {
      'assigned' => ('Mở quy trình giao hàng', Icons.route_rounded),
      'picking_up' => ('Tiếp tục đến điểm lấy', Icons.storefront_rounded),
      'delivering' => ('Tiếp tục giao hàng', Icons.local_shipping_rounded),
      'return_approved' => (
        'Mở nhiệm vụ hoàn hàng',
        Icons.keyboard_return_rounded,
      ),
      'returning' => ('Tiếp tục hoàn hàng', Icons.navigation_rounded),
      _ => ('Xem hành trình', Icons.route_rounded),
    };
    return SizedBox(
      width: double.infinity,
      child: FilledButton.icon(
        onPressed: onTap,
        style: FilledButton.styleFrom(
          backgroundColor: prominent
              ? DriverColors.accent
              : DriverColors.accentLight,
          foregroundColor: DriverColors.primary,
          minimumSize: Size(48, prominent ? 52 : 48),
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.md,
            vertical: AppSpacing.md,
          ),
          shape: RoundedRectangleBorder(
            borderRadius: soft ? DriverRadius.full : DriverRadius.md,
          ),
          textStyle: AppTextStyles.labelLarge,
        ),
        icon: Icon(icon, size: 20),
        label: Text(label, textAlign: TextAlign.center),
      ),
    );
  }
}

class DriverRateCustomerAction extends StatelessWidget {
  const DriverRateCustomerAction({
    super.key,
    required this.alreadyRated,
    required this.isLoading,
    required this.onTap,
  });

  final bool alreadyRated;
  final bool isLoading;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    if (isLoading) {
      return const SizedBox(
        height: 40,
        child: Center(
          child: SizedBox(
            width: 18,
            height: 18,
            child: CircularProgressIndicator(strokeWidth: 2),
          ),
        ),
      );
    }

    if (alreadyRated) {
      return Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.md,
          vertical: AppSpacing.sm,
        ),
        decoration: BoxDecoration(
          color: DriverColors.success.withValues(alpha: 0.1),
          borderRadius: DriverRadius.md,
          border: Border.all(
            color: DriverColors.success.withValues(alpha: 0.25),
          ),
        ),
        child: Row(
          children: [
            const Icon(
              Icons.check_circle_rounded,
              size: 18,
              color: DriverColors.success,
            ),
            const SizedBox(width: AppSpacing.sm),
            Expanded(
              child: Text(
                'Đã đánh giá khách hàng',
                style: AppTextStyles.labelSmall.copyWith(
                  color: DriverColors.success,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ],
        ),
      );
    }

    return SizedBox(
      width: double.infinity,
      height: 42,
      child: OutlinedButton.icon(
        onPressed: onTap,
        icon: const Icon(Icons.star_outline_rounded, size: 18),
        label: const Text('Đánh giá khách hàng'),
        style: OutlinedButton.styleFrom(
          foregroundColor: DriverColors.primary,
          side: BorderSide(color: DriverColors.primary.withValues(alpha: 0.35)),
          shape: RoundedRectangleBorder(borderRadius: DriverRadius.md),
        ),
      ),
    );
  }
}

class DriverAcceptOrderButton extends StatelessWidget {
  const DriverAcceptOrderButton({
    super.key,
    required this.isLoading,
    required this.onTap,
    this.label = 'Nhận đơn',
    this.icon = Icons.check_circle_rounded,
    this.trailing,
    this.soft = true,
  });

  final bool isLoading;
  final VoidCallback? onTap;
  final String label;
  final IconData icon;
  final Widget? trailing;
  final bool soft;

  @override
  Widget build(BuildContext context) => FilledButton.icon(
    onPressed: isLoading ? null : onTap,
    icon: isLoading
        ? const SizedBox(
            width: 20,
            height: 20,
            child: CircularProgressIndicator(
              strokeWidth: 2,
              color: DriverColors.primary,
            ),
          )
        : Icon(icon, size: 20),
    label: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Flexible(
          child: Text(
            isLoading ? DriverOrderPresentationStrings.accepting : label,
          ),
        ),
        if (!isLoading && trailing != null) ...[
          const SizedBox(width: AppSpacing.sm),
          trailing!,
        ],
      ],
    ),
    style: FilledButton.styleFrom(
      backgroundColor: DriverColors.accent,
      foregroundColor: DriverColors.primary,
      disabledBackgroundColor: DriverColors.border,
      disabledForegroundColor: DriverColors.textSecondary,
      minimumSize: const Size(48, 52),
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.lg,
        vertical: AppSpacing.md,
      ),
      textStyle: AppTextStyles.labelLarge,
      shape: RoundedRectangleBorder(
        borderRadius: soft ? DriverRadius.full : DriverRadius.md,
      ),
    ),
  );
}

class DriverTransferOrderButton extends StatelessWidget {
  const DriverTransferOrderButton({
    super.key,
    required this.isLoading,
    required this.onTap,
    this.label = DriverHomeStrings.incomingOfferTransfer,
  });

  final bool isLoading;
  final VoidCallback? onTap;
  final String label;

  @override
  Widget build(BuildContext context) => TextButton.icon(
    onPressed: isLoading ? null : onTap,
    icon: isLoading
        ? const SizedBox(
            width: 20,
            height: 20,
            child: CircularProgressIndicator(
              strokeWidth: 2,
              color: DriverColors.textSecondary,
            ),
          )
        : const Icon(Icons.swap_horiz_rounded, size: 20),
    label: Text(
      isLoading ? DriverOrderPresentationStrings.transferring : label,
    ),
    style: TextButton.styleFrom(
      foregroundColor: DriverColors.textSecondary,
      minimumSize: const Size(48, 48),
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.lg,
        vertical: AppSpacing.md,
      ),
      textStyle: AppTextStyles.labelMedium,
      shape: const RoundedRectangleBorder(borderRadius: DriverRadius.full),
    ),
  );
}

class DriverOrderInfoRow extends StatelessWidget {
  const DriverOrderInfoRow({
    super.key,
    required this.icon,
    required this.text,
    this.iconColor = DriverColors.textMuted,
  });

  final IconData icon;
  final String text;
  final Color iconColor;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: 16, color: iconColor),
        const SizedBox(width: AppSpacing.sm),
        Expanded(
          child: Text(
            text.isEmpty ? 'Chưa cập nhật' : text,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: AppTextStyles.bodySmall.copyWith(
              color: DriverColors.textSecondary,
              height: 1.35,
            ),
          ),
        ),
      ],
    );
  }
}

class DriverMetaPill extends StatelessWidget {
  const DriverMetaPill({
    super.key,
    required this.icon,
    required this.text,
    this.emphasized = false,
  });

  final IconData icon;
  final String text;
  final bool emphasized;

  @override
  Widget build(BuildContext context) {
    final color = emphasized ? DriverColors.accent : DriverColors.textSecondary;
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.sm,
        vertical: AppSpacing.xs,
      ),
      decoration: BoxDecoration(
        color: emphasized ? DriverColors.accentLight : DriverColors.bgLight,
        borderRadius: DriverRadius.full,
        border: Border.all(
          color: emphasized
              ? DriverColors.accent.withValues(alpha: 0.24)
              : DriverColors.border,
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: color),
          const SizedBox(width: AppSpacing.xs),
          Text(
            text,
            style: AppTextStyles.labelSmall.copyWith(
              color: color,
              fontWeight: emphasized ? FontWeight.w700 : FontWeight.w600,
              letterSpacing: 0,
            ),
          ),
        ],
      ),
    );
  }
}

class DriverStatusBadge extends StatelessWidget {
  const DriverStatusBadge({super.key, required this.status});

  final String status;

  @override
  Widget build(BuildContext context) {
    final color = statusColor(status);
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.sm + 2,
        vertical: AppSpacing.xs,
      ),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: DriverRadius.full,
      ),
      child: Text(
        statusLabel(status),
        style: AppTextStyles.labelSmall.copyWith(
          color: color,
          fontWeight: FontWeight.w700,
          letterSpacing: 0,
        ),
      ),
    );
  }
}
