import 'package:flutter/material.dart';
import '../../widgets/driver_ui_tokens.dart';

import 'package:giaohang_design/giaohang_design.dart';

import '../../../../../core/models/order_model.dart';
import '../../../../../core/utils/delivery_map_utils.dart';
import '../../../widgets/driver_swipe_action.dart';
import '../models/driver_delivery_workflow.dart';
import '../utils/driver_navigation_strings.dart';
import '../../../cancellation/driver_cancellation_strings.dart';
import 'driver_delivery_countdown.dart';
import '../models/driver_delivery_arrival.dart';
import '../utils/driver_delivery_arrival_strings.dart';

/// Thanh tác vụ gọn cho màn điều hướng: map luôn được ưu tiên diện tích.
class DriverNavigationArrivalBar extends StatelessWidget {
  const DriverNavigationArrivalBar({
    super.key,
    required this.order,
    required this.arrivedAtTarget,
    required this.pickupConfirmed,
    required this.isLoading,
    required this.onPrimaryAction,
    this.compactDetails = false,
    this.onContact,
    this.remainingDistanceMeters,
    this.remainingDurationSeconds,
    this.onConfirmPickupArrival,
    this.deliveryArrival,
    this.deliveryWait,
    this.onConfirmDeliveryArrival,
    this.onReportRecipient,
    this.arrivalError,
    this.onRetryArrival,
  });

  final OrderModel order;
  final bool arrivedAtTarget;
  final bool pickupConfirmed;
  final bool isLoading;
  final VoidCallback? onPrimaryAction;
  final bool compactDetails;
  final VoidCallback? onContact;
  final double? remainingDistanceMeters;
  final double? remainingDurationSeconds;
  final VoidCallback? onConfirmPickupArrival;
  final DriverDeliveryArrival? deliveryArrival;
  final Duration? deliveryWait;
  final VoidCallback? onConfirmDeliveryArrival;
  final VoidCallback? onReportRecipient;
  final String? arrivalError;
  final VoidCallback? onRetryArrival;

  @override
  Widget build(BuildContext context) {
    final workflow = DriverDeliveryWorkflow.fromStatus(
      order.status,
      pickupConfirmed: pickupConfirmed,
    );
    final enabled =
        workflow.canPerform(arrivedAtTarget: arrivedAtTarget) &&
        !isLoading &&
        onPrimaryAction != null;
    final confirmingArrival =
        (order.status == 'assigned' || order.status == 'picking_up') &&
        !pickupConfirmed &&
        order.pickupArrivedAt == null &&
        onConfirmPickupArrival != null;
    final deliveryArrivalFlow =
        order.status == 'delivering' && onConfirmDeliveryArrival != null;
    final confirmingDeliveryArrival =
        deliveryArrivalFlow && deliveryArrival?.arrivedAt == null;
    final actionLabel = confirmingDeliveryArrival
        ? DriverDeliveryArrivalStrings.swipeArrival
        : confirmingArrival
        ? DriverCancellationStrings.swipeArrived
        : workflow.primaryLabel;
    final progress = pickupConfirmed
        ? 'Sẵn sàng giao hàng'
        : arrivedAtTarget
        ? 'Bạn đã đến điểm dừng'
        : _remainingLabel();

    final swipeButton = DriverSwipeAction(
      key: const Key('driver-navigation-primary-action'),
      label: actionLabel,
      accent: DriverColors.accent,
      icon: confirmingArrival || confirmingDeliveryArrival
          ? Icons.location_on_rounded
          : workflow.primaryIcon,
      loading: isLoading,
      onCompleted: confirmingDeliveryArrival
          ? (arrivedAtTarget &&
                    !isLoading &&
                    deliveryArrival != null &&
                    arrivalError == null
                ? onConfirmDeliveryArrival
                : null)
          : enabled
          ? (confirmingArrival ? onConfirmPickupArrival : onPrimaryAction)
          : null,
    );

    if (compactDetails) {
      return Container(
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.screenH,
          AppSpacing.sm,
          AppSpacing.screenH,
          AppSpacing.sm,
        ),
        decoration: const BoxDecoration(
          color: DriverColors.bgCard,
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
          boxShadow: [
            BoxShadow(
              color: Color(0x0F0B1C30),
              blurRadius: 16,
              offset: Offset(0, -4),
            ),
          ],
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            swipeButton,
            if (workflow.requiresArrival && !arrivedAtTarget) ...[
              const SizedBox(height: 4),
              Text(
                DriverNavigationStrings.arriveToConfirm,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppTextStyles.labelSmall.copyWith(
                  color: DriverColors.textSecondary,
                  letterSpacing: 0,
                ),
              ),
            ],
          ],
        ),
      );
    }

    return Container(
      margin: const EdgeInsets.fromLTRB(
        AppSpacing.md,
        0,
        AppSpacing.md,
        AppSpacing.md,
      ),
      padding: const EdgeInsets.all(AppSpacing.sm),
      decoration: BoxDecoration(
        color: DriverColors.bgCard,
        borderRadius: DriverRadius.xl,
        border: Border.all(color: DriverColors.border),
        boxShadow: AppShadow.card,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (!deliveryArrivalFlow)
                      Text(
                        workflow.title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppTextStyles.labelMedium.copyWith(
                          color: DriverColors.textPrimary,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    if (!deliveryArrivalFlow) const SizedBox(height: 2),
                    if (const {
                      'assigned',
                      'picking_up',
                      'delivering',
                    }.contains(order.status))
                      DriverDeliveryCountdown(
                        key: ValueKey('delivery-countdown-${order.id}'),
                        deadline: order.estimatedDeliveryAt,
                        compact: true,
                        dark: false,
                      )
                    else
                      Text(
                        progress,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppTextStyles.labelSmall.copyWith(
                          color: DriverColors.textSecondary,
                          letterSpacing: 0,
                        ),
                      ),
                  ],
                ),
              ),
              if (onContact != null) ...[
                const SizedBox(width: AppSpacing.sm),
                Semantics(
                  button: true,
                  label: workflow.contactActionTooltip,
                  child: Tooltip(
                    message: workflow.contactActionTooltip,
                    child: Material(
                      color: DriverColors.accentLight,
                      borderRadius: DriverRadius.full,
                      clipBehavior: Clip.antiAlias,
                      child: InkWell(
                        key: const Key('driver-contact-target-action'),
                        onTap: onContact,
                        borderRadius: DriverRadius.full,
                        child: Container(
                          constraints: const BoxConstraints(minHeight: 48),
                          padding: const EdgeInsets.symmetric(
                            horizontal: AppSpacing.md,
                            vertical: AppSpacing.sm,
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                Icons.contact_phone_rounded,
                                color: DriverColors.accent,
                                size: 20,
                              ),
                              const SizedBox(width: AppSpacing.xs),
                              Text(
                                DriverNavigationStrings.contactAction,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: AppTextStyles.labelSmall.copyWith(
                                  color: DriverColors.textPrimary,
                                  fontWeight: FontWeight.w800,
                                  letterSpacing: 0,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          swipeButton,
          if (workflow.requiresArrival && !arrivedAtTarget) ...[
            const SizedBox(height: AppSpacing.xs),
            Text(
              DriverNavigationStrings.arriveToConfirm,
              style: AppTextStyles.bodySmall.copyWith(
                color: DriverColors.textSecondary,
              ),
            ),
          ],
          if (deliveryArrivalFlow) ...[
            const SizedBox(height: AppSpacing.xs),
            if (deliveryArrival == null || arrivalError != null)
              TextButton(
                onPressed: isLoading ? null : onRetryArrival,
                style: TextButton.styleFrom(
                  foregroundColor: DriverColors.accentInk,
                  minimumSize: const Size(48, 48),
                  textStyle: AppTextStyles.labelMedium,
                ),
                child: Text(
                  arrivalError ?? DriverDeliveryArrivalStrings.loading,
                ),
              )
            else if (deliveryArrival!.arrivedAt != null)
              TextButton.icon(
                key: const Key('driver-report-recipient-action'),
                onPressed: deliveryArrival!.canReport && !isLoading
                    ? onReportRecipient
                    : null,
                style: TextButton.styleFrom(
                  foregroundColor: DriverColors.accentInk,
                  disabledForegroundColor: DriverColors.textSecondary,
                  minimumSize: const Size(48, 48),
                  textStyle: AppTextStyles.labelMedium,
                ),
                icon: Icon(
                  deliveryArrival!.canReport
                      ? Icons.phone_disabled_rounded
                      : Icons.lock_clock_rounded,
                  size: 20,
                ),
                label: Text(
                  deliveryArrival!.canReport
                      ? DriverDeliveryArrivalStrings.reportRecipient
                      : '${DriverDeliveryArrivalStrings.remaining(deliveryWait ?? Duration.zero)} · Báo sự cố',
                ),
              ),
          ],
        ],
      ),
    );
  }

  String _remainingLabel() {
    final distance = remainingDistanceMeters;
    if (distance == null) return 'Đang xác định vị trí';
    final duration = remainingDurationSeconds;
    final time = duration == null
        ? ''
        : ' · ${DeliveryMapUtils.formatDuration(duration)}';
    return 'Còn ${DeliveryMapUtils.formatDistance(distance)}$time';
  }
}
