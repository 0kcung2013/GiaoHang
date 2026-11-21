import 'package:flutter/material.dart';
import 'package:giaohang_design/giaohang_design.dart';

import '../../../../core/models/customer_wallet.dart';
import '../../../../core/utils/money_formatter.dart';
import '../business_strings.dart';
import '../utils/business_activity_formatters.dart';
import 'business_ui.dart';

class BusinessActivityTile extends StatelessWidget {
  const BusinessActivityTile({
    super.key,
    required this.row,
    required this.kind,
    required this.onTap,
  });
  final Map<String, dynamic> row;
  final String kind;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: AppSpacing.md),
    child: BusinessSurface(
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.lg),
          child: kind == 'orders'
              ? _OrderContent(row: row)
              : _LedgerContent(row: row, kind: kind),
        ),
      ),
    ),
  );
}

class _OrderContent extends StatelessWidget {
  const _OrderContent({required this.row});
  final Map<String, dynamic> row;

  @override
  Widget build(BuildContext context) {
    final fees =
        ((row['delivery_fee'] as num?) ?? 0) +
        ((row['customer_platform_fee_amount'] as num?) ?? 0);
    final status = row['status'];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Wrap(
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: AppSpacing.sm,
          runSpacing: AppSpacing.sm,
          children: [
            Text(
              '${row['tracking_code'] ?? '—'}',
              style: AppTextStyles.headingSmall,
            ),
            BusinessStatusBadge(
              label: businessOrderStatus(status),
              color: status == 'delivered'
                  ? AppColors.success
                  : status == 'cancelled'
                  ? AppColors.error
                  : AppColors.info,
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.lg),
        _AddressLine(
          address: '${row['pickup_address'] ?? '—'}',
          icon: Icons.storefront_outlined,
          color: AppColors.markerPickup,
        ),
        const SizedBox(height: AppSpacing.sm),
        _AddressLine(
          address: '${row['delivery_address'] ?? '—'}',
          icon: Icons.location_on_outlined,
          color: AppColors.markerDrop,
        ),
        const SizedBox(height: AppSpacing.md),
        Text(
          '${row['creator_name'] ?? '—'} · ${businessDate(row['created_at'])}',
          style: AppTextStyles.bodySmall.copyWith(
            color: AppColors.textSecondary,
          ),
        ),
        const Divider(height: AppSpacing.xl2, color: AppColors.border),
        Wrap(
          spacing: AppSpacing.sm,
          runSpacing: AppSpacing.xs,
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            Text(
              BusinessText.serviceFees,
              style: AppTextStyles.bodySmall.copyWith(
                color: AppColors.textSecondary,
              ),
            ),
            Text(formatVnd(fees.round()), style: AppTextStyles.labelLarge),
          ],
        ),
      ],
    );
  }
}

class _AddressLine extends StatelessWidget {
  const _AddressLine({
    required this.address,
    required this.icon,
    required this.color,
  });
  final String address;
  final IconData icon;
  final Color color;

  @override
  Widget build(BuildContext context) => Row(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Icon(icon, color: color, size: 20),
      const SizedBox(width: AppSpacing.sm),
      Expanded(
        child: Text(
          address,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          style: AppTextStyles.bodySmall,
        ),
      ),
    ],
  );
}

class _LedgerContent extends StatelessWidget {
  const _LedgerContent({required this.row, required this.kind});
  final Map<String, dynamic> row;
  final String kind;

  @override
  Widget build(BuildContext context) {
    final tx = kind == 'transactions'
        ? CustomerWalletTransaction.fromJson(row)
        : null;
    final credit = (tx?.availableDelta ?? 0) >= 0;
    final color = tx == null
        ? AppColors.primary
        : credit
        ? AppColors.success
        : AppColors.primary;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: color.withValues(alpha: 0.08),
                borderRadius: AppRadius.md,
              ),
              child: Icon(
                tx == null
                    ? Icons.history_rounded
                    : credit
                    ? Icons.south_west_rounded
                    : Icons.north_east_rounded,
                size: 22,
                color: color,
              ),
            ),
            const SizedBox(width: AppSpacing.md),
            Expanded(
              child: Text(
                tx?.label ?? businessEventLabel(row['event_type']),
                style: AppTextStyles.headingSmall,
              ),
            ),
            const Icon(
              Icons.chevron_right_rounded,
              color: AppColors.textSecondary,
              size: 20,
            ),
          ],
        ),
        if (tx != null) ...[
          const SizedBox(height: AppSpacing.md),
          Text(
            '${credit ? '+' : ''}${formatVnd(tx.availableDelta)}',
            style: AppTextStyles.headingLarge.copyWith(
              color: AppColors.primary,
            ),
          ),
          if (tx.paymentState == 'reserved') ...[
            const SizedBox(height: AppSpacing.sm),
            const Align(
              alignment: AlignmentDirectional.centerStart,
              child: BusinessStatusBadge(label: BusinessText.reserved),
            ),
          ],
        ],
        const SizedBox(height: AppSpacing.md),
        if (row['tracking_code'] != null) ...[
          Text('${row['tracking_code']}', style: AppTextStyles.labelMedium),
          const SizedBox(height: AppSpacing.xs),
        ],
        Text(
          '${row['creator_name'] ?? row['actor_name'] ?? '—'} · ${businessDate(row['created_at'])}',
          style: AppTextStyles.bodySmall.copyWith(
            color: AppColors.textSecondary,
          ),
        ),
      ],
    );
  }
}
