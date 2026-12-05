import 'package:flutter/material.dart';
import 'package:giaohang_design/giaohang_design.dart';
import 'package:giaohang_domain/giaohang_domain.dart';

import '../../risk_reports/utils/risk_report_ui.dart';
import '../constants/support_ticket_strings.dart';
import '../utils/support_ticket_ui.dart';
import 'support_alert_item.dart';
import 'support_request_alerts_controller.dart';
import 'support_request_alert_strings.dart';

class SupportRequestInbox extends StatelessWidget {
  const SupportRequestInbox({required this.controller, super.key});
  final SupportRequestAlertsController controller;

  @override
  Widget build(BuildContext context) => FractionallySizedBox(
    heightFactor: 0.75,
    child: SafeArea(
      top: false,
      child: ListenableBuilder(
        listenable: controller,
        builder: (context, _) {
          final alerts = controller.alerts;
          return Column(
            children: [
              Padding(
                padding: const EdgeInsets.all(AppSpacing.lg),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        controller.adminDecisionsOnly
                            ? SupportRequestAlertStrings.adminTitle
                            : SupportRequestAlertStrings.title,
                        style: AppTextStyles.headingMedium,
                      ),
                    ),
                    IconButton(
                      tooltip: SupportRequestAlertStrings.close,
                      onPressed: () => Navigator.pop(context),
                      icon: const Icon(Icons.close_rounded),
                    ),
                  ],
                ),
              ),
              if (controller.unreadCount > 0)
                Align(
                  alignment: Alignment.centerRight,
                  child: TextButton(
                    onPressed: controller.markAllRead,
                    style: TextButton.styleFrom(
                      foregroundColor: AppColors.accent,
                      textStyle: AppTextStyles.labelMedium,
                      minimumSize: const Size(48, 48),
                    ),
                    child: const Text(SupportRequestAlertStrings.markRead),
                  ),
                ),
              if (controller.failed)
                Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.lg,
                  ),
                  child: Column(
                    children: [
                      Text(
                        SupportRequestAlertStrings.failed,
                        style: AppTextStyles.bodyMedium.copyWith(
                          color: AppColors.error,
                        ),
                      ),
                      TextButton(
                        onPressed: controller.reconnect,
                        child: const Text(SupportRequestAlertStrings.reconnect),
                      ),
                    ],
                  ),
                ),
              if (controller.loading)
                const LinearProgressIndicator(
                  color: AppColors.accent,
                  semanticsLabel: SupportRequestAlertStrings.loading,
                ),
              Expanded(
                child: alerts.isEmpty
                    ? Center(
                        child: Padding(
                          padding: const EdgeInsets.all(AppSpacing.xl2),
                          child: Text(
                            controller.loading
                                ? SupportRequestAlertStrings.loading
                                : controller.adminDecisionsOnly
                                ? SupportRequestAlertStrings.adminEmpty
                                : SupportRequestAlertStrings.empty,
                            style: AppTextStyles.bodyMedium,
                            textAlign: TextAlign.center,
                          ),
                        ),
                      )
                    : ListView.separated(
                        itemCount: alerts.length,
                        separatorBuilder: (_, _) =>
                            const Divider(height: 1, color: AppColors.border),
                        itemBuilder: (context, index) {
                          final item = alerts[index];
                          final unread = controller.isAlertUnread(item);
                          return _AlertInboxTile(
                            item: item,
                            unread: unread,
                            onTap: () => Navigator.pop(context, item),
                          );
                        },
                      ),
              ),
            ],
          );
        },
      ),
    ),
  );
}

class _AlertInboxTile extends StatelessWidget {
  const _AlertInboxTile({
    required this.item,
    required this.unread,
    required this.onTap,
  });

  final SupportAlertItem item;
  final bool unread;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final risk = item.riskReport;
    final isRisk = risk != null;
    final leadingIcon = isRisk
        ? Icons.report_problem_outlined
        : item.isMonitoring
        ? Icons.radar_rounded
        : Icons.forum_outlined;
    final accent = isRisk
        ? _riskTone(risk.severity)
        : AppColors.accent;
    final preview = isRisk
        ? risk.description
        : CaseMessageContent.decode(item.subtitle).text;
    final sourceLabel = isRisk
        ? _riskSourceLabel(risk)
        : item.isMonitoring
        ? SupportTicketStrings.monitoring
        : SupportTicketStrings.ticketQueue;

    return Material(
      color: unread ? AppColors.accentLight : AppColors.bgCard,
      child: ListTile(
        contentPadding: const EdgeInsets.all(AppSpacing.lg),
        leading: Icon(leadingIcon, color: accent),
        title: Text(item.title, style: AppTextStyles.labelLarge),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              preview,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: AppTextStyles.bodySmall,
            ),
            const SizedBox(height: AppSpacing.xs),
            Text(
              '$sourceLabel · ${SupportTicketUi.dateTimeLabel(item.createdAt)}',
              style: AppTextStyles.labelSmall.copyWith(
                color: AppColors.textSecondary,
              ),
            ),
          ],
        ),
        trailing: const Icon(Icons.chevron_right_rounded),
        onTap: onTap,
      ),
    );
  }
}

Color _riskTone(RiskSeverity severity) => switch (severity) {
  RiskSeverity.critical => AppColors.error,
  RiskSeverity.high => AppColors.warning,
  RiskSeverity.medium => AppColors.accent,
  RiskSeverity.low => AppColors.info,
};

String _riskSourceLabel(RiskReport report) {
  final parts = <String>[SupportRequestAlertStrings.riskQueue];
  if (!report.isSystemIncident && report.order.trackingCode.isNotEmpty) {
    parts.add(report.order.trackingCode);
  }
  parts.add(switch (report.reporterRole) {
    RiskReporterRole.driver => SupportRequestAlertStrings.driverReporter,
    RiskReporterRole.customer => SupportRequestAlertStrings.customerReporter,
    _ => SupportRequestAlertStrings.systemReporter,
  });
  parts.add(RiskReportUi.severityLabel(report.severity));
  return parts.join(' · ');
}
