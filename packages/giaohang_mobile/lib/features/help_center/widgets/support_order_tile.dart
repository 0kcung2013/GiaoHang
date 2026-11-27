import 'package:flutter/material.dart';
import '../../../core/theme/mobile_ui_style.dart';
import 'package:giaohang_design/giaohang_design.dart';

import '../../../core/models/order_model.dart';
import '../data/help_center_orders.dart';

class SupportOrderTile extends StatelessWidget {
  const SupportOrderTile({
    required this.order,
    required this.onTap,
    this.loading = false,
    super.key,
  });
  final OrderModel order;
  final VoidCallback? onTap;
  final bool loading;

  @override
  Widget build(BuildContext context) => Material(
    color: MobileUiStyle.of(context).bgCard,
    shape: RoundedRectangleBorder(
      borderRadius: MobileUiStyle.of(context).radius.lg,
      side: BorderSide(color: MobileUiStyle.of(context).border),
    ),
    clipBehavior: Clip.antiAlias,
    child: InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: Row(
          children: [
            Icon(
              Icons.inventory_2_rounded,
              color: MobileUiStyle.of(context).accent,
            ),
            const SizedBox(width: AppSpacing.md),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(order.trackingCode, style: AppTextStyles.mono),
                  Text(
                    helpOrderStatus(order.status),
                    style: AppTextStyles.labelSmall.copyWith(
                      color: MobileUiStyle.of(context).textSecondary,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  Text(
                    '${order.pickupAddress} → ${order.deliveryAddress}',
                    maxLines: 3,
                    overflow: TextOverflow.ellipsis,
                    style: AppTextStyles.bodySmall.copyWith(
                      color: MobileUiStyle.of(context).textSecondary,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: AppSpacing.sm),
            if (loading)
              SizedBox(
                width: 20,
                height: 20,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  color: MobileUiStyle.of(context).accent,
                ),
              )
            else
              Icon(
                Icons.chevron_right_rounded,
                color: MobileUiStyle.of(context).textSecondary,
              ),
          ],
        ),
      ),
    ),
  );
}
