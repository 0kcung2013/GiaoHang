import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:giaohang_design/giaohang_design.dart';
import 'package:giaohang_domain/giaohang_domain.dart';

import '../../risk_reports/utils/risk_report_ui.dart';
import '../constants/support_ticket_strings.dart';
import '../utils/support_ticket_ui.dart';
import '../widgets/support_work_theme.dart';
import 'support_alert_item.dart';
import 'support_request_alerts_controller.dart';
import 'support_request_alert_strings.dart';

enum _InboxFilter { all, work, risk, monitoring }

class SupportRequestInbox extends StatefulWidget {
  const SupportRequestInbox({required this.controller, super.key});
  final SupportRequestAlertsController controller;

  @override
  State<SupportRequestInbox> createState() => _SupportRequestInboxState();
}

class _SupportRequestInboxState extends State<SupportRequestInbox> {
  _InboxFilter _filter = _InboxFilter.all;

  List<SupportAlertItem> _applyFilter(List<SupportAlertItem> alerts) =>
      switch (_filter) {
        _InboxFilter.all => alerts,
        _InboxFilter.work =>
          alerts.where((item) => !item.isRisk && !item.isMonitoring).toList(),
        _InboxFilter.risk => alerts.where((item) => item.isRisk).toList(),
        _InboxFilter.monitoring =>
          alerts.where((item) => !item.isRisk && item.isMonitoring).toList(),
      };

  @override
  Widget build(BuildContext context) {
    final controller = widget.controller;
    return SafeArea(
      top: false,
      child: ListenableBuilder(
        listenable: controller,
        builder: (context, _) {
          final allAlerts = controller.alerts;
          final alerts = controller.adminDecisionsOnly
              ? allAlerts
              : _applyFilter(allAlerts);
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Container(
                padding: const EdgeInsets.fromLTRB(16, 14, 10, 12),
                decoration: const BoxDecoration(
                  color: SupportWorkColors.panelElevated,
                  border: Border(
                    bottom: BorderSide(color: SupportWorkColors.border),
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      children: [
                        const SupportWorkIconBadge(
                          icon: CupertinoIcons.bell_fill,
                          size: 30,
                          iconSize: 15,
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                controller.adminDecisionsOnly
                                    ? SupportRequestAlertStrings.adminTitle
                                    : SupportRequestAlertStrings.title,
                                style: SupportWorkText.sans(
                                  fontSize: 15,
                                  fontWeight: FontWeight.w700,
                                  color: SupportWorkColors.text,
                                ),
                              ),
                              if (controller.unreadCount > 0)
                                Text(
                                  '${controller.unreadCount} thông báo chưa xem',
                                  style: SupportWorkText.mono(
                                    fontSize: 11,
                                    color: SupportWorkColors.cyan,
                                  ),
                                ),
                            ],
                          ),
                        ),
                        IconButton(
                          tooltip: SupportRequestAlertStrings.close,
                          onPressed: () => Navigator.pop(context),
                          icon: const Icon(
                            CupertinoIcons.xmark,
                            size: 16,
                            color: SupportWorkColors.cyan,
                          ),
                        ),
                      ],
                    ),
                    if (!controller.adminDecisionsOnly) ...[
                      const SizedBox(height: 10),
                      Wrap(
                        spacing: 6,
                        runSpacing: 6,
                        children: [
                          _FilterPill(
                            label: 'Tất cả',
                            count: allAlerts.length,
                            selected: _filter == _InboxFilter.all,
                            onTap: () =>
                                setState(() => _filter = _InboxFilter.all),
                          ),
                          _FilterPill(
                            label: SupportTicketStrings.workTitle,
                            count: allAlerts
                                .where((i) => !i.isRisk && !i.isMonitoring)
                                .length,
                            selected: _filter == _InboxFilter.work,
                            onTap: () =>
                                setState(() => _filter = _InboxFilter.work),
                          ),
                          _FilterPill(
                            label: SupportTicketStrings.riskQueue,
                            count: allAlerts.where((i) => i.isRisk).length,
                            selected: _filter == _InboxFilter.risk,
                            danger: true,
                            onTap: () =>
                                setState(() => _filter = _InboxFilter.risk),
                          ),
                          _FilterPill(
                            label: SupportTicketStrings.monitoring,
                            count: allAlerts
                                .where((i) => !i.isRisk && i.isMonitoring)
                                .length,
                            selected: _filter == _InboxFilter.monitoring,
                            danger: true,
                            onTap: () => setState(
                              () => _filter = _InboxFilter.monitoring,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ],
                ),
              ),
              if (controller.unreadCount > 0)
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 4,
                  ),
                  decoration: const BoxDecoration(
                    border: Border(
                      bottom: BorderSide(color: SupportWorkColors.border),
                    ),
                  ),
                  child: Align(
                    alignment: Alignment.centerRight,
                    child: TextButton.icon(
                      onPressed: controller.markAllRead,
                      icon: const Icon(CupertinoIcons.checkmark_alt, size: 14),
                      label: const Text(SupportRequestAlertStrings.markRead),
                    ),
                  ),
                ),
              if (controller.failed)
                Padding(
                  padding: const EdgeInsets.all(12),
                  child: Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: SupportWorkColors.errorSoft,
                      borderRadius: SupportWorkRadius.controlBorder,
                      border: Border.all(color: SupportWorkColors.errorBorder),
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: Text(
                            SupportRequestAlertStrings.failed,
                            style: SupportWorkText.sans(
                              fontSize: 12.5,
                              color: SupportWorkColors.error,
                            ),
                          ),
                        ),
                        TextButton(
                          onPressed: controller.reconnect,
                          child: const Text(
                            SupportRequestAlertStrings.reconnect,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              if (controller.loading)
                const LinearProgressIndicator(
                  minHeight: 2,
                  color: SupportWorkColors.cyan,
                  backgroundColor: Colors.transparent,
                  semanticsLabel: SupportRequestAlertStrings.loading,
                ),
              Expanded(
                child: alerts.isEmpty
                    ? Center(
                        child: Padding(
                          padding: const EdgeInsets.all(AppSpacing.xl2),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const SupportWorkIconBadge(
                                icon: CupertinoIcons.bell_slash,
                                size: 44,
                                iconSize: 20,
                              ),
                              const SizedBox(height: 10),
                              Text(
                                controller.loading
                                    ? SupportRequestAlertStrings.loading
                                    : controller.adminDecisionsOnly
                                    ? SupportRequestAlertStrings.adminEmpty
                                    : SupportRequestAlertStrings.empty,
                                style: SupportWorkText.sans(
                                  fontSize: 13.5,
                                  color: SupportWorkColors.textSecondary,
                                ),
                                textAlign: TextAlign.center,
                              ),
                            ],
                          ),
                        ),
                      )
                    : ListView.separated(
                        padding: const EdgeInsets.symmetric(vertical: 6),
                        itemCount: alerts.length,
                        separatorBuilder: (_, _) => const Divider(
                          height: 1,
                          color: SupportWorkColors.border,
                        ),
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
    );
  }
}

class _FilterPill extends StatelessWidget {
  const _FilterPill({
    required this.label,
    required this.count,
    required this.selected,
    required this.onTap,
    this.danger = false,
  });

  final String label;
  final int count;
  final bool selected;
  final bool danger;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final urgent = danger && count > 0 && !selected;
    final fg = selected
        ? SupportWorkColors.cyan
        : urgent
        ? SupportWorkColors.error
        : SupportWorkColors.textSecondary;
    final bg = selected
        ? SupportWorkColors.cyanSoft
        : urgent
        ? SupportWorkColors.errorSoft
        : SupportWorkColors.bgPage;
    final border = selected
        ? SupportWorkColors.cyanBorder
        : urgent
        ? SupportWorkColors.errorBorder
        : SupportWorkColors.border;

    return Material(
      color: bg,
      borderRadius: SupportWorkRadius.pillBorder,
      child: InkWell(
        onTap: onTap,
        borderRadius: SupportWorkRadius.pillBorder,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
          decoration: BoxDecoration(
            borderRadius: SupportWorkRadius.pillBorder,
            border: Border.all(color: border),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                label,
                style: SupportWorkText.sans(
                  fontSize: 11.5,
                  fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                  color: fg,
                ),
              ),
              const SizedBox(width: 5),
              Text(
                '$count',
                style: SupportWorkText.mono(
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  color: fg,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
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
        ? CupertinoIcons.exclamationmark_shield_fill
        : item.isMonitoring
        ? Icons.radar_rounded
        : CupertinoIcons.chat_bubble_2_fill;
    final accent = isRisk
        ? _riskTone(risk.severity)
        : item.isMonitoring
        ? SupportWorkColors.error
        : SupportWorkColors.cyan;
    final preview = isRisk
        ? risk.description
        : CaseMessageContent.decode(item.subtitle).text;
    final sourceLabel = isRisk
        ? _riskSourceLabel(risk)
        : item.isMonitoring
        ? SupportTicketStrings.monitoring
        : SupportTicketStrings.workTitle;

    return Material(
      color: unread
          ? accent.withValues(alpha: 0.08)
          : SupportWorkColors.panel,
      child: InkWell(
        onTap: onTap,
        hoverColor: SupportWorkColors.panelElevated,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 34,
                height: 34,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: accent.withValues(alpha: 0.14),
                  borderRadius: SupportWorkRadius.controlBorder,
                  border: Border.all(color: accent.withValues(alpha: 0.45)),
                ),
                child: Icon(leadingIcon, color: accent, size: 17),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        if (unread) ...[
                          Container(
                            width: 6,
                            height: 6,
                            decoration: BoxDecoration(
                              color: accent,
                              shape: BoxShape.circle,
                            ),
                          ),
                          const SizedBox(width: 6),
                        ],
                        Expanded(
                          child: Text(
                            item.title,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: SupportWorkText.sans(
                              fontSize: 13.5,
                              fontWeight: FontWeight.w700,
                              color: SupportWorkColors.text,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 3),
                    Text(
                      preview,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: SupportWorkText.sans(
                        fontSize: 12.5,
                        color: SupportWorkColors.textSecondary,
                        height: 1.35,
                      ),
                    ),
                    const SizedBox(height: 5),
                    Text(
                      '$sourceLabel · ${SupportTicketUi.dateTimeLabel(item.createdAt)}',
                      style: SupportWorkText.mono(
                        fontSize: 11,
                        color: SupportWorkColors.textMuted,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 6),
              const Padding(
                padding: EdgeInsets.only(top: 8),
                child: Icon(
                  CupertinoIcons.chevron_right,
                  size: 14,
                  color: SupportWorkColors.textMuted,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

Color _riskTone(RiskSeverity severity) => switch (severity) {
  RiskSeverity.critical => SupportWorkColors.error,
  RiskSeverity.high => SupportWorkColors.warning,
  RiskSeverity.medium => SupportWorkColors.cyan,
  RiskSeverity.low => SupportWorkColors.success,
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
