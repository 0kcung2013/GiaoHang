import 'package:flutter/material.dart';
import 'package:giaohang_design/giaohang_design.dart';
import '../../../../../core/models/order_model.dart';
import '../utils/order_hub_strings.dart';

const orderCardRoutePanelKey = Key('order-card-route-panel');

class OrderCardRoutePanel extends StatelessWidget {
  const OrderCardRoutePanel({super.key, required this.order});
  final OrderModel order;

  @override
  Widget build(BuildContext context) => Column(
    key: orderCardRoutePanelKey,
    children: [
      _RouteLine(
        label: OrderHubStrings.pickup,
        address: order.pickupAddress,
        icon: Icons.my_location_rounded,
        color: AppColors.markerPickup,
      ),
      const SizedBox(height: AppSpacing.sm),
      _RouteLine(
        label: OrderHubStrings.delivery,
        address: order.deliveryAddress,
        icon: Icons.location_on_outlined,
        color: AppColors.markerDrop,
      ),
    ],
  );
}

class _RouteLine extends StatelessWidget {
  const _RouteLine({
    required this.label,
    required this.address,
    required this.icon,
    required this.color,
  });
  final String label;
  final String address;
  final IconData icon;
  final Color color;

  @override
  Widget build(BuildContext context) => Semantics(
    label: '$label: $address',
    excludeSemantics: true,
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: 18, color: color),
        const SizedBox(width: AppSpacing.sm),
        Expanded(
          child: Text(
            address.isEmpty ? OrderHubStrings.missingAddress : address,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: AppTextStyles.bodySmall.copyWith(
              color: AppColors.textPrimary,
              height: 1.4,
            ),
          ),
        ),
      ],
    ),
  );
}
