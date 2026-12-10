import 'package:flutter/material.dart';
import 'package:giaohang_design/giaohang_design.dart';

import '../../support/widgets/support_work_theme.dart';
import '../constants/risk_report_strings.dart';
import '../models/risk_report.dart';
import '../utils/risk_report_ui.dart';

class RiskCaseOverview extends StatelessWidget {
  const RiskCaseOverview({required this.report, super.key});

  final RiskReport report;

  @override
  Widget build(BuildContext context) {
    final isDark = isSupportWorkSurface(context);
    return Container(
      padding: const EdgeInsets.all(AppSpacing.lg),
      decoration: BoxDecoration(
        color: isDark ? SupportWorkColors.bgPage : AppColors.bgLight,
        borderRadius: isDark ? SupportWorkRadius.controlBorder : AppRadius.md,
        border: Border.all(
          color: isDark ? SupportWorkColors.border : AppColors.border,
        ),
      ),
      child: Wrap(
        spacing: AppSpacing.xl2,
        runSpacing: AppSpacing.md,
        children: [
          if (report.requestsCargoCancellation)
            const _Fact(
              label: 'Yêu cầu',
              value: RiskReportStrings.cargoCancellationRequest,
            ),
          _Fact(
            label: RiskReportStrings.owner,
            value: report.assignedTo == null
                ? RiskReportStrings.unassigned
                : report.assignedToName ?? RiskReportStrings.assignedToOther,
          ),
          _Fact(
            label: RiskReportStrings.submittedAt,
            value: RiskReportUi.formatDateTime(report.createdAt),
          ),
          _Fact(
            label: RiskReportStrings.updatedAt,
            value: RiskReportUi.formatDateTime(report.updatedAt),
          ),
        ],
      ),
    );
  }
}

class _Fact extends StatelessWidget {
  const _Fact({required this.label, required this.value});
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final isDark = isSupportWorkSurface(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: isDark
              ? SupportWorkText.sans(
                  fontSize: 12,
                  color: SupportWorkColors.textMuted,
                )
              : AppTextStyles.labelSmall.copyWith(
                  color: AppColors.textSecondary,
                ),
        ),
        const SizedBox(height: AppSpacing.xs),
        Text(
          value,
          style: isDark
              ? SupportWorkText.sans(
                  fontSize: 13.5,
                  fontWeight: FontWeight.w600,
                  color: SupportWorkColors.text,
                )
              : AppTextStyles.labelMedium.copyWith(
                  color: AppColors.textPrimary,
                ),
        ),
      ],
    );
  }
}
