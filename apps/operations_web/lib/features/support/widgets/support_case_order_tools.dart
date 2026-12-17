import 'dart:ui' show ImageFilter;

import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:giaohang_domain/giaohang_domain.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../goods_recovery/goods_recovery_entries.dart';
import '../../support_orders/data/support_order_repository.dart';
import '../../support_orders/utils/support_order_information_strings.dart';
import '../../support_orders/utils/support_order_ui.dart';
import '../../support_orders/widgets/support_order_cargo_card.dart';
import '../../support_orders/widgets/support_order_detail_sections.dart';
import '../../support_orders/widgets/support_order_information.dart';
import '../../support_orders/widgets/support_order_payment_card.dart';
import '../../support_orders/widgets/support_order_proofs.dart';
import '../../support_orders/widgets/support_order_route_contacts.dart';
import '../dialogs/support_simulated_call_dialog.dart';
import 'support_case_order_journey.dart';
import 'support_case_order_transactions.dart';
import 'support_work_theme.dart';

enum _OrderSection {
  order(
    SupportOrderInformationStrings.orderOverview,
    CupertinoIcons.cube_box_fill,
    SupportWorkColors.cyan,
    SupportWorkColors.cyanSoft,
  ),
  journey(
    'Giám sát hành trình',
    CupertinoIcons.location_north_fill,
    Color(0xFF4F46E5),
    Color(0xFFEEF2FF),
  ),
  payment(
    SupportOrderInformationStrings.payment,
    CupertinoIcons.creditcard_fill,
    SupportWorkColors.success,
    SupportWorkColors.successSoft,
  ),
  timing(
    SupportOrderInformationStrings.timing,
    CupertinoIcons.clock_fill,
    SupportWorkColors.textSecondary,
    SupportWorkColors.panelElevated,
  ),
  cargo(
    SupportOrderInformationStrings.cargo,
    CupertinoIcons.archivebox_fill,
    SupportWorkColors.warning,
    SupportWorkColors.warningSoft,
  );

  const _OrderSection(this.title, this.icon, this.iconColor, this.iconBg);
  final String title;
  final IconData icon;
  final Color iconColor;
  final Color iconBg;
}

class SupportCaseOrderTools extends StatelessWidget {
  const SupportCaseOrderTools({
    required this.order,
    this.orderRepository,
    this.onContactCustomer,
    this.onContactDriver,
    this.onSimulatedCall,
    this.prioritizePayment = false,
    this.showGoodsRecovery = false,
    this.isAppeal = false,
    super.key,
  });

  final RiskOrderSummary order;
  final SupportOrderRepository? orderRepository;
  final VoidCallback? onContactCustomer;
  final VoidCallback? onContactDriver;
  final ValueChanged<SupportCallTarget>? onSimulatedCall;
  final bool prioritizePayment;
  final bool showGoodsRecovery;
  final bool isAppeal;

  @override
  Widget build(BuildContext context) {
    final sections = [
      if (showGoodsRecovery) _OrderSection.cargo,
      _OrderSection.order,
      if (prioritizePayment) _OrderSection.payment,
      _OrderSection.journey,
      if (!prioritizePayment) _OrderSection.payment,
      _OrderSection.timing,
      if (!showGoodsRecovery) _OrderSection.cargo,
    ];

    final customerName = order.customer?.name?.trim() ?? '';
    final customerPhone = order.customer?.phone?.trim() ?? '';
    final driverName = order.driver?.name?.trim() ?? '';
    final driverPhone = order.driver?.phone?.trim() ?? '';
    final customerLine = _contactSummary(order.customer);
    final driverLine = _contactSummary(order.driver);
    final cod = order.codCollectionAmount ?? 0;
    final fee = order.deliveryFee;
    final hasQuickFacts =
        customerLine != null || driverLine != null || cod > 0 || fee > 0;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 14,
      children: [
        if (showGoodsRecovery)
          GoodsRecoveryEntry(
            orderId: order.id,
            prominent: true,
            isAppeal: isAppeal,
          ),
        if (hasQuickFacts)
          Container(
            decoration: BoxDecoration(
              color: SupportWorkColors.panel,
              borderRadius: SupportWorkRadius.modalBorder,
              border: Border.all(color: SupportWorkColors.border),
              boxShadow: SupportWorkColors.cardShadow,
            ),
            clipBehavior: Clip.antiAlias,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 11,
                  ),
                  decoration: const BoxDecoration(
                    color: SupportWorkColors.bgPage,
                    border: Border(
                      bottom: BorderSide(color: SupportWorkColors.border),
                    ),
                  ),
                  child: Row(
                    children: [
                      Container(
                        width: 30,
                        height: 30,
                        decoration: BoxDecoration(
                          color: SupportWorkColors.cyanSoft,
                          borderRadius: SupportWorkRadius.controlBorder,
                          border: Border.all(
                            color: SupportWorkColors.cyanBorder,
                          ),
                        ),
                        child: const Icon(
                          CupertinoIcons.cube_box_fill,
                          size: 15,
                          color: SupportWorkColors.cyan,
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          order.trackingCode,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: SupportWorkText.mono(
                            fontSize: 16,
                            fontWeight: FontWeight.w800,
                            color: SupportWorkColors.text,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      SupportWorkTag(
                        label: SupportOrderUi.statusLabel(order.status),
                        foreground: _orderStatusTone(order.status).fg,
                        background: _orderStatusTone(order.status).bg,
                        dot: true,
                      ),
                    ],
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.all(14),
                  child: LayoutBuilder(
                    builder: (context, constraints) {
                      final factTiles = <Widget>[
                        if (customerLine != null)
                          _QuickFactTile(
                            label: 'KHÁCH HÀNG',
                            primary: customerName.isNotEmpty
                                ? customerName
                                : customerPhone,
                            secondary: customerName.isNotEmpty &&
                                    customerPhone.isNotEmpty
                                ? customerPhone
                                : null,
                            secondaryMono: true,
                            callButtonKey: const Key(
                              'work-order-call-customer',
                            ),
                            onCall:
                                onSimulatedCall != null &&
                                    customerPhone.isNotEmpty
                                ? () => onSimulatedCall!(
                                    SupportCallTarget(
                                      name: customerName.isNotEmpty
                                          ? customerName
                                          : 'Khách hàng',
                                      phone: customerPhone,
                                      roleLabel: 'Khách hàng',
                                      isDriver: false,
                                      orderCode: order.trackingCode,
                                    ),
                                  )
                                : null,
                          ),
                        if (driverLine != null)
                          _QuickFactTile(
                            label: 'TÀI XẾ',
                            primary: driverName.isNotEmpty
                                ? driverName
                                : driverPhone,
                            secondary: driverName.isNotEmpty &&
                                    driverPhone.isNotEmpty
                                ? driverPhone
                                : null,
                            secondaryMono: true,
                            callButtonKey: const Key('work-order-call-driver'),
                            onCall:
                                onSimulatedCall != null &&
                                    driverPhone.isNotEmpty
                                ? () => onSimulatedCall!(
                                    SupportCallTarget(
                                      name: driverName.isNotEmpty
                                          ? driverName
                                          : 'Tài xế',
                                      phone: driverPhone,
                                      roleLabel: 'Tài xế',
                                      isDriver: true,
                                      orderCode: order.trackingCode,
                                    ),
                                  )
                                : null,
                          ),
                        if (cod > 0 || fee > 0)
                          _QuickFactTile(
                            label: cod > 0 ? 'THU HỘ COD' : 'PHÍ GIAO HÀNG',
                            primary: cod > 0 ? formatVnd(cod) : formatVnd(fee),
                            primaryMono: true,
                            accentPrimary: cod > 0,
                            secondary: cod > 0 && fee > 0
                                ? 'Phí giao: ${formatVnd(fee)}'
                                : null,
                          ),
                      ];
                      if (constraints.maxWidth >= 460 && factTiles.length > 1) {
                        return Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            for (var i = 0; i < factTiles.length; i++) ...[
                              if (i > 0) const SizedBox(width: 10),
                              Expanded(child: factTiles[i]),
                            ],
                          ],
                        );
                      }
                      return Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        spacing: 8,
                        children: factTiles,
                      );
                    },
                  ),
                ),
              ],
            ),
          ),
        Padding(
          padding: const EdgeInsets.only(top: 4),
          child: Row(
            children: [
              Container(
                width: 3,
                height: 13,
                decoration: const BoxDecoration(
                  color: SupportWorkColors.textMuted,
                  borderRadius: SupportWorkRadius.pillBorder,
                ),
              ),
              const SizedBox(width: 8),
              Text(
                'CHI TIẾT ĐỐI SOÁT',
                style: SupportWorkText.sans(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 0.7,
                  color: SupportWorkColors.textSecondary,
                ),
              ),
            ],
          ),
        ),
        LayoutBuilder(
          builder: (context, constraints) {
            final twoColumns = constraints.maxWidth >= 460;
            if (!twoColumns) {
              return Container(
                decoration: BoxDecoration(
                  color: SupportWorkColors.panel,
                  borderRadius: SupportWorkRadius.modalBorder,
                  border: Border.all(color: SupportWorkColors.border),
                  boxShadow: SupportWorkColors.cardShadow,
                ),
                clipBehavior: Clip.antiAlias,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    for (final section in sections) ...[
                      if (section != sections.first)
                        const Divider(
                          height: 1,
                          thickness: 1,
                          color: SupportWorkColors.border,
                        ),
                      SupportCaseLookupEntry(
                        title: _sectionTitle(section),
                        icon: section.icon,
                        iconColor: section.iconColor,
                        iconBackground: section.iconBg,
                        grouped: true,
                        summary: section == _OrderSection.order
                            ? '${order.trackingCode} · ${SupportOrderUi.statusLabel(order.status)}'
                            : null,
                        onOpen: () => showSupportCaseLookup(
                          context,
                          title: _sectionTitle(section),
                          subtitle: order.trackingCode,
                          maxWidth: section == _OrderSection.journey
                              ? 1140
                              : 820,
                          content: (dialogContext) =>
                              _content(dialogContext, section),
                        ),
                      ),
                    ],
                  ],
                ),
              );
            }
            const gap = 10.0;
            final tileWidth = (constraints.maxWidth - gap) / 2;
            return Wrap(
              spacing: gap,
              runSpacing: gap,
              children: [
                for (final section in sections)
                  SizedBox(
                    width: tileWidth,
                    child: SupportCaseLookupEntry(
                      title: _sectionTitle(section),
                      icon: section.icon,
                      iconColor: section.iconColor,
                      iconBackground: section.iconBg,
                      summary: section == _OrderSection.order
                          ? '${order.trackingCode} · ${SupportOrderUi.statusLabel(order.status)}'
                          : null,
                      onOpen: () => showSupportCaseLookup(
                        context,
                        title: _sectionTitle(section),
                        subtitle: order.trackingCode,
                        maxWidth: section == _OrderSection.journey ? 1140 : 820,
                        content: (dialogContext) =>
                            _content(dialogContext, section),
                      ),
                    ),
                  ),
              ],
            );
          },
        ),
      ],
    );
  }

  String? _contactSummary(RiskContact? contact) {
    final name = contact?.name?.trim() ?? '';
    final phone = contact?.phone?.trim() ?? '';
    if (name.isEmpty && phone.isEmpty) return null;
    if (name.isEmpty) return phone;
    if (phone.isEmpty) return name;
    return '$name · $phone';
  }

  ({Color fg, Color bg}) _orderStatusTone(String status) => switch (status) {
    'delivered' || 'returned' => (
      fg: SupportWorkColors.success,
      bg: SupportWorkColors.successSoft,
    ),
    'cancelled' || 'risk_hold' => (
      fg: SupportWorkColors.error,
      bg: SupportWorkColors.errorSoft,
    ),
    'pending' || 'return_approved' || 'returning' => (
      fg: SupportWorkColors.warning,
      bg: SupportWorkColors.warningSoft,
    ),
    _ => (fg: SupportWorkColors.cyan, bg: SupportWorkColors.cyanSoft),
  };

  String _sectionTitle(_OrderSection section) =>
      section == _OrderSection.cargo && showGoodsRecovery
      ? 'Bằng chứng và truy thu'
      : section.title;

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
          if (showGoodsRecovery) GoodsRecoveryEntry(orderId: order.id),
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

class _QuickFactTile extends StatelessWidget {
  const _QuickFactTile({
    required this.label,
    required this.primary,
    this.secondary,
    this.primaryMono = false,
    this.secondaryMono = false,
    this.accentPrimary = false,
    this.onCall,
    this.callButtonKey,
  });

  final String label;
  final String primary;
  final String? secondary;
  final bool primaryMono;
  final bool secondaryMono;
  final bool accentPrimary;
  final VoidCallback? onCall;
  final Key? callButtonKey;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
    decoration: BoxDecoration(
      color: SupportWorkColors.bgPage,
      borderRadius: SupportWorkRadius.controlBorder,
      border: Border.all(color: SupportWorkColors.border),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                label,
                style: SupportWorkText.sans(
                  fontSize: 10.5,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 0.6,
                  color: SupportWorkColors.textMuted,
                ),
              ),
            ),
            if (onCall != null)
              Material(
                color: SupportWorkColors.successSoft,
                borderRadius: SupportWorkRadius.pillBorder,
                child: InkWell(
                  key: callButtonKey,
                  onTap: onCall,
                  borderRadius: SupportWorkRadius.pillBorder,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 3,
                    ),
                    decoration: BoxDecoration(
                      borderRadius: SupportWorkRadius.pillBorder,
                      border: Border.all(
                        color: SupportWorkColors.successBorder,
                      ),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(
                          CupertinoIcons.phone_fill,
                          size: 11,
                          color: SupportWorkColors.success,
                        ),
                        const SizedBox(width: 4),
                        Text(
                          'Gọi',
                          style: SupportWorkText.sans(
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                            color: SupportWorkColors.success,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
          ],
        ),
        const SizedBox(height: 5),
        SelectableText(
          primary,
          style: primaryMono
              ? SupportWorkText.mono(
                  fontSize: 15.5,
                  fontWeight: FontWeight.w800,
                  color: accentPrimary
                      ? SupportWorkColors.cyan
                      : SupportWorkColors.text,
                )
              : SupportWorkText.sans(
                  fontSize: 14.5,
                  fontWeight: FontWeight.w700,
                  color: SupportWorkColors.text,
                ),
        ),
        if (secondary != null) ...[
          const SizedBox(height: 3),
          SelectableText(
            secondary!,
            style: secondaryMono
                ? SupportWorkText.mono(
                    fontSize: 12,
                    color: SupportWorkColors.textSecondary,
                  )
                : SupportWorkText.sans(
                    fontSize: 12,
                    color: SupportWorkColors.textSecondary,
                  ),
          ),
        ],
      ],
    ),
  );
}

class SupportCaseLookupEntry extends StatelessWidget {
  const SupportCaseLookupEntry({
    required this.title,
    required this.icon,
    required this.onOpen,
    this.summary,
    this.grouped = false,
    this.iconColor,
    this.iconBackground,
    super.key,
  });

  final String title;
  final IconData icon;
  final String? summary;
  final VoidCallback onOpen;
  final bool grouped;
  final Color? iconColor;
  final Color? iconBackground;

  @override
  Widget build(BuildContext context) {
    final row = Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onOpen,
        hoverColor: SupportWorkColors.panelElevated,
        focusColor: SupportWorkColors.cyanSoft,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
          child: Row(
            children: [
              Container(
                width: 34,
                height: 34,
                decoration: BoxDecoration(
                  color: iconBackground ?? SupportWorkColors.panelElevated,
                  borderRadius: SupportWorkRadius.controlBorder,
                ),
                child: Icon(
                  icon,
                  size: 16.5,
                  color: iconColor ?? SupportWorkColors.textSecondary,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: SupportWorkText.sans(
                        fontSize: 14,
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
                          color: SupportWorkColors.textMuted,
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
        borderRadius: SupportWorkRadius.modalBorder,
        border: Border.all(color: SupportWorkColors.border),
        boxShadow: SupportWorkColors.cardShadow,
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
  double maxWidth = 820,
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
        constraints: BoxConstraints(maxWidth: maxWidth),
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
