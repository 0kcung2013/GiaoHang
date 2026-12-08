import 'package:flutter/material.dart';
import 'package:giaohang_design/giaohang_design.dart';

import '../business_report_strings.dart';
import '../utils/report_cash_flow.dart';
import '../utils/report_format.dart';
import 'report_surface.dart';

class ReportCashFlowDetails extends StatelessWidget {
  const ReportCashFlowDetails({
    super.key,
    required this.cashFlow,
    this.showEntries = false,
  });

  final ReportCashFlow cashFlow;
  final bool showEntries;

  @override
  Widget build(BuildContext context) => Container(
    width: double.infinity,
    margin: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
    padding: const EdgeInsets.all(AppSpacing.md),
    decoration: const BoxDecoration(
      color: AppColors.bgLight,
      borderRadius: AppRadius.sm,
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          BusinessReportStrings.paymentDates,
          style: AppTextStyles.labelMedium,
        ),
        const SizedBox(height: AppSpacing.sm),
        Wrap(
          spacing: AppSpacing.xl2,
          runSpacing: AppSpacing.sm,
          children: [
            _amount(BusinessReportStrings.paidDeliveryFees, cashFlow.paid),
            _amount(
              BusinessReportStrings.refundedDeliveryFees,
              cashFlow.refunded,
            ),
            _amount(
              BusinessReportStrings.netDeliveryPayments,
              cashFlow.netPaid,
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.sm),
        Text(
          BusinessReportStrings.reconciliationBasis,
          style: AppTextStyles.bodySmall.copyWith(
            color: AppColors.textSecondary,
          ),
        ),
        if (showEntries && cashFlow.hasPayments)
          ExpansionTile(
            tilePadding: EdgeInsets.zero,
            shape: const Border(),
            collapsedShape: const Border(),
            title: Text(
              BusinessReportStrings.paymentEntries,
              style: AppTextStyles.labelMedium,
            ),
            children: [
              for (final entry in cashFlow.entries)
                ReportLabelValue(
                  label:
                      '${BusinessReportStrings.movement(entry.kind)}\n${reportDate(entry.eventAt)}',
                  value:
                      '${entry.amount > 0 ? '+' : ''}${reportMoney(entry.amount)}',
                ),
            ],
          ),
      ],
    ),
  );

  Widget _amount(String label, int amount) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(label, style: AppTextStyles.bodySmall),
      Text(reportMoney(amount), style: AppTextStyles.labelLarge),
    ],
  );
}
