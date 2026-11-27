import 'package:flutter/material.dart';

import '../../../../../core/models/order_model.dart';
import '../../widgets/driver_stitch_style.dart';
import '../utils/driver_orders_strings.dart';

/// Cùng cách đọc tuyến lấy–giao cho lời mời và đơn đã nhận.
class DriverOrdersRoute extends StatelessWidget {
  const DriverOrdersRoute({super.key, required this.order});
  final OrderModel order;

  @override
  Widget build(BuildContext context) => Column(
    children: [
      _RoutePoint(
        label: DriverOrdersStrings.pickupLabel,
        address: order.pickupAddress,
        pickup: true,
      ),
      const SizedBox(height: 12),
      _RoutePoint(
        label: DriverOrdersStrings.deliveryLabel,
        address: order.deliveryAddress,
        pickup: false,
      ),
    ],
  );
}

class _RoutePoint extends StatelessWidget {
  const _RoutePoint({
    required this.label,
    required this.address,
    required this.pickup,
  });
  final String label;
  final String address;
  final bool pickup;

  @override
  Widget build(BuildContext context) => Row(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Container(
        width: 28,
        height: 28,
        decoration: BoxDecoration(
          color: pickup
              ? DriverStitchStyle.success.withValues(alpha: .1)
              : DriverStitchStyle.avatar,
          shape: BoxShape.circle,
        ),
        child: Icon(
          pickup ? Icons.trip_origin_rounded : Icons.location_on_outlined,
          size: 17,
          color: pickup
              ? DriverStitchStyle.success
              : DriverStitchStyle.accentInk,
        ),
      ),
      const SizedBox(width: 8),
      Expanded(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(label, style: DriverStitchStyle.caption),
            const SizedBox(height: 4),
            Text(
              address,
              style: DriverStitchStyle.value.copyWith(
                fontSize: 15,
                height: 1.5,
              ),
            ),
          ],
        ),
      ),
    ],
  );
}
