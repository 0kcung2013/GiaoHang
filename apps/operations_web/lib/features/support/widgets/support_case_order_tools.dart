import 'dart:ui' show ImageFilter;

import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:giaohang_domain/giaohang_domain.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../support_orders/data/support_order_repository.dart';
import '../../support_orders/utils/support_order_information_strings.dart';
import '../../support_orders/utils/support_order_ui.dart';
import '../../support_orders/widgets/support_order_cargo_card.dart';
import '../../support_orders/widgets/support_order_detail_sections.dart';
import '../../support_orders/widgets/support_order_information.dart';
import '../../support_orders/widgets/support_order_payment_card.dart';
import '../../support_orders/widgets/support_order_proofs.dart';
import '../../support_orders/widgets/support_order_route_contacts.dart';
import 'support_case_order_journey.dart';
import 'support_case_order_transactions.dart';
import 'support_work_theme.dart';

enum _OrderSection {
  order(SupportOrderInformationStrings.orderOverview, CupertinoIcons.cube_box),
  journey('Giám sát hành trình', CupertinoIcons.location_north),
  payment(SupportOrderInformationStrings.payment, CupertinoIcons.creditcard),
  timing(SupportOrderInformationStrings.timing, CupertinoIcons.clock),
  cargo(SupportOrderInformationStrings.cargo, CupertinoIcons.archivebox);

  const _OrderSection(this.title, this.icon);
  final String title;
  final IconData icon;
}

class SupportCaseOrderTools extends StatelessWidget {
  const SupportCaseOrderTools({
    required this.order,
    this.orderRepository,
    this.onContactCustomer,
    this.onContactDriver,
    this.prioritizePayment = false,
    super.key,
  });

  final RiskOrderSummary order;
  final SupportOrderRepository? orderRepository;
  final VoidCallback? onContactCustomer;
  final VoidCallback? onContactDriver;
  final bool prioritizePayment;

  @override
  Widget build(BuildContext context) {
    final sections = [
      _OrderSection.order,
      if (prioritizePayment) _OrderSection.payment,
      _OrderSection.journey,
      if (!prioritizePayment) _OrderSection.payment,
      _OrderSection.timing,
      _OrderSection.cargo,
    ];

    return Container(
      decoration: BoxDecoration(
        color: SupportWorkColors.panel,
        borderRadius: SupportWorkRadius.controlBorder,
        border: Border.all(color: SupportWorkColors.border),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (var i = 0; i < sections.length; i++) ...[
            if (i > 0)
              const Divider(
                height: 1,
                thickness: 1,
                color: SupportWorkColors.border,
              ),
            SupportCaseLookupEntry(
              title: sections[i].title,
              icon: sections[i].icon,
              grouped: true,
              summary: sections[i] == _OrderSection.order
                  ? '${order.trackingCode} · ${SupportOrderUi.statusLabel(order.status)}'
                  : null,
              onOpen: () => showSupportCaseLookup(
                context,
                title: sections[i].title,
                subtitle: order.trackingCode,
                content: (dialogContext) =>
                    _content(dialogContext, sections[i]),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _content(BuildContext context, _OrderSection section) {
    SupportOrderRepository repository() =>
        orderRepository ??
        SupabaseSupportOrderRepository(Supabase.instance.client);
    return switch (section) {
      _OrderSection.order => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 16,
        children: [
          SupportOrderRouteContacts(
            order: order,
            onContactCustomer: _returnToCase(context, onContactCustomer),
            onContactDriver: _returnToCase(context, onContactDriver),
          ),
          if (order.statusNote case final note?)
            SelectableText(
              note,
              style: SupportWorkText.sans(
                fontSize: 13.5,
                color: SupportWorkColors.textSecondary,
              ),
            ),
        ],
      ),
      _OrderSection.journey => SupportCaseOrderJourney(
        order: order,
        repository: repository(),
      ),
      _OrderSection.payment => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 16,
        children: [
          SupportOrderPaymentCard(order: order),
          SupportCaseOrderTransactions(order: order),
        ],
      ),
      _OrderSection.timing => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 16,
        children: [
          SupportOrderTiming(order: order),
          SupportOrderTimelineHistory(
            orderId: order.id,
            repository: repository(),
          ),
        ],
      ),
      _OrderSection.cargo => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 16,
        children: [
          SupportOrderCargoCard(order: order),
          SupportOrderProofs(orderId: order.id, repository: repository()),
        ],
      ),
    };
  }

  VoidCallback? _returnToCase(BuildContext context, VoidCallback? action) =>
      action == null
      ? null
      : () {
          Navigator.of(context).pop();
          action();
        };
}

class SupportCaseLookupEntry extends StatelessWidget {
  const SupportCaseLookupEntry({
    required this.title,
    required this.icon,
    required this.onOpen,
    this.summary,
    this.grouped = false,
    super.key,
  });

  final String title;
  final IconData icon;
  final String? summary;
  final VoidCallback onOpen;
  final bool grouped;

  @override
  Widget build(BuildContext context) {
    final row = Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onOpen,
        hoverColor: SupportWorkColors.panelElevated,
        focusColor: SupportWorkColors.cyanSoft,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
          child: Row(
            children: [
              SupportWorkIconBadge(icon: icon, size: 32, iconSize: 16),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      title,
                      style: SupportWorkText.sans(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w700,
                        color: SupportWorkColors.text,
                      ),
                    ),
                    if (summary != null) ...[
                      const SizedBox(height: 2),
                      Text(
                        summary!,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: SupportWorkText.sans(
                          fontSize: 12,
                          color: SupportWorkColors.textSecondary,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(width: 6),
              const Icon(
                CupertinoIcons.chevron_right,
                size: 14,
                color: SupportWorkColors.textMuted,
              ),
            ],
          ),
        ),
      ),
    );

    if (grouped) return row;

    return Container(
      decoration: BoxDecoration(
        color: SupportWorkColors.panel,
        borderRadius: SupportWorkRadius.controlBorder,
        border: Border.all(color: SupportWorkColors.border),
      ),
      clipBehavior: Clip.antiAlias,
      child: row,
    );
  }
}

Future<void> showSupportCaseLookup(
  BuildContext context, {
  required String title,
  String? subtitle,
  required WidgetBuilder content,
}) => showDialog<void>(
  context: context,
  barrierDismissible: true,
  barrierColor: SupportWorkColors.modalOverlay,
  builder: (dialogContext) {
    final reducedMotion = MediaQuery.disableAnimationsOf(dialogContext);
    final dialog = Dialog(
      insetPadding: const EdgeInsets.all(16),
      backgroundColor: SupportWorkColors.panel,
      elevation: 0,
      shape: const RoundedRectangleBorder(
        borderRadius: SupportWorkRadius.modalBorder,
        side: BorderSide(color: SupportWorkColors.borderStrong),
      ),
      clipBehavior: Clip.antiAlias,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 820),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Container(
              padding: const EdgeInsets.fromLTRB(20, 14, 12, 14),
              decoration: const BoxDecoration(
                color: SupportWorkColors.panel,
                border: Border(
                  bottom: BorderSide(color: SupportWorkColors.border),
                ),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          title,
                          style: SupportWorkText.sans(
                            fontSize: 17,
                            fontWeight: FontWeight.w700,
                            color: SupportWorkColors.text,
                          ),
                        ),
                        if (subtitle != null) ...[
                          const SizedBox(height: 3),
                          Text(
                            subtitle,
                            style: SupportWorkText.mono(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w600,
                              color: SupportWorkColors.cyan,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                  IconButton(
                    tooltip: SupportOrderInformationStrings.close,
                    onPressed: () => Navigator.of(dialogContext).pop(),
                    style: ButtonStyle(
                      side: supportWorkFocusSide(
                        SupportWorkColors.border,
                        hoverColor: SupportWorkColors.cyanBorder,
                      ),
                      shape: WidgetStateProperty.all(
                        const RoundedRectangleBorder(
                          borderRadius: SupportWorkRadius.controlBorder,
                        ),
                      ),
                    ),
                    icon: const Icon(
                      CupertinoIcons.xmark,
                      size: 16,
                      color: SupportWorkColors.cyan,
                    ),
                  ),
                ],
              ),
            ),
            Flexible(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(20),
                child: content(dialogContext),
              ),
            ),
          ],
        ),
      ),
    );
    if (reducedMotion) return dialog;
    return BackdropFilter(
      filter: ImageFilter.blur(sigmaX: 4, sigmaY: 4),
      child: dialog,
    );
  },
);
