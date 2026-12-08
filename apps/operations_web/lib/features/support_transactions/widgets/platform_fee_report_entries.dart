import 'package:flutter/material.dart';
import 'package:giaohang_design/giaohang_design.dart';

import '../../support_orders/utils/support_order_ui.dart';
import '../../support_reviews/twin/review_hud_theme.dart';
import '../constants/platform_fee_strings.dart';
import '../constants/transaction_strings.dart';
import '../models/platform_fee_report.dart';
import '../utils/transaction_ui.dart';

class PlatformFeeReportEntries extends StatelessWidget {
  const PlatformFeeReportEntries({
    required this.report,
    required this.filter,
    required this.offset,
    required this.onChangePage,
    super.key,
  });

  final PlatformFeeReport report;
  final PlatformFeeFilter filter;
  final int offset;
  final ValueChanged<int> onChangePage;

  String get _heading => switch (filter) {
    PlatformFeeFilter.all => PlatformFeeStrings.all,
    PlatformFeeFilter.customer => PlatformFeeStrings.customer,
    PlatformFeeFilter.driver => PlatformFeeStrings.driver,
    PlatformFeeFilter.refund => PlatformFeeStrings.refunds,
    PlatformFeeFilter.outstanding => PlatformFeeStrings.outstanding,
  };

  @override
  Widget build(BuildContext context) => ReviewHudPanel(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.all(12),
          child: Text(
            _heading,
            style: AppTextStyles.headingSmall.copyWith(
              color: ReviewHudColors.text,
            ),
          ),
        ),
        if (report.rows.isEmpty && offset == 0)
          const Padding(
            padding: EdgeInsets.fromLTRB(12, 0, 12, 16),
            child: Text(PlatformFeeStrings.empty),
          ),
        for (final event in report.rows) ...[
          const Divider(height: 1, color: ReviewHudColors.borderSubtle),
          _FeeEntry(event: event),
        ],
        if (offset > 0 || offset + report.rows.length < report.filteredCount)
          Padding(
            padding: const EdgeInsets.all(8),
            child: Wrap(
              alignment: WrapAlignment.end,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                IconButton(
                  tooltip: PlatformFeeStrings.previous,
                  onPressed: offset == 0
                      ? null
                      : () => onChangePage(offset - PlatformFeeReport.pageSize),
                  icon: const Icon(Icons.chevron_left_rounded),
                ),
                if (report.rows.isNotEmpty)
                  Text(
                    '${offset + 1}–${offset + report.rows.length} / '
                    '${report.filteredCount}',
                    style: AppTextStyles.mono,
                  ),
                IconButton(
                  tooltip: PlatformFeeStrings.next,
                  onPressed:
                      offset + report.rows.length >= report.filteredCount ||
                          report.rows.isEmpty
                      ? null
                      : () => onChangePage(offset + PlatformFeeReport.pageSize),
                  icon: const Icon(Icons.chevron_right_rounded),
                ),
              ],
            ),
          ),
      ],
    ),
  );
}

class _FeeEntry extends StatelessWidget {
  const _FeeEntry({required this.event});

  final PlatformFeeEvent event;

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
      useRootNavigator: false,
      builder: (context) => AlertDialog(
        title: const Text(PlatformFeeStrings.detail),
        scrollable: true,
        content: SizedBox(
          width: 420,
          child: SelectionArea(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                for (final field in fields.entries)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          field.key,
                          style: TextStyle(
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
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text(TransactionStrings.close),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) => Material(
    type: MaterialType.transparency,
    child: InkWell(
      onTap: () => _open(context),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: LayoutBuilder(
          builder: (context, constraints) {
            final compact =
                constraints.maxWidth <
                MediaQuery.textScalerOf(context).scale(430);
            final description = Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(_order, style: AppTextStyles.labelLarge),
                Text(_label, style: AppTextStyles.bodySmall),
                Text(
                  '$_date · $_method',
                  style: AppTextStyles.bodySmall.copyWith(
                    color: ReviewHudColors.textSecondary,
                  ),
                ),
              ],
            );
            final amount = Text(
              _amount,
              style: AppTextStyles.mono.copyWith(
                color: event.kind == PlatformFeeFilter.refund
                    ? ReviewHudColors.violet
                    : ReviewHudColors.emerald,
              ),
            );
            return compact
                ? Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [description, const SizedBox(height: 4), amount],
                  )
                : Row(
                    children: [
                      Expanded(child: description),
                      const SizedBox(width: 12),
                      amount,
                      const SizedBox(width: 8),
                      const Icon(Icons.chevron_right_rounded, size: 18),
                    ],
                  );
          },
        ),
      ),
    ),
  );
}
