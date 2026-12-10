import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'package:giaohang_design/giaohang_design.dart';
import '../../../../../core/models/order_model.dart';
import '../../../../../core/providers/customer_providers.dart';
import '../../../../order_help/data/customer_support_ticket_repository.dart';
import '../../../../reviews/widgets/order_review_section.dart';
import '../../../../order_handoff/widgets/customer_pickup_code_card.dart';
import '../../../../risk_reports/data/participant_risk_report_query_repository.dart';
import '../../../widgets/delivery_proof/customer_delivery_proof_section.dart';
import '../../tracking/widgets/assigned_driver_card.dart';
import '../order_helpers.dart';
import 'order_detail_strings.dart';
import 'widgets/order_cancel_section.dart';
import 'widgets/order_detail_activity.dart';
import 'widgets/order_detail_expandable.dart';
import 'widgets/order_detail_header.dart';
import 'widgets/order_detail_information.dart';
import 'widgets/order_tracking_action.dart';
import 'widgets/order_recreate_action.dart';
import 'widgets/order_print_label_action.dart';
import 'widgets/order_risk_report_section.dart';
import '../../create_order/models/order_recreate_draft.dart';
import '../edit/order_edit_draft.dart';
import '../edit/order_edit_sheet.dart';
import '../edit/order_edit_strings.dart';

const orderDetailSheetKey = Key('order-detail-sheet');

void showOrderDetailSheet({
  required BuildContext context,
  required String customerId,
  required OrderModel order,
  ParticipantSupportTicketRepository? supportRepository,
  ParticipantRiskReportQueryRepository? riskRepository,
}) {
  showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: Colors.transparent,
    builder: (_) => OrderDetailSheet(
      customerId: customerId,
      order: order,
      supportRepository: supportRepository,
      riskRepository: riskRepository,
    ),
  );
}

class OrderDetailSheet extends ConsumerStatefulWidget {
  const OrderDetailSheet({
    super.key,
    required this.customerId,
    required this.order,
    this.supportRepository,
    this.riskRepository,
  });

  final String customerId;
  final OrderModel order;
  final ParticipantSupportTicketRepository? supportRepository;
  final ParticipantRiskReportQueryRepository? riskRepository;

  @override
  ConsumerState<OrderDetailSheet> createState() => _OrderDetailSheetState();
}

class _OrderDetailSheetState extends ConsumerState<OrderDetailSheet> {
  static const _cancellableStatuses = {
    'pending',
    'confirmed',
    'assigned',
    'picking_up',
  };
  static const _riskyCancellationStatuses = {'assigned', 'picking_up'};

  final _reasonController = TextEditingController();
  bool _showReasonInput = false;
  bool _isCancelling = false;
  String? _cancellationError;
  ScrollController? _sheetScrollController;
  OrderModel? _editedOrder;

  @override
  void dispose() {
    _reasonController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final initialOrder = _editedOrder ?? widget.order;
    final liveOrder = ref
        .watch(orderByTrackingCodeProvider(initialOrder.trackingCode))
        .valueOrNull;
    final order =
        liveOrder?.id == initialOrder.id &&
            !liveOrder!.updatedAt.isBefore(initialOrder.updatedAt)
        ? liveOrder
        : initialOrder;
    ref.watch(
      trackedOrderRealtimeProvider((
        orderId: order.id,
        trackingCode: order.trackingCode,
      )),
    );
    final canCancel =
        _cancellableStatuses.contains(order.status) &&
        order.actualPickedUpAt == null;
    final cancellationLockedReason =
        order.actualPickedUpAt != null &&
            _cancellableStatuses.contains(order.status)
        ? OrderDetailStrings.cancelPickupLockedDescription
        : order.status == 'delivering'
        ? OrderDetailStrings.cancelLockedDescription
        : null;
    final note = order.note?.trim();
    final delivered = order.status == 'delivered';
    final isClosed = delivered || order.status == 'cancelled';

    return DraggableScrollableSheet(
      initialChildSize: 0.92,
      minChildSize: 0.58,
      maxChildSize: 0.97,
      expand: false,
      builder: (context, scrollController) {
        _sheetScrollController = scrollController;
        return Container(
          key: orderDetailSheetKey,
          decoration: const BoxDecoration(
            color: AppColors.bgLight,
            borderRadius: AppRadius.xl2,
          ),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 760),
              child: ListView(
                controller: scrollController,
                physics: const BouncingScrollPhysics(),
                padding: EdgeInsets.fromLTRB(
                  AppSpacing.screenH,
                  AppSpacing.md,
                  AppSpacing.screenH,
                  AppSpacing.xl2 + MediaQuery.viewInsetsOf(context).bottom,
                ),
                children: [
                  const _SheetHandle(),
                  const SizedBox(height: AppSpacing.md),
                  OrderDetailSheetHeader(
                    onClose: () => Navigator.of(context).pop(),
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  OrderDetailSummaryCard(
                    order: order,
                    status: OrderStatusView.fromStatus(order.status),
                  ),
                  if (canEditCustomerOrder(order)) ...[
                    const SizedBox(height: AppSpacing.sm),
                    OutlinedButton.icon(
                      onPressed: _isCancelling ? null : () => _editOrder(order),
                      icon: const Icon(Icons.edit_outlined),
                      label: const Text(OrderEditStrings.action),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: AppColors.primary,
                        minimumSize: const Size(48, 48),
                        side: const BorderSide(color: AppColors.border),
                        shape: const RoundedRectangleBorder(
                          borderRadius: AppRadius.md,
                        ),
                        textStyle: AppTextStyles.labelMedium,
                      ),
                    ),
                  ],
                  if (canRecreateCustomerOrder(
                    order,
                    currentCustomerId: widget.customerId,
                  )) ...[
                    const SizedBox(height: AppSpacing.md),
                    OrderRecreateAction(onPressed: () => _recreateOrder(order)),
                  ],
                  if (CustomerPickupCodeCard.isRelevant(order)) ...[
                    const SizedBox(height: AppSpacing.md),
                    CustomerPickupCodeCard(
                      key: ValueKey('handoff-${order.id}'),
                      order: order,
                    ),
                  ],
                  if (!isClosed && order.trackingCode.trim().isNotEmpty) ...[
                    const SizedBox(height: AppSpacing.md),
                    OrderTrackingAction(onPressed: _openTracking),
                  ],
                  const SizedBox(height: AppSpacing.md),
                  OrderRiskReportSection(
                    order: order,
                    supportRepository: widget.supportRepository,
                    riskRepository: widget.riskRepository,
                  ),
                  if (delivered) ...[
                    const SizedBox(height: AppSpacing.md),
                    OrderReviewSection(order: order),
                  ],
                  if (const {
                    'picking_up',
                    'delivering',
                    'delivered',
                  }.contains(order.status)) ...[
                    const SizedBox(height: AppSpacing.md),
                    OrderDetailExpandable(
                      key: const PageStorageKey('order-detail-proofs'),
                      title: OrderDetailStrings.proofGroup,
                      icon: Icons.photo_library_outlined,
                      children: [
                        CustomerDeliveryProofSection(
                          orderId: order.id,
                          orderStatus: order.status,
                        ),
                      ],
                    ),
                  ],
                  const SizedBox(height: AppSpacing.md),
                  OrderDetailExpandable(
                    key: const PageStorageKey('order-detail-information'),
                    title: OrderDetailStrings.detailsGroup,
                    icon: Icons.inventory_2_outlined,
                    children: [
                      OrderDetailCargoCard(order: order),
                      const SizedBox(height: AppSpacing.sm),
                      OrderDetailRouteCard(order: order),
                      const SizedBox(height: AppSpacing.sm),
                      OrderDetailPaymentCard(order: order),
                      if (note != null && note.isNotEmpty) ...[
                        const SizedBox(height: AppSpacing.sm),
                        OrderDetailNoteCard(note: note),
                      ],
                      const SizedBox(height: AppSpacing.sm),
                      OrderDetailItemsSection(orderId: order.id),
                      if (shouldShowAssignedDriverForOrder(order)) ...[
                        const SizedBox(height: AppSpacing.sm),
                        AssignedDriverCard(orderId: order.id),
                      ],
                      const SizedBox(height: AppSpacing.sm),
                      OrderPrintLabelAction(order: order),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.md),
                  OrderDetailExpandable(
                    key: const PageStorageKey('order-detail-history'),
                    title: OrderDetailStrings.historyGroup,
                    icon: Icons.history_rounded,
                    children: [
                      if (isClosed && order.trackingCode.trim().isNotEmpty)
                        OrderTrackingAction(onPressed: _openTracking),
                      OrderDetailTimelineSection(order: order),
                    ],
                  ),
                  if (canCancel || cancellationLockedReason != null) ...[
                    const SizedBox(height: AppSpacing.md),
                    OrderCancelSection(
                      controller: _reasonController,
                      showReasonInput: _showReasonInput,
                      isCancelling: _isCancelling,
                      warnBeforeCancel: _riskyCancellationStatuses.contains(
                        order.status,
                      ),
                      errorMessage: _cancellationError,
                      disabledReason: cancellationLockedReason,
                      onShowReasonInput: _showCancellationReasonInput,
                      onCancel: _cancelOrder,
                    ),
                  ],
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  void _openTracking() {
    final code = widget.order.trackingCode.trim();
    if (code.isEmpty) return;
    final router = GoRouter.of(context);
    Navigator.of(context).pop();
    router.go('/customer-home?tab=tracking&code=${Uri.encodeComponent(code)}');
  }

  void _recreateOrder(OrderModel order) {
    final router = GoRouter.of(context);
    Navigator.of(context).pop();
    router.push(
      '/customer/create-order',
      extra: OrderRecreateDraft.fromCancelledOrder(order),
    );
  }

  Future<void> _editOrder(OrderModel order) async {
    final saved = await showOrderEditSheet(context, order);
    if (!mounted || saved == null) return;
    setState(() => _editedOrder = saved);
    ref
        .read(customerOrderListRevisionProvider(widget.customerId).notifier)
        .state++;
    ref.invalidate(customerOrdersProvider(widget.customerId));
    ref.invalidate(recentOrdersProvider(widget.customerId));
    ref.invalidate(activeOrderProvider(widget.customerId));
    ref.invalidate(orderByIdProvider(saved.id));
    ref.invalidate(orderByTrackingCodeProvider(saved.trackingCode));
    ref.invalidate(orderStatusLogsProvider(saved.id));
  }

  void _showCancellationReasonInput() {
    setState(() {
      _showReasonInput = true;
      _cancellationError = null;
    });
    _scrollToCancellationAction();
  }

  void _scrollToCancellationAction() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final scrollController = _sheetScrollController;
      if (!mounted ||
          scrollController == null ||
          !scrollController.hasClients) {
        return;
      }
      scrollController.animateTo(
        scrollController.position.maxScrollExtent,
        duration: AppDuration.normal,
        curve: AppCurve.decelerate,
      );
    });
  }

  Future<void> _cancelOrder() async {
    final reason = _reasonController.text.trim();
    if (reason.isEmpty) {
      setState(() {
        _cancellationError = OrderDetailStrings.cancelReasonRequired;
      });
      _scrollToCancellationAction();
      return;
    }

    setState(() {
      _isCancelling = true;
      _cancellationError = null;
    });
    try {
      await ref
          .read(customerOrderServiceProvider)
          .cancelOrder(widget.order.id, widget.customerId, statusNote: reason);
      ref.invalidate(customerOrdersProvider(widget.customerId));
      ref.invalidate(orderByIdProvider(widget.order.id));
      if (!mounted) return;
      Navigator.of(context).pop();
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _isCancelling = false;
        final message = OrderDetailStrings.cancellationFailureMessage(error);
        _cancellationError = kDebugMode
            ? '$message\nChi tiết kỹ thuật: $error'
            : message;
      });
      _scrollToCancellationAction();
    }
  }
}

class _SheetHandle extends StatelessWidget {
  const _SheetHandle();

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Container(
        width: 44,
        height: 5,
        decoration: BoxDecoration(
          color: AppColors.border,
          borderRadius: AppRadius.full,
        ),
      ),
    );
  }
}
