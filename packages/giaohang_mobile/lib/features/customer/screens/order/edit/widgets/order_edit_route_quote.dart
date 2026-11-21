import 'package:flutter/material.dart';
import 'package:giaohang_design/giaohang_design.dart';
import 'package:giaohang_domain/giaohang_domain.dart' show BusinessSettings;
import '../../../../../../core/models/order_model.dart';
import '../../utils/order_list_format.dart';
import '../customer_order_edit_service.dart';
import '../order_edit_strings.dart';

class OrderEditRouteQuote extends StatelessWidget {
  const OrderEditRouteQuote({
    super.key,
    required this.order,
    required this.quote,
    required this.busy,
    required this.feeLocked,
    required this.onCalculate,
  });
  final OrderModel order;
  final OrderEditQuote? quote;
  final bool busy, feeLocked;
  final VoidCallback onCalculate;
  @override
  Widget build(BuildContext context) {
    final platformFee = quote == null
        ? 0
        : BusinessSettings.calculatePlatformFee(
            quote!.deliveryFee,
            order.customerPlatformFeeRateBps,
          );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SizedBox(height: AppSpacing.sm),
        OutlinedButton.icon(
          onPressed: busy ? null : onCalculate,
          icon: const Icon(Icons.route_rounded),
          label: Text(
            busy && quote == null
                ? OrderEditStrings.quoting
                : OrderEditStrings.quote,
          ),
          style: OutlinedButton.styleFrom(
            foregroundColor: AppColors.primary,
            minimumSize: const Size(48, 48),
          ),
        ),
        if (quote != null) ...[
          const SizedBox(height: AppSpacing.sm),
          Text(
            '${OrderEditStrings.fee}: ${orderMoney(quote!.deliveryFee)} · ${(quote!.distanceMeters / 1000).toStringAsFixed(1)} km',
            style: AppTextStyles.labelMedium,
          ),
          Text(
            '${OrderEditStrings.platformFee}: ${orderMoney(platformFee)}',
            style: AppTextStyles.bodySmall,
          ),
          Text(
            '${OrderEditStrings.total}: ${orderMoney(quote!.deliveryFee + order.codCollectionAmount + platformFee)}',
            style: AppTextStyles.labelMedium,
          ),
        ],
        if (feeLocked)
          Padding(
            padding: const EdgeInsets.only(top: AppSpacing.sm),
            child: Text(
              OrderEditStrings.paidFeeLocked,
              style: AppTextStyles.bodySmall.copyWith(color: AppColors.error),
            ),
          ),
      ],
    );
  }
}
