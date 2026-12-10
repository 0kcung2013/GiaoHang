import 'package:flutter/material.dart';
import 'package:giaohang_design/giaohang_design.dart';

import '../../admin/widgets/lookup_charts/admin_lookup_viz_kit.dart';
import '../../support/widgets/support_lookup_panel.dart';
import '../../support_orders/utils/support_order_ui.dart';
import '../../support_reviews/twin/review_hud_theme.dart';
import '../constants/platform_fee_strings.dart';
import '../constants/transaction_strings.dart';
import '../models/platform_fee_report.dart';
import '../utils/transaction_ui.dart';
import 'admin_transaction_table.dart';

class PlatformFeeReportEntries extends StatelessWidget {
  const PlatformFeeReportEntries({
    required this.report,
    required this.offset,
    required this.onChangePage,
    super.key,
  });

  final PlatformFeeReport report;
  final int offset;
  final ValueChanged<int> onChangePage;

  @override
  Widget build(BuildContext context) {
    if (report.rows.isEmpty && offset == 0) {
      return const ReviewHudPanel(
        padding: EdgeInsets.all(14),
        child: Text(PlatformFeeStrings.empty),
      );
    }
    const pageSize = PlatformFeeReport.pageSize;
    final currentPage = offset ~/ pageSize + 1;
    final pageCount = (report.filteredCount + pageSize - 1) ~/ pageSize;
    return AdminTransactionTable(
      columns: const [
        (PlatformFeeStrings.order, 3),
        (PlatformFeeStrings.event, 4),
        (PlatformFeeStrings.amount, 2),
        (PlatformFeeStrings.method, 2),
        (PlatformFeeStrings.time, 2),
      ],
      rowCount: report.rows.length,
      buildRow: (index, wide) =>
          _FeeEntry(event: report.rows[index], wide: wide),
      pagination: LookupPaginationBar(
        summary: report.rows.isEmpty
            ? PlatformFeeStrings.empty
            : '${offset + 1}–${offset + report.rows.length} / '
                  '${report.filteredCount} ${PlatformFeeStrings.entries}',
        pageText: report.rows.isEmpty
            ? null
            : '${PlatformFeeStrings.page} $currentPage / $pageCount',
        previousLabel: PlatformFeeStrings.previous,
        nextLabel: PlatformFeeStrings.next,
        canPrevious: offset > 0,
        canNext: report.rows.isNotEmpty && currentPage < pageCount,
        onPrevious: () => onChangePage(offset - pageSize),
        onNext: () => onChangePage(offset + pageSize),
      ),
    );
  }
}

class _FeeEntry extends StatelessWidget {
  const _FeeEntry({required this.event, required this.wide});

  final PlatformFeeEvent event;
  final bool wide;

  String get _label => switch (event.eventType) {
    'platform_fee_capture' => PlatformFeeStrings.cashDriverFee,
    'customer_platform_fee_capture' => PlatformFeeStrings.cashCustomerFee,
    'prepaid_earning' ||
    'return_delivery_earning' => PlatformFeeStrings.netDriverFee,
    'delivery_fee_refund' => PlatformFeeStrings.customerRefund,
    _ => PlatformFeeStrings.customerPayment,
  };

  String get _method => switch (event.paymentMethod) {
    'cash' => PlatformFeeStrings.cash,
    'wallet' => PlatformFeeStrings.wallet,
    'vnpay' => PlatformFeeStrings.vnpay,
    _ => TransactionStrings.missing,
  };

  String get _source => switch (event.source) {
    'driver_wallet' => PlatformFeeStrings.driverWallet,
    'customer_wallet' => PlatformFeeStrings.wallet,
    'vnpay' => PlatformFeeStrings.vnpay,
    _ => TransactionStrings.missing,
  };

  String get _order => event.trackingCode ?? event.orderId;

  String get _amount => TransactionUi.money(
    event.kind == PlatformFeeFilter.refund ? -event.amount : event.amount,
  );

  String get _date => SupportOrderUi.formatDateTime(event.occurredAt);

  void _open(BuildContext context) {
    final fields = {
      PlatformFeeStrings.order: _order,
      if (_order != event.orderId) PlatformFeeStrings.orderId: event.orderId,
      PlatformFeeStrings.event: _label,
      PlatformFeeStrings.amount: _amount,
      if (event.outstanding > 0)
        PlatformFeeStrings.outstanding: TransactionUi.money(event.outstanding),
      PlatformFeeStrings.time: '$_date (UTC+7)',
      PlatformFeeStrings.method: _method,
      PlatformFeeStrings.source: _source,
      PlatformFeeStrings.reference: event.id,
    };
    showDialog<void>(
      context: context,
      barrierColor: SupportLookupPanel.barrierColor,
      builder: (context) => SupportLookupPanel(
        width: 520,
        darkHud: true,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 8, 8),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      PlatformFeeStrings.detail,
                      style: AppTextStyles.headingSmall.copyWith(
                        color: ReviewHudColors.text,
                      ),
                    ),
                  ),
                  IconButton(
                    tooltip: TransactionStrings.close,
                    onPressed: () => Navigator.of(context).pop(),
                    icon: const Icon(Icons.close_rounded),
                  ),
                ],
              ),
            ),
            const Divider(height: 1, color: ReviewHudColors.border),
            Expanded(
              child: SelectionArea(
                child: ListView(
                  padding: const EdgeInsets.all(16),
                  children: [
                    for (final field in fields.entries)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 12),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              field.key,
                              style: const TextStyle(
                                color: ReviewHudColors.textSecondary,
                              ),
                            ),
                            Text(field.value),
                          ],
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final reference = Text(
      _order,
      style: AppTextStyles.mono.copyWith(
        fontSize: 11.5,
        fontWeight: FontWeight.w700,
        color: ReviewHudColors.cyan,
      ),
    );
    final label = Text(
      _label,
      style: AppTextStyles.bodySmall.copyWith(
        color: ReviewHudColors.text,
        fontWeight: FontWeight.w600,
      ),
    );
    final secondary = AppTextStyles.bodySmall.copyWith(
      fontSize: 11,
      color: ReviewHudColors.textSecondary,
    );
    final amount = Text(
      _amount,
      style: AppTextStyles.mono.copyWith(
        fontSize: 12,
        fontWeight: FontWeight.w700,
        color: event.kind == PlatformFeeFilter.refund
            ? ReviewHudColors.violet
            : ReviewHudColors.emerald,
      ),
    );
    return InkWell(
      onTap: () => _open(context),
      hoverColor: ReviewHudColors.cyan.withValues(alpha: 0.06),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        child: wide
            ? Row(
                children: [
                  Expanded(flex: 3, child: reference),
                  Expanded(
                    flex: 4,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        label,
                        Text(_source, style: secondary),
                      ],
                    ),
                  ),
                  Expanded(flex: 2, child: amount),
                  Expanded(flex: 2, child: Text(_method, style: secondary)),
                  Expanded(flex: 2, child: Text(_date, style: secondary)),
                  const SizedBox(
                    width: 24,
                    child: Icon(
                      Icons.chevron_right_rounded,
                      size: 18,
                      color: ReviewHudColors.cyan,
                    ),
                  ),
                ],
              )
            : Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(flex: 3, child: reference),
                      const SizedBox(width: 8),
                      Flexible(flex: 2, child: amount),
                    ],
                  ),
                  const SizedBox(height: 4),
                  label,
                  Text('$_date · $_method', style: secondary),
                ],
              ),
      ),
    );
  }
}
