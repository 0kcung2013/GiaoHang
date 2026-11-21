import 'package:flutter/material.dart';
import 'package:giaohang_design/giaohang_design.dart';
import '../../../../../core/models/order_model.dart';
import '../../../../../core/utils/order_cargo_utils.dart';
import '../order_helpers.dart';
import '../utils/order_hub_strings.dart';
import '../utils/order_list_format.dart';
import 'order_card_route_panel.dart';

const orderCardDetailAffordanceKey = Key('order-card-detail-affordance');

class OrderCardContent extends StatelessWidget {
  const OrderCardContent({super.key, required this.order});
  final OrderModel order;

  @override
  Widget build(BuildContext context) {
    final status = OrderStatusView.fromStatus(
      order.effectiveStatusAt(DateTime.now()),
    );
    return Padding(
      padding: const EdgeInsets.all(AppSpacing.lg),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            spacing: AppSpacing.md,
            runSpacing: AppSpacing.xs,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Text(
                orderListCode(order),
                style: AppTextStyles.mono.copyWith(
                  color: AppColors.textSecondary,
                ),
              ),
              DecoratedBox(
                decoration: BoxDecoration(
                  color: status.color.withValues(alpha: 0.1),
                  borderRadius: AppRadius.sm,
                ),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.sm,
                    vertical: AppSpacing.xs,
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(status.icon, size: 14, color: status.color),
                      const SizedBox(width: AppSpacing.xs),
                      Flexible(
                        child: Text(
                          status.label,
                          style: AppTextStyles.labelSmall.copyWith(
                            color: AppColors.textPrimary,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          Text(
            cargoNameOrFallback(order),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: AppTextStyles.headingSmall,
          ),
          const SizedBox(height: AppSpacing.md),
          OrderCardRoutePanel(order: order),
          const SizedBox(height: AppSpacing.md),
          const Divider(height: 1, color: AppColors.border),
          const SizedBox(height: AppSpacing.sm),
          Row(
            children: [
              Expanded(
                child: Text(
                  order.recipientName?.trim().isNotEmpty == true
                      ? order.recipientName!
                      : OrderHubStrings.missingRecipient,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTextStyles.bodySmall.copyWith(
                    color: AppColors.textSecondary,
                  ),
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              Flexible(
                child: Text(
                  orderListPrice(order.totalPrice ?? order.deliveryFee),
                  style: AppTextStyles.labelMedium,
                ),
              ),
              const SizedBox(width: AppSpacing.xs),
              const Icon(
                Icons.chevron_right_rounded,
                key: orderCardDetailAffordanceKey,
                size: 20,
                color: AppColors.textSecondary,
              ),
            ],
          ),
        ],
      ),
    );
  }
}
