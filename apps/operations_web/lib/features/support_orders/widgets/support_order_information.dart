import 'package:flutter/material.dart';
import 'package:giaohang_design/giaohang_design.dart';
import 'package:giaohang_domain/giaohang_domain.dart';

import '../utils/support_order_information_strings.dart';
import 'support_order_lookup_style.dart';
import '../utils/support_order_ui.dart';
import 'support_order_cargo_card.dart';
import 'support_order_information_components.dart';
import 'support_order_payment_card.dart';
import 'support_order_route_contacts.dart';
import 'support_order_monitoring_card.dart';

/// Nội dung đối chiếu chung của tra cứu đơn, hội thoại và hồ sơ sự cố CSKH.
class SupportOrderInformation extends StatelessWidget {
  const SupportOrderInformation({
    required this.order,
    this.onContactCustomer,
    this.onContactDriver,
    this.showIdentity = true,
    this.compactLookup = false,
    this.showOverviewCard = false,
    this.prioritizePayment = false,
    super.key,
  });
  final RiskOrderSummary order;
  final VoidCallback? onContactCustomer;
  final VoidCallback? onContactDriver;
  final bool showIdentity;
  final bool compactLookup;
  final bool showOverviewCard;
  final bool prioritizePayment;

  Widget _identity() => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Wrap(
        spacing: AppSpacing.lg,
        runSpacing: AppSpacing.sm,
        children: [
          SelectableText(order.trackingCode, style: AppTextStyles.mono),
          Text(
            SupportOrderUi.statusLabel(order.status),
            style: AppTextStyles.labelMedium.copyWith(
              color: SupportOrderUi.statusColor(order.status),
            ),
          ),
          Text(
            order.hasPickedUp
                ? SupportOrderInformationStrings.pickedUp
                : SupportOrderInformationStrings.notPickedUp,
            style: AppTextStyles.labelMedium,
          ),
        ],
      ),
      if (order.statusNote?.trim().isNotEmpty == true) ...[
        const SizedBox(height: AppSpacing.sm),
        SelectableText(order.statusNote!, style: AppTextStyles.bodySmall),
      ],
    ],
  );

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      if (showIdentity) ...[
        if (showOverviewCard)
          SupportOrderInfoSection(
            title: SupportOrderInformationStrings.orderOverview,
            icon: Icons.inventory_2_outlined,
            collapsible: true,
            child: _identity(),
          )
        else
          _identity(),
        const SizedBox(height: AppSpacing.lg),
      ],
      LayoutBuilder(
        builder: (context, constraints) {
          final route = SupportOrderRouteContacts(
            order: order,
            onContactCustomer: onContactCustomer,
            onContactDriver: onContactDriver,
            collapsible: showOverviewCard,
          );
          final cargo = SupportOrderCargoCard(
            order: order,
            collapsible: showOverviewCard,
          );
          final payment = SupportOrderPaymentCard(
            order: order,
            collapsible: showOverviewCard,
            initiallyExpanded: prioritizePayment,
          );
          if (showOverviewCard) {
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: AppSpacing.md,
              children: [
                if (prioritizePayment) payment,
                route,
                if (!prioritizePayment) payment,
                SupportOrderTiming(order: order, collapsible: true),
                cargo,
                if (order.driverMonitoring != null)
                  SupportOrderMonitoringCard(order: order, collapsible: true),
              ],
            );
          }
          final financeAndTime = Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              payment,
              const SizedBox(height: AppSpacing.lg),
              SupportOrderTiming(order: order),
              if (order.driverMonitoring != null) ...[
                const SizedBox(height: AppSpacing.lg),
                SupportOrderMonitoringCard(order: order),
              ],
            ],
          );
          final cargoAndRoute = Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              cargo,
              const SizedBox(height: AppSpacing.lg),
              route,
            ],
          );
          if (compactLookup) {
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                route,
                const SizedBox(height: AppSpacing.sm),
                ExpansionTile(
                  title: const Text(SupportOrderInformationStrings.lookupMore),
                  tilePadding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.md,
                  ),
                  children: [
                    cargo,
                    const SizedBox(height: AppSpacing.sm),
                    financeAndTime,
                  ],
                ),
              ],
            );
          }
          final lookup = OrderLookupStyle.of(context);
          final scale = MediaQuery.textScalerOf(context).scale(1);
          if (constraints.maxWidth >=
                  (lookup ? 664 * scale.clamp(1, 1.4) : 900) &&
              scale < 1.4) {
            return Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(flex: lookup ? 11 : 12, child: cargoAndRoute),
                const SizedBox(width: AppSpacing.lg),
                Expanded(flex: 10, child: financeAndTime),
              ],
            );
          }
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              cargoAndRoute,
              const SizedBox(height: AppSpacing.lg),
              financeAndTime,
            ],
          );
        },
      ),
    ],
  );
}

class SupportOrderTiming extends StatelessWidget {
  const SupportOrderTiming({
    required this.order,
    this.collapsible = false,
    super.key,
  });
  final RiskOrderSummary order;
  final bool collapsible;

  String? _time(DateTime? value) =>
      value == null ? null : SupportOrderUi.formatDateTime(value);

  @override
  Widget build(BuildContext context) => SupportOrderInfoSection(
    title: SupportOrderInformationStrings.timing,
    icon: Icons.schedule_rounded,
    collapsible: collapsible,
    initiallyExpanded: false,
    child: SupportOrderInfoFacts(
      children: [
        SupportOrderInfoFact(
          label: SupportOrderInformationStrings.service,
          value: SupportOrderUi.serviceLabel(order.serviceType),
        ),
        SupportOrderInfoFact(
          label: SupportOrderInformationStrings.created,
          value: _time(order.createdAt),
        ),
        SupportOrderInfoFact(
          label: SupportOrderInformationStrings.updated,
          value: _time(order.updatedAt),
        ),
        SupportOrderInfoFact(
          label: order.isArrivalEta
              ? SupportOrderInformationStrings.predictedArrival
              : SupportOrderInformationStrings.predicted,
          value:
              _time(order.predictedDeliveryAt) ??
              (order.driverId == null
                  ? SupportOrderInformationStrings.awaitingDriver
                  : null),
        ),
        SupportOrderInfoFact(
          label: SupportOrderInformationStrings.deadline,
          value: _time(order.estimatedDeliveryAt),
        ),
        if (order.recipientHoldUntil != null)
          SupportOrderInfoFact(
            label: 'Giờ hẹn giao lại',
            value: _time(order.recipientHoldUntil),
          ),
        SupportOrderInfoFact(
          label: SupportOrderInformationStrings.actualPickup,
          value:
              _time(order.actualPickedUpAt) ??
              (order.hasPickedUp
                  ? SupportOrderInformationStrings.pickupTimeMissing
                  : SupportOrderInformationStrings.notPickedUp),
        ),
        if (order.actualDeliveredAt != null)
          SupportOrderInfoFact(
            label: SupportOrderInformationStrings.actualDelivery,
            value: _time(order.actualDeliveredAt),
          ),
        if (order.cancelledAt != null)
          SupportOrderInfoFact(
            label: SupportOrderInformationStrings.cancelled,
            value: _time(order.cancelledAt),
          ),
      ],
    ),
  );
}
