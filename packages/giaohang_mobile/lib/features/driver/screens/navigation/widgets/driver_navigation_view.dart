import 'package:flutter/material.dart';
import '../../widgets/driver_ui_tokens.dart';

import 'package:giaohang_design/giaohang_design.dart';
import '../../../../../core/models/order_model.dart';
import '../../../../../core/services/osrm_service.dart';
import '../../../../../core/utils/delivery_map_utils.dart';
import '../../../../risk_reports/data/risk_intervention_repository.dart';
import '../../../../risk_reports/data/participant_risk_report_query_repository.dart';
import '../../../../risk_reports/widgets/driver_risk_instruction_card.dart';
import '../../../../order_contact/widgets/driver_incoming_message_alert.dart';
import '../../../../order_contact/services/order_message_alert_transport.dart';
import '../../../../delivery_eta/widgets/order_eta_panel.dart';
import '../models/driver_delivery_workflow.dart';
import '../utils/driver_delivery_arrival_strings.dart';
import 'driver_help_actions.dart';
import 'driver_navigation_arrival_bar.dart';
import 'driver_delivery_arrival_region.dart';
import '../models/driver_delivery_arrival.dart';
import '../data/driver_delivery_arrival_repository.dart';
import 'driver_recipient_wait_region.dart';
import 'driver_order_details_layout.dart';
import 'driver_map_start_control.dart';
import '../../../../returns/models/return_redelivery_result.dart';
import '../../../cancellation/widgets/driver_cancel_order_action.dart';

class DriverNavigationView extends StatelessWidget {
  const DriverNavigationView({
    super.key,
    required this.order,
    required this.map,
    required this.arrivedAtTarget,
    required this.isUpdatingStatus,
    required this.onBack,
    required this.onFitMap,
    required this.onPrimaryAction,
    this.pickupConfirmed = false,
    this.routeCompleted = false,
    this.navigationStep,
    this.maneuverDistance,
    this.totalDistance,
    this.totalDuration,
    this.driverLatitude,
    this.driverLongitude,
    this.onContact,
    this.currentUserId,
    this.onOpenMessageChat,
    this.messageAlertTransport,
    this.riskInterventionRepository,
    this.onConfirmPickupArrival,
    this.onPrepareDeliveryArrival,
    this.onReportRecipient,
    this.deliveryArrivalRepository,
    this.recipientReportsRepository,
    this.onDriverReleased,
    this.showOrderDetails = false,
    this.initialShowMap = false,
    this.openMapSignal = 0,
    this.onOrderCancelled,
    this.showMapStart = false,
    this.simulationRunning = false,
    this.onStartSimulation,
    this.onStopSimulation,
    this.simulationRate = 1,
    this.onCycleSimulationRate,
    this.onReturnCancelled,
    this.monitoringPanel,
    this.onHoldOrder,
  });

  final OrderModel order;
  final Widget map;
  final bool arrivedAtTarget;
  final bool isUpdatingStatus;
  final VoidCallback onBack;
  final VoidCallback onFitMap;
  final VoidCallback? onPrimaryAction;
  final bool pickupConfirmed;
  final bool routeCompleted;
  final OsrmNavigationStep? navigationStep;
  final double? maneuverDistance;
  final double? totalDistance;
  final double? totalDuration;
  final double? driverLatitude;
  final double? driverLongitude;
  final VoidCallback? onContact;
  final String? currentUserId;
  final Future<void> Function()? onOpenMessageChat;
  final OrderMessageAlertTransport? messageAlertTransport;
  final RiskInterventionRepository? riskInterventionRepository;
  final VoidCallback? onConfirmPickupArrival;
  final Future<void> Function()? onPrepareDeliveryArrival;
  final VoidCallback? onReportRecipient;
  final DriverDeliveryArrivalRepository? deliveryArrivalRepository;
  final ParticipantRiskReportQueryRepository? recipientReportsRepository;
  final Future<void> Function()? onDriverReleased;
  final bool showOrderDetails;
  final bool initialShowMap;
  final int openMapSignal;
  final VoidCallback? onOrderCancelled;
  final bool showMapStart;
  final bool simulationRunning;
  final VoidCallback? onStartSimulation;
  final VoidCallback? onStopSimulation;
  final int simulationRate;
  final VoidCallback? onCycleSimulationRate;
  final ValueChanged<ReturnRedeliveryResult>? onReturnCancelled;
  final Widget? monitoringPanel;
  final VoidCallback? onHoldOrder;

  @override
  Widget build(BuildContext context) {
    final workflow = DriverDeliveryWorkflow.fromStatus(
      order.status,
      pickupConfirmed: pickupConfirmed,
    );
    final instruction = _NavigationInstructionCard(
      order: order,
      step: navigationStep,
      maneuverDistance: maneuverDistance,
      distance: totalDistance,
      duration: totalDuration,
      arrivedAtTarget: arrivedAtTarget,
      routeCompleted: routeCompleted,
      pickupConfirmed: pickupConfirmed,
    );
    Widget buildMap(VoidCallback back, {bool includeFooter = true}) => Scaffold(
      backgroundColor: DriverColors.bgLight,
      body: Stack(
        fit: StackFit.expand,
        children: [
          map,
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            child: SafeArea(
              bottom: false,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.lg,
                  AppSpacing.sm,
                  AppSpacing.lg,
                  0,
                ),
                child: Column(
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _MapControlButton(
                          icon: Icons.arrow_back_rounded,
                          tooltip: 'Quay lại',
                          onPressed: back,
                        ),
                        const SizedBox(width: AppSpacing.sm),
                        Expanded(
                          child: !includeFooter
                              ? instruction
                              : Align(
                                  alignment: Alignment.centerRight,
                                  child: _StatusPill(
                                    status: order.status,
                                    pickupConfirmed: pickupConfirmed,
                                  ),
                                ),
                        ),
                        if (includeFooter) ...[
                          const SizedBox(width: AppSpacing.sm),
                          DriverHelpActions(
                            order: order,
                            initialLatitude: driverLatitude,
                            initialLongitude: driverLongitude,
                            dark: true,
                            collapsed: true,
                          ),
                          const SizedBox(width: AppSpacing.sm),
                          _MapControlButton(
                            icon: Icons.my_location_rounded,
                            tooltip: 'Theo vị trí',
                            onPressed: onFitMap,
                          ),
                        ],
                      ],
                    ),
                    if (includeFooter) ...[
                      const SizedBox(height: AppSpacing.sm),
                      instruction,
                    ],
                    if (!showOrderDetails &&
                        workflow.allowsContactChat &&
                        currentUserId != null &&
                        onOpenMessageChat != null) ...[
                      const SizedBox(height: AppSpacing.sm),
                      Align(
                        alignment: Alignment.centerRight,
                        child: DriverIncomingMessageAlert(
                          orderId: order.id,
                          currentUserId: currentUserId!,
                          onOpenChat: onOpenMessageChat!,
                          transport: messageAlertTransport,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ),
          if (includeFooter)
            Positioned(
              left: 0,
              right: 0,
              bottom: 0,
              child: SafeArea(top: false, child: _footer()),
            ),
          if (!includeFooter)
            Positioned(
              left: AppSpacing.md,
              right: AppSpacing.md,
              bottom: AppSpacing.md,
              child: SafeArea(
                top: false,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        if (!arrivedAtTarget && showMapStart)
                          Flexible(
                            child: DriverMapStartControl(
                              running: simulationRunning,
                              onStart: onStartSimulation,
                              onStop: onStopSimulation,
                            ),
                          )
                        else
                          const SizedBox.shrink(),
                        if (!arrivedAtTarget &&
                            showMapStart &&
                            onCycleSimulationRate != null) ...[
                          const SizedBox(width: AppSpacing.sm),
                          DriverMapPlaybackRateControl(
                            rate: simulationRate,
                            onPressed: onCycleSimulationRate!,
                          ),
                        ],
                        const Spacer(),
                        const SizedBox(width: AppSpacing.sm),
                        _MapControlButton(
                          icon: Icons.my_location_rounded,
                          tooltip: 'Theo vị trí',
                          onPressed: onFitMap,
                        ),
                      ],
                    ),
                    if (_etaPanel(floatingMap: true) case final eta?) ...[
                      const SizedBox(height: AppSpacing.sm),
                      eta,
                    ],
                  ],
                ),
              ),
            ),
        ],
      ),
    );
    final view = showOrderDetails
        ? DriverOrderDetailsLayout(
            order: order,
            pickupConfirmed: pickupConfirmed,
            initialShowMap: initialShowMap,
            openMapSignal: openMapSignal,
            onBack: onBack,
            mapBuilder: (back) => buildMap(back, includeFooter: false),
            footer: _workflowFooter(compactDetails: true),
            etaPanel: _etaPanel(inDetailsScroll: true),
            monitoringPanel: monitoringPanel,
            onContact: onContact,
            driverLatitude: driverLatitude,
            driverLongitude: driverLongitude,
            messageAlert:
                workflow.allowsContactChat &&
                    currentUserId != null &&
                    onOpenMessageChat != null
                ? DriverIncomingMessageAlert(
                    key: ValueKey('driver-message-alert-${order.id}'),
                    orderId: order.id,
                    currentUserId: currentUserId!,
                    onOpenChat: onOpenMessageChat!,
                    transport: messageAlertTransport,
                  )
                : null,
            cancellationAction: DriverCancelOrderAction(
              order: order,
              pickupConfirmed: pickupConfirmed,
              onCancelled: onOrderCancelled,
            ),
            status: _StatusPill(
              status: order.status,
              pickupConfirmed: pickupConfirmed,
            ),
            notice: routeCompleted
                ? Text(
                    DriverDeliveryArrivalStrings.simulationStopped,
                    style: AppTextStyles.bodySmall.copyWith(
                      color: DriverColors.textSecondary,
                    ),
                  )
                : null,
            helpAction: DriverHelpActions(
              order: order,
              initialLatitude: driverLatitude,
              initialLongitude: driverLongitude,
              collapsed: true,
            ),
          )
        : buildMap(onBack);
    if (recipientReportsRepository == null ||
        riskInterventionRepository == null) {
      return view;
    }
    return DriverRecipientWaitRegion(
      key: ValueKey('recipient-wait-${order.id}'),
      order: order,
      reports: recipientReportsRepository!,
      interventions: riskInterventionRepository!,
      arrivalRepository: deliveryArrivalRepository,
      child: view,
    );
  }

  Widget _footer() => Column(
    mainAxisSize: MainAxisSize.min,
    children: [?_etaPanel(), _workflowFooter()],
  );

  Widget? _etaPanel({bool inDetailsScroll = false, bool floatingMap = false}) =>
      currentUserId != null &&
          const {'assigned', 'picking_up', 'delivering'}.contains(order.status)
      ? Padding(
          padding: inDetailsScroll || floatingMap
              ? EdgeInsets.zero
              : const EdgeInsets.all(AppSpacing.sm),
          child: OrderEtaPanel(
            order: order,
            showDetails: false,
            showTotal: true,
            floating: floatingMap,
            collapsible: floatingMap,
          ),
        )
      : null;

  Widget _workflowFooter({bool compactDetails = false}) =>
      riskInterventionRepository == null
      ? _arrivalBar(compactDetails: compactDetails)
      : DriverRiskInstructionRegion(
          order: order,
          pickupConfirmed: pickupConfirmed,
          onDriverReleased: onDriverReleased,
          repository: riskInterventionRepository!,
          onReturnCancelled: onReturnCancelled,
          builder: (_, blocksDelivery) => _arrivalBar(
            blocksDelivery: blocksDelivery,
            compactDetails: compactDetails,
          ),
        );

  Widget _arrivalBar({
    bool blocksDelivery = false,
    bool compactDetails = false,
  }) {
    if (order.status == 'delivering' && onPrepareDeliveryArrival != null) {
      return DriverDeliveryArrivalRegion(
        key: ValueKey('delivery-arrival-${order.id}'),
        orderId: order.id,
        beforeConfirm: onPrepareDeliveryArrival,
        repository: deliveryArrivalRepository,
        builder: (arrival, elapsed, loading, error, confirm, retry) =>
            _buildArrivalBar(
              blocksDelivery: blocksDelivery,
              compactDetails: compactDetails,
              deliveryArrival: arrival,
              deliveryWait: elapsed,
              arrivalLoading: loading,
              arrivalError: error,
              onConfirmDeliveryArrival: confirm,
              onRetryArrival: retry,
            ),
      );
    }
    return _buildArrivalBar(
      blocksDelivery: blocksDelivery,
      compactDetails: compactDetails,
    );
  }

  Widget _buildArrivalBar({
    bool blocksDelivery = false,
    bool compactDetails = false,
    DriverDeliveryArrival? deliveryArrival,
    Duration? deliveryWait,
    bool arrivalLoading = false,
    String? arrivalError,
    VoidCallback? onConfirmDeliveryArrival,
    VoidCallback? onRetryArrival,
  }) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (!blocksDelivery &&
            onHoldOrder != null &&
            arrivedAtTarget &&
            order.status == 'delivering' &&
            deliveryArrival?.arrivedAt != null &&
            arrivalError == null)
          TextButton.icon(
            onPressed: isUpdatingStatus || arrivalLoading ? null : onHoldOrder,
            style: TextButton.styleFrom(
              foregroundColor: DriverColors.info,
              minimumSize: const Size(48, 48),
              textStyle: AppTextStyles.labelMedium,
            ),
            icon: Builder(
              builder: (context) {
                const asset = 'assets/images/driver_hold_order.png';
                final theme = IconTheme.of(context);
                final color = theme.color!;
                final tint = color.withValues(alpha: color.a * theme.opacity!);
                return Image.asset(
                  asset,
                  package: 'giaohang_mobile',
                  width: theme.size,
                  height: theme.size,
                  color: tint,
                  excludeFromSemantics: true,
                  // Tests in giaohang_mobile use unprefixed asset paths.
                  errorBuilder: (_, _, _) => Image.asset(
                    asset,
                    width: theme.size,
                    height: theme.size,
                    color: tint,
                    excludeFromSemantics: true,
                  ),
                );
              },
            ),
            label: const Text('Giữ đơn'),
          ),
        DriverNavigationArrivalBar(
          order: order,
          arrivedAtTarget: arrivedAtTarget,
          pickupConfirmed: pickupConfirmed,
          isLoading: isUpdatingStatus || arrivalLoading,
          compactDetails: compactDetails,
          onPrimaryAction: blocksDelivery ? null : onPrimaryAction,
          onContact: onContact,
          remainingDistanceMeters: totalDistance,
          remainingDurationSeconds: totalDuration,
          onConfirmPickupArrival: blocksDelivery
              ? null
              : onConfirmPickupArrival,
          deliveryArrival: deliveryArrival,
          deliveryWait: deliveryWait,
          arrivalError: arrivalError,
          onRetryArrival: onRetryArrival,
          onConfirmDeliveryArrival: blocksDelivery
              ? null
              : onConfirmDeliveryArrival,
          onReportRecipient: blocksDelivery ? null : onReportRecipient,
        ),
      ],
    );
  }
}

class _NavigationInstructionCard extends StatelessWidget {
  const _NavigationInstructionCard({
    required this.order,
    required this.step,
    required this.maneuverDistance,
    required this.distance,
    required this.duration,
    required this.arrivedAtTarget,
    required this.pickupConfirmed,
    required this.routeCompleted,
  });

  final OrderModel order;
  final OsrmNavigationStep? step;
  final double? maneuverDistance;
  final double? distance;
  final double? duration;
  final bool arrivedAtTarget;
  final bool pickupConfirmed;
  final bool routeCompleted;

  @override
  Widget build(BuildContext context) {
    final isDelivery = order.status == 'delivering';
    final waitingToStartDelivery =
        order.status == 'picking_up' && pickupConfirmed;
    final fallbackTitle = isDelivery
        ? 'Đi đến điểm giao hàng'
        : 'Đi đến điểm lấy hàng';
    final title = waitingToStartDelivery
        ? 'Đã lấy hàng · Chờ cập nhật'
        : arrivedAtTarget
        ? (isDelivery ? 'Đã đến điểm giao' : 'Đã đến điểm lấy')
        : step?.instruction ?? fallbackTitle;
    final displayedDistance = maneuverDistance ?? distance;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(AppSpacing.sm),
      decoration: BoxDecoration(
        color: DriverColors.bgCard,
        borderRadius: DriverRadius.lg,
        border: Border.all(color: DriverColors.border),
        boxShadow: AppShadow.card,
      ),
      child: Row(
        children: [
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: DriverColors.accent,
              borderRadius: DriverRadius.md,
            ),
            child: Icon(
              arrivedAtTarget
                  ? Icons.location_on_rounded
                  : _maneuverIcon(step?.modifier),
              color: DriverColors.textOnAccent,
              size: 24,
            ),
          ),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: AppTextStyles.labelLarge.copyWith(
                    color: DriverColors.textPrimary,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: AppSpacing.xs),
                Wrap(
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Text(
                      routeCompleted
                          ? DriverDeliveryArrivalStrings.simulationStopped
                          : waitingToStartDelivery
                          ? 'GPS đang tạm dừng'
                          : displayedDistance == null
                          ? 'Đang tải lộ trình...'
                          : 'Còn ${DeliveryMapUtils.formatDistance(displayedDistance)}',
                      style: AppTextStyles.labelMedium.copyWith(
                        color: DriverColors.textSecondary,
                      ),
                    ),
                    if (!routeCompleted &&
                        !waitingToStartDelivery &&
                        duration != null) ...[
                      Container(
                        width: 3,
                        height: 3,
                        margin: const EdgeInsets.symmetric(
                          horizontal: AppSpacing.sm,
                        ),
                        decoration: const BoxDecoration(
                          color: DriverColors.accent,
                          shape: BoxShape.circle,
                        ),
                      ),
                      Text(
                        DeliveryMapUtils.formatDuration(duration!),
                        style: AppTextStyles.labelMedium.copyWith(
                          color: DriverColors.textSecondary,
                        ),
                      ),
                    ],
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  IconData _maneuverIcon(String? modifier) {
    return switch (modifier) {
      'left' || 'slight left' || 'sharp left' => Icons.turn_left_rounded,
      'right' || 'slight right' || 'sharp right' => Icons.turn_right_rounded,
      'uturn' => Icons.u_turn_left_rounded,
      _ => Icons.straight_rounded,
    };
  }
}

class _MapControlButton extends StatelessWidget {
  const _MapControlButton({
    required this.icon,
    required this.tooltip,
    required this.onPressed,
  });

  final IconData icon;
  final String tooltip;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: DriverColors.bgCard,
        shape: BoxShape.circle,
        border: Border.all(color: DriverColors.border.withValues(alpha: 0.85)),
        boxShadow: AppShadow.card,
      ),
      child: Material(
        color: Colors.transparent,
        shape: const CircleBorder(),
        clipBehavior: Clip.antiAlias,
        child: IconButton(
          constraints: const BoxConstraints.tightFor(width: 48, height: 48),
          onPressed: onPressed,
          tooltip: tooltip,
          icon: Icon(icon, color: DriverColors.primary, size: 22),
        ),
      ),
    );
  }
}

class _StatusPill extends StatelessWidget {
  const _StatusPill({required this.status, required this.pickupConfirmed});

  final String status;
  final bool pickupConfirmed;

  @override
  Widget build(BuildContext context) {
    final label = status == 'picking_up' && pickupConfirmed
        ? 'Đã lấy hàng'
        : switch (status) {
            'assigned' => 'Đã nhận đơn',
            'picking_up' => 'Đang lấy hàng',
            'delivering' => 'Đang giao hàng',
            'delivered' => 'Hoàn tất',
            'risk_hold' => 'Tạm giữ xử lý sự cố',
            _ => 'Đang cập nhật',
          };
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.md,
        vertical: AppSpacing.sm,
      ),
      decoration: BoxDecoration(
        color: DriverColors.bgCard,
        borderRadius: DriverRadius.full,
        boxShadow: AppShadow.card,
      ),
      child: Text(
        label,
        style: AppTextStyles.labelSmall.copyWith(
          color: DriverColors.accentInk,
          fontWeight: FontWeight.w800,
        ),
      ),
    );
  }
}
