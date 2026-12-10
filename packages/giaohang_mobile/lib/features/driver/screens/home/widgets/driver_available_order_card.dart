import 'package:flutter/material.dart';
import '../../widgets/driver_ui_tokens.dart';
import 'package:giaohang_design/giaohang_design.dart';
import 'package:latlong2/latlong.dart';

import '../../../../../core/models/order_model.dart';
import '../../orders/widgets/driver_orders_route.dart';
import '../utils/driver_home_formatters.dart';
import 'driver_offer_countdown.dart';
import 'driver_order_offer_summary.dart';
import 'driver_order_distance_summary.dart';
import '../../widgets/driver_stitch_style.dart';

class DriverAvailableOrderCard extends StatelessWidget {
  const DriverAvailableOrderCard({
    super.key,
    required this.order,
    required this.actions,
    this.driverId,
    this.driverPosition,
    this.now,
    this.soft = false,
  });

  final OrderModel order;
  final String? driverId;
  final LatLng? driverPosition;
  final DateTime Function()? now;
  final Widget? actions;
  final bool soft;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(AppSpacing.xl),
    decoration: BoxDecoration(
      color: DriverColors.bgCard,
      borderRadius: soft ? DriverStitchStyle.cardRadius : DriverRadius.lg,
      border: soft ? null : Border.all(color: DriverColors.border),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (soft) ...[
          Text(displayOrderCode(order), style: DriverStitchStyle.value),
          const SizedBox(height: 8),
        ],
        Text(
          DriverOrderPresentationStrings.newOrder,
          style: soft ? DriverStitchStyle.heading : AppTextStyles.headingMedium,
        ),
        const SizedBox(height: AppSpacing.lg),
        Container(
          padding: soft ? const EdgeInsets.all(12) : EdgeInsets.zero,
          decoration: soft
              ? const BoxDecoration(
                  color: DriverStitchStyle.tintLow,
                  borderRadius: DriverRadius.xl,
                )
              : null,
          child: DriverOfferEarning(amount: order.offeredDriverIncome),
        ),
        const Divider(height: AppSpacing.xl3, color: DriverColors.border),
        if (soft) ...[
          DriverOrdersRoute(order: order),
          const SizedBox(height: 16),
          DriverOrderDistanceSummary(
            order: order,
            driverId: driverId,
            driverPosition: driverPosition,
            compact: true,
          ),
        ] else
          DriverOrderRouteSummary(
            order: order,
            driverId: driverId,
            driverPosition: driverPosition,
          ),
        const SizedBox(height: AppSpacing.lg),
        if (!soft)
          Text(
            displayOrderCode(order),
            style: AppTextStyles.mono.copyWith(
              color: DriverColors.textSecondary,
            ),
          ),
        if (order.offerExpiresAt != null) ...[
          const SizedBox(height: AppSpacing.lg),
          DriverOfferCountdown(
            expiresAt: order.offerExpiresAt!.isBefore(order.assignmentDeadline)
                ? order.offerExpiresAt!
                : order.assignmentDeadline,
            now: now,
          ),
        ],
        if (actions != null) ...[
          const SizedBox(height: AppSpacing.lg),
          actions!,
        ],
      ],
    ),
  );
}
