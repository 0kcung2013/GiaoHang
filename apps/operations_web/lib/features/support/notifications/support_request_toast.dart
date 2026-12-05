import 'package:flutter/material.dart';
import 'package:giaohang_design/giaohang_design.dart';

import '../../risk_reports/models/risk_report.dart';
import '../../risk_reports/utils/risk_report_ui.dart';
import 'support_alert_item.dart';
import 'support_request_alert_strings.dart';

class SupportRequestToast extends StatelessWidget {
  const SupportRequestToast({
    required this.alert,
    required this.onOpen,
    required this.onDismiss,
    this.adminDecisionsOnly = false,
    super.key,
  });
  final SupportAlertItem alert;
  final VoidCallback onOpen;
  final VoidCallback onDismiss;
  final bool adminDecisionsOnly;

  @override
  Widget build(BuildContext context) {
    final risk = alert.riskReport;
    final isRisk = risk != null;
    final accent = isRisk
        ? _severityAccent(risk.severity)
        : AppColors.accent;
    final heading = isRisk
        ? SupportRequestAlertStrings.riskReceived
        : adminDecisionsOnly
        ? SupportRequestAlertStrings.adminReceived
        : SupportRequestAlertStrings.received;
    final actionLabel = isRisk
        ? SupportRequestAlertStrings.riskView
        : adminDecisionsOnly
        ? SupportRequestAlertStrings.adminView
        : SupportRequestAlertStrings.view;
    final metaLine = isRisk ? _riskMetaLine(risk) : null;

    return Semantics(
      liveRegion: true,
      child: Material(
        color: AppColors.bgCard,
        elevation: 10,
        shadowColor: AppColors.primary.withValues(alpha: 0.2),
        shape: RoundedRectangleBorder(
          borderRadius: AppRadius.lg,
          side: BorderSide(color: accent.withValues(alpha: 0.55), width: 1.2),
        ),
        clipBehavior: Clip.antiAlias,
        child: Container(
          decoration: BoxDecoration(
            border: Border(left: BorderSide(color: accent, width: 4)),
          ),
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.lg,
            AppSpacing.md,
            AppSpacing.md,
            AppSpacing.sm,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Icon(
                    isRisk
                        ? Icons.report_problem_rounded
                        : Icons.notifications_active_rounded,
                    color: accent,
                    size: 20,
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  Expanded(
                    child: Text(
                      heading,
                      style: AppTextStyles.labelLarge.copyWith(
                        color: AppColors.textPrimary,
                      ),
                    ),
                  ),
                  IconButton(
                    tooltip: SupportRequestAlertStrings.dismiss,
                    onPressed: onDismiss,
                    icon: const Icon(Icons.close_rounded, size: 20),
                  ),
                ],
              ),
              Text(
                alert.title,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: AppTextStyles.bodyMedium.copyWith(
                  fontWeight: FontWeight.w600,
                  color: AppColors.textPrimary,
                ),
              ),
              if (metaLine != null && metaLine.isNotEmpty) ...[
                const SizedBox(height: AppSpacing.xs),
                Text(
                  metaLine,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: AppTextStyles.labelSmall.copyWith(
                    color: AppColors.textSecondary,
                  ),
                ),
              ],
              Align(
                alignment: Alignment.centerRight,
                child: TextButton(
                  onPressed: onOpen,
                  style: TextButton.styleFrom(
                    foregroundColor: accent,
                    textStyle: AppTextStyles.labelMedium,
                    minimumSize: const Size(48, 44),
                  ),
                  child: Text(actionLabel),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

Color _severityAccent(RiskSeverity severity) => switch (severity) {
  RiskSeverity.critical => AppColors.error,
  RiskSeverity.high => AppColors.warning,
  RiskSeverity.medium => AppColors.accent,
  RiskSeverity.low => AppColors.info,
};

String _riskMetaLine(RiskReport report) {
  final parts = <String>[];
  if (!report.isSystemIncident && report.order.trackingCode.isNotEmpty) {
    parts.add(report.order.trackingCode);
  }
  final reporterRole = switch (report.reporterRole) {
    RiskReporterRole.driver => SupportRequestAlertStrings.driverReporter,
    RiskReporterRole.customer => SupportRequestAlertStrings.customerReporter,
    _ => SupportRequestAlertStrings.systemReporter,
  };
  final reporterName = report.reporterName?.trim();
  parts.add(
    reporterName != null && reporterName.isNotEmpty
        ? '$reporterName ($reporterRole)'
        : reporterRole,
  );
  parts.add(RiskReportUi.categoryLabel(report.category));
  return parts.join(' · ');
}
