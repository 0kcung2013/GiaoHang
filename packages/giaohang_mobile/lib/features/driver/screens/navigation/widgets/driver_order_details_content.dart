import 'dart:async';

import 'package:flutter/material.dart';
import 'package:giaohang_design/giaohang_design.dart';

import '../../../../../core/models/order_model.dart';
import '../../../finance/models/driver_goods_deposit.dart';
import 'driver_help_actions.dart';
import 'driver_order_detail_sections.dart';

class DriverOrderDetailsContent extends StatelessWidget {
  const DriverOrderDetailsContent({
    super.key,
    required this.order,
    this.pickupConfirmed = false,
    this.status,
    this.notice,
    this.cancellationAction,
    this.goodsDeposit,
    this.monitoringPanel,
    this.etaPanel,
    this.onOpenMap,
    this.onContact,
    this.driverLatitude,
    this.driverLongitude,
  });

  final OrderModel order;
  final bool pickupConfirmed;
  final Widget? status;
  final Widget? notice;
  final Widget? cancellationAction;
  final DriverGoodsDeposit? goodsDeposit;
  final Widget? monitoringPanel;
  final Widget? etaPanel;
  final VoidCallback? onOpenMap;
  final VoidCallback? onContact;
  final double? driverLatitude;
  final double? driverLongitude;

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      key: const ValueKey('driver-order-details-scroll'),
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.screenH,
        AppSpacing.sm,
        AppSpacing.screenH,
        AppSpacing.xl,
      ),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 560),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (monitoringPanel != null) ...[
                monitoringPanel!,
                const SizedBox(height: AppSpacing.md),
              ],
              if (notice != null) ...[
                notice!,
                const SizedBox(height: AppSpacing.md),
              ],
              DriverOrderSnapshotCard(
                order: order,
                pickupConfirmed: pickupConfirmed,
              ),
              if (etaPanel != null) ...[
                const SizedBox(height: AppSpacing.sm),
                etaPanel!,
              ],
              const SizedBox(height: AppSpacing.md),
              DriverOrderWaypointCard(
                order: order,
                pickupConfirmed: pickupConfirmed,
              ),
              const SizedBox(height: AppSpacing.md),
              DriverOrderPackageNoteCard(order: order),
              const SizedBox(height: AppSpacing.md),
              DriverOrderQuickActionsCard(
                onCall: onContact,
                onSupport: () => unawaited(
                  openDriverHelpMenuSheet(
                    context,
                    order: order,
                    initialLatitude: driverLatitude,
                    initialLongitude: driverLongitude,
                  ),
                ),
              ),
              const SizedBox(height: AppSpacing.md),
              DriverOrderDetailFinanceCard(
                order: order,
                goodsDeposit: goodsDeposit,
              ),
              if (cancellationAction != null) ...[
                const SizedBox(height: AppSpacing.md),
                cancellationAction!,
              ],
            ],
          ),
        ),
      ),
    );
  }
}
