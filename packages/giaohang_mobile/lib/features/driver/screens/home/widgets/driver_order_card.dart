import 'package:flutter/material.dart';
import '../../widgets/driver_ui_tokens.dart';
import '../../../recipient_hold/driver_held_order_card.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:latlong2/latlong.dart';

import 'package:giaohang_design/giaohang_design.dart';
import 'package:giaohang_domain/giaohang_domain.dart' show OrderReturnStatus;
import '../../../../../core/models/order_model.dart';
import '../../../../../core/providers/customer_providers.dart';
import '../../../../../core/providers/driver_nav_session_provider.dart';
import '../../../../../core/providers/driver_wallet_providers.dart';
import '../../../../../core/utils/money_formatter.dart';
import '../../../../../core/utils/order_cargo_utils.dart';
import '../../../../../core/widgets/order_cargo_info_block.dart';
import '../../../../returns/data/order_return_repository.dart';
import '../../../../returns/driver_return_navigation_screen.dart';
import '../../../../returns/models/return_redelivery_result.dart';
import '../../../../reviews/widgets/driver_rate_customer_sheet.dart';
import '../../navigation/driver_navigation_screen.dart';
import '../../navigation/driver_accepted_order_screen.dart';
import '../../navigation/widgets/driver_order_cancellation_guard.dart';
import '../utils/driver_home_formatters.dart';
import '../driver_home_strings.dart';
import '../providers/driver_offer_acceptance_provider.dart';
import 'driver_dashboard_order_card.dart';
import '../../orders/widgets/driver_orders_summary_card.dart';
import 'driver_order_card_components.dart';
import 'driver_order_distance_summary.dart';
import 'driver_order_finance_panel.dart';
import 'driver_available_order_card.dart';
import 'driver_offer_expiry_builder.dart';
import '../../../cancellation/driver_cancellation_providers.dart';
import '../../../cancellation/driver_cancellation_strings.dart';
import '../../../cancellation/widgets/driver_cancel_order_action.dart';
import '../../../offer_transfer/dialogs/confirm_order_transfer_sheet.dart';
import '../../../offer_transfer/driver_offer_transfer_strings.dart';
import '../../../offer_transfer/models/driver_offer_transfer_state.dart';
import '../../../offer_transfer/widgets/driver_transfer_limit_hint.dart';
import '../../../offer_transfer/utils/refresh_transfer_acceptance.dart';

/// Card đơn hàng dùng chung cho Tổng quan và danh sách đơn của tài xế.
///
/// File này chỉ giữ state/nghiệp vụ. Các thành phần trình bày được tách sang
/// [driver_order_card_components.dart].
class DriverOrderCard extends ConsumerStatefulWidget {
  const DriverOrderCard({
    super.key,
    required this.order,
    this.acceptDriverId,
    this.driverPosition,
    this.showCancelAction = false,
    this.showDashboardSummary = false,
    this.showOrdersSummary = false,
    this.returnRepository,
  });

  final OrderModel order;
  final String? acceptDriverId;
  final LatLng? driverPosition;
  final bool showCancelAction;
  final bool showDashboardSummary;
  final bool showOrdersSummary;
  final OrderReturnRepository? returnRepository;

  @override
  ConsumerState<DriverOrderCard> createState() => _DriverOrderCardState();
}

class _DriverOrderCardState extends ConsumerState<DriverOrderCard> {
  bool _isAccepting = false;
  bool _isTransferring = false;
  bool _isConfirmingTransfer = false;
  bool _isOpeningReturn = false;
  bool get _offerActionBusy =>
      _isAccepting || _isTransferring || _isConfirmingTransfer;

  Future<void> _acceptOrder() async {
    final driverId = widget.acceptDriverId;
    if (_offerActionBusy || driverId == null || driverId.isEmpty) {
      return;
    }
    final acceptance = ref
        .read(driverAcceptanceStateProvider(driverId))
        .valueOrNull;
    if (acceptance == null || acceptance.isLocked) {
      _showSnackBar(DriverCancellationStrings.lockError, isError: true);
      return;
    }
    if (!widget.order.isOfferedToDriverAt(driverId, acceptance.now())) {
      ref.invalidate(availableOrdersProvider(driverId));
      _showSnackBar(DriverHomeStrings.offerExpiredAction, isError: true);
      return;
    }
    final container = ProviderScope.containerOf(context, listen: false);
    final messenger = ScaffoldMessenger.of(context);

    final openAccepted = prepareDriverAcceptedOrderNavigation(
      context,
      widget.order.id,
      driverUserId: driverId,
    );
    setState(() => _isAccepting = true);
    try {
      await ref.read(driverOfferAcceptanceProvider)(
        widget.order,
        driverId,
        orderCodeHint: displayOrderCode(widget.order),
      );
      container.invalidate(availableOrdersProvider(driverId));
      container.invalidate(driverOrdersProvider(driverId));
      openAccepted();
    } catch (e) {
      container.invalidate(availableOrdersProvider(driverId));
      container.invalidate(driverOrdersProvider(driverId));
      if (messenger.mounted) {
        messenger.showSnackBar(
          SnackBar(
            content: Text(e.toString().replaceAll('Exception: ', '')),
            backgroundColor: DriverColors.error,
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _isAccepting = false);
    }
  }

  Future<void> _transferOrder() async {
    final driverId = widget.acceptDriverId;
    if (_offerActionBusy || driverId == null || driverId.isEmpty) {
      return;
    }
    final acceptance = ref
        .read(driverAcceptanceStateProvider(driverId))
        .valueOrNull;
    if (acceptance == null || acceptance.isLocked) return;
    final container = ProviderScope.containerOf(context, listen: false);
    final messenger = ScaffoldMessenger.of(context);
    setState(() => _isConfirmingTransfer = true);
    try {
      final confirmed = await showConfirmOrderTransferSheet(
        context,
        transfers: acceptance.transfers,
      );
      if (!confirmed || !mounted) return;
      if (!widget.order.isOfferedToDriverAt(driverId, acceptance.now())) {
        container.invalidate(availableOrdersProvider(driverId));
        _showSnackBar(DriverHomeStrings.offerExpiredAction, isError: true);
        return;
      }
      setState(() {
        _isConfirmingTransfer = false;
        _isTransferring = true;
      });
      await ref
          .read(customerOrderServiceProvider)
          .transferOrder(widget.order.id, driverId);
      container.invalidate(availableOrdersProvider(driverId));
      container.invalidate(driverOrdersProvider(driverId));
      final state = await refreshTransferAcceptance(container, driverId);
      if (messenger.mounted &&
          state?.isLocked == true &&
          state?.lockReason == DriverOfferTransferState.lockReason) {
        messenger.showSnackBar(
          const SnackBar(
            content: Text(DriverOfferTransferStrings.lockedMessage),
            backgroundColor: DriverColors.warning,
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    } catch (e) {
      container.invalidate(driverAcceptanceStateProvider(driverId));
      if (mounted) {
        _showSnackBar(
          e.toString().replaceAll('Exception: ', ''),
          isError: true,
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          _isConfirmingTransfer = false;
          _isTransferring = false;
        });
      }
    }
  }

  void _showSnackBar(String message, {bool isError = false}) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: isError ? DriverColors.error : DriverColors.success,
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  Future<void> _openNavigation() async {
    final order = widget.order;
    if (order.status == 'return_approved' || order.status == 'returning') {
      if (_isOpeningReturn) return;
      setState(() => _isOpeningReturn = true);
      try {
        final repository =
            widget.returnRepository ?? SupabaseOrderReturnRepository();
        final mission = await repository.fetchForOrder(order.id);
        if (!mounted) return;
        if (mission != null &&
            mission.status != OrderReturnStatus.cancelled &&
            mission.status != OrderReturnStatus.returned) {
          final result = await Navigator.of(context).push<Object?>(
            MaterialPageRoute<Object?>(
              builder: (_) => DriverReturnNavigationScreen(
                order: order,
                mission: mission,
                repository: repository,
              ),
            ),
          );
          if (!mounted) return;
          final driverId = order.driverId;
          if (driverId != null) {
            ref.invalidate(driverOrdersProvider(driverId));
          }
          ref.invalidate(orderByIdProvider(order.id));
          if (result is ReturnRedeliveryResult && mounted) {
            _pushDeliveryNavigation(result.order);
          }
          return;
        }
      } catch (_) {
        // Fallback sang màn điều hướng đơn nếu tạm thời chưa tải được bản ghi hoàn.
      } finally {
        if (mounted) setState(() => _isOpeningReturn = false);
      }
      if (!mounted) return;
    }
    _pushDeliveryNavigation(order);
  }

  void _pushDeliveryNavigation(
    OrderModel order, {
    bool initialShowMap = false,
  }) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => DriverOrderCancellationGuard(
          orderId: order.id,
          onCancelled: () {
            return ref
                .read(driverNavSessionsProvider.notifier)
                .remove(order.id);
          },
          child: DriverNavigationScreen(
            order: order,
            initialShowMap: initialShowMap,
          ),
        ),
      ),
    );
  }

  Future<void> _openRateCustomer() async {
    final order = widget.order;
    if (order.status != 'delivered') return;

    await showDriverRateCustomerSheet(context: context, order: order);
  }

  void _onCardTap() {
    if (isActiveDriverOrder(widget.order)) {
      _openNavigation();
    } else if (widget.order.status == 'delivered') {
      _openRateCustomer();
    }
  }

  @override
  Widget build(BuildContext context) {
    if (widget.order.isRecipientHeld) {
      return DriverHeldOrderCard(order: widget.order);
    }
    final order = widget.order;
    final isActive = isActiveDriverOrder(order);
    if (widget.showDashboardSummary && isActive) {
      return DriverDashboardOrderCard(
        order: order,
        onContinue: _openNavigation,
        cancellationAction: widget.showCancelAction
            ? DriverCancelOrderAction(order: order)
            : null,
      );
    }
    final color = statusColor(order.status);
    if (widget.showOrdersSummary && isActive) {
      return DriverOrdersSummaryCard(
        order: order,
        onOpen: _openNavigation,
        distance: DriverOrderDistanceSummary(
          order: order,
          driverPosition: widget.driverPosition,
        ),
        footer: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            DriverContinueDeliveryButton(
              status: order.status,
              onTap: _openNavigation,
              prominent: true,
              soft: true,
            ),
            if (widget.showCancelAction) ...[
              const SizedBox(height: AppSpacing.sm),
              DriverCancelOrderAction(order: order),
            ],
          ],
        ),
      );
    }
    final canAccept = widget.acceptDriverId != null && isAvailableOrder(order);
    final acceptance = canAccept
        ? ref
              .watch(driverAcceptanceStateProvider(widget.acceptDriverId!))
              .valueOrNull
        : null;
    final acceptanceBlocked =
        canAccept && (acceptance == null || acceptance.isLocked);
    final canContinueDelivery = !canAccept && isActive;
    final isDelivered = order.status == 'delivered';
    final canTap = isActive || isDelivered;
    final reviewAsync = isDelivered
        ? ref.watch(driverCustomerReviewProvider(order.id))
        : null;
    final walletBalance = canAccept
        ? ref.watch(driverWalletSummaryProvider).valueOrNull?.availableBalance
        : null;
    final requiredBalance = order.driverAdvanceAmount;
    final missingBalance = requiredBalance > 0 && walletBalance != null
        ? (requiredBalance - walletBalance).clamp(0, requiredBalance)
        : 0;
    final walletInsufficient = missingBalance > 0;
    if (order.status == 'pending' || order.status == 'confirmed') {
      return DriverAvailableOrderCard(
        order: order,
        driverId: widget.acceptDriverId,
        soft: widget.showOrdersSummary,
        driverPosition: widget.driverPosition,
        now: acceptance?.now,
        actions: !canAccept
            ? null
            : DriverOfferExpiryBuilder(
                order: order,
                now: acceptance?.now,
                builder: (context, expired) => Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    DriverAcceptOrderButton(
                      isLoading: _isAccepting,
                      soft: widget.showOrdersSummary,
                      label: acceptance == null
                          ? DriverHomeStrings.acceptanceChecking
                          : acceptanceBlocked
                          ? DriverCancellationStrings.lockTitle
                          : expired
                          ? DriverHomeStrings.offerExpiredAction
                          : walletInsufficient
                          ? 'Nạp ${formatVnd(missingBalance)}'
                          : 'Nhận đơn',
                      icon: walletInsufficient
                          ? Icons.add_card_rounded
                          : Icons.check_circle_rounded,
                      onTap: _offerActionBusy || acceptanceBlocked || expired
                          ? null
                          : walletInsufficient
                          ? () => context.go('/driver-home?tab=earnings')
                          : _acceptOrder,
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    DriverTransferOrderButton(
                      isLoading: _isTransferring,
                      onTap: _offerActionBusy || expired || acceptanceBlocked
                          ? null
                          : _transferOrder,
                    ),
                    if (acceptance?.transfers != null && !acceptanceBlocked)
                      DriverTransferLimitHint(state: acceptance!.transfers!),
                  ],
                ),
              ),
      );
    }

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: canTap ? _onCardTap : null,
        borderRadius: DriverRadius.lg,
        child: Container(
          clipBehavior: Clip.antiAlias,
          decoration: BoxDecoration(
            color: DriverColors.bgCard,
            borderRadius: DriverRadius.lg,
            border: Border.all(
              color: canAccept
                  ? DriverColors.accent.withValues(alpha: 0.28)
                  : DriverColors.border,
            ),
            boxShadow: AppShadow.subtle,
          ),
          child: Stack(
            children: [
              Positioned(
                left: 0,
                top: 0,
                bottom: 0,
                child: ColoredBox(
                  color: color,
                  child: const SizedBox(width: 4),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.xl,
                  AppSpacing.lg,
                  AppSpacing.lg,
                  AppSpacing.lg,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Container(
                          width: 40,
                          height: 40,
                          decoration: BoxDecoration(
                            color: color.withValues(alpha: 0.1),
                            shape: BoxShape.circle,
                          ),
                          child: Icon(
                            statusIcon(order.status),
                            color: color,
                            size: 20,
                          ),
                        ),
                        const SizedBox(width: AppSpacing.md),
                        Expanded(
                          child: Text(
                            displayOrderCode(order),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: AppTextStyles.labelMedium.copyWith(
                              color: DriverColors.textPrimary,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                        const SizedBox(width: AppSpacing.sm),
                        DriverStatusBadge(status: order.status),
                      ],
                    ),
                    const SizedBox(height: AppSpacing.md),
                    DriverOrderInfoRow(
                      icon: Icons.storefront_rounded,
                      iconColor: DriverColors.accent,
                      text: order.pickupAddress,
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    DriverOrderInfoRow(
                      icon: Icons.location_on_rounded,
                      iconColor: DriverColors.markerDrop,
                      text: order.deliveryAddress,
                    ),
                    const SizedBox(height: AppSpacing.md),
                    DriverOrderDistanceSummary(
                      order: order,
                      driverPosition: widget.driverPosition,
                    ),
                    if (hasCargoInfo(order)) ...[
                      const SizedBox(height: AppSpacing.md),
                      OrderCargoInfoBlock(order: order, compact: true),
                    ],
                    const SizedBox(height: AppSpacing.md),
                    DriverOrderFinancePanel(
                      order: order,
                      availableBalance: walletBalance,
                    ),
                    const SizedBox(height: AppSpacing.md),
                    Wrap(
                      spacing: AppSpacing.sm,
                      runSpacing: AppSpacing.sm,
                      children: [
                        DriverMetaPill(
                          icon: Icons.payments_outlined,
                          text: priceText(order),
                        ),
                        DriverMetaPill(
                          icon: Icons.local_shipping_rounded,
                          text: serviceTypeLabel(order.serviceType),
                        ),
                        DriverMetaPill(
                          icon: Icons.access_time_rounded,
                          text: createdTimeText(order),
                        ),
                      ],
                    ),
                    if (canContinueDelivery) ...[
                      const SizedBox(height: AppSpacing.lg),
                      DriverContinueDeliveryButton(
                        status: order.status,
                        onTap: _openNavigation,
                      ),
                      if (widget.showCancelAction) ...[
                        const SizedBox(height: AppSpacing.sm),
                        DriverCancelOrderAction(order: order),
                      ],
                    ],
                    if (isDelivered) ...[
                      const SizedBox(height: AppSpacing.lg),
                      DriverRateCustomerAction(
                        alreadyRated: reviewAsync?.valueOrNull != null,
                        isLoading: reviewAsync?.isLoading ?? false,
                        onTap: reviewAsync?.isLoading == true
                            ? null
                            : _openRateCustomer,
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
