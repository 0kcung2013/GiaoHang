import 'package:flutter/material.dart';
import 'package:giaohang_design/giaohang_design.dart';

import '../../support/widgets/support_work_theme.dart';
import '../constants/risk_journey_strings.dart';
import '../constants/risk_report_strings.dart';
import '../data/risk_report_repository.dart';
import '../dialogs/risk_journey_dialog.dart';
import '../models/risk_report.dart';
import '../utils/risk_report_ui.dart';
import 'risk_attachment_section.dart';

class RiskReportSummary extends StatelessWidget {
  const RiskReportSummary({required this.report, super.key});

  final RiskReport report;

  @override
  Widget build(BuildContext context) {
    final isDark = isSupportWorkSurface(context);
    final intent = _extractIntentTag(report);
    final borderColor = isDark ? SupportWorkColors.border : AppColors.border;
    final dividerColor = isDark ? SupportWorkColors.border : AppColors.border;

    return Container(
      key: const Key('risk-summary-card'),
      padding: EdgeInsets.all(isDark ? 14 : AppSpacing.lg),
      decoration: BoxDecoration(
        color: isDark ? SupportWorkColors.panel : AppColors.bgCard,
        borderRadius: isDark ? SupportWorkRadius.modalBorder : AppRadius.lg,
        border: Border.all(color: borderColor),
        boxShadow: isDark ? SupportWorkColors.cardShadow : AppShadow.subtle,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            spacing: AppSpacing.sm,
            runSpacing: AppSpacing.xs,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    Icons.person_outline_rounded,
                    size: 16,
                    color: isDark
                        ? SupportWorkColors.textMuted
                        : AppColors.textSecondary,
                  ),
                  const SizedBox(width: 6),
                  Flexible(
                    child: Text(
                      '${report.reporterName ?? 'Người báo cáo'} · ${_reporterRoleLabel(report.reporterRole)}',
                      style: isDark
                          ? SupportWorkText.sans(
                              fontSize: 13.5,
                              fontWeight: FontWeight.w700,
                              color: SupportWorkColors.text,
                            )
                          : AppTextStyles.labelMedium.copyWith(
                              color: AppColors.textPrimary,
                              fontWeight: FontWeight.w700,
                            ),
                    ),
                  ),
                ],
              ),
              if (!report.isSystemIncident)
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 3,
                  ),
                  decoration: BoxDecoration(
                    color: isDark
                        ? SupportWorkColors.panelElevated
                        : AppColors.bgLight,
                    borderRadius: AppRadius.full,
                    border: isDark
                        ? null
                        : Border.all(color: AppColors.border),
                  ),
                  child: Text(
                    RiskReportUi.orderStatusLabel(report.order.status),
                    style: isDark
                        ? SupportWorkText.sans(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: SupportWorkColors.textSecondary,
                          )
                        : AppTextStyles.labelSmall.copyWith(
                            fontSize: 11,
                            color: AppColors.info,
                            fontWeight: FontWeight.w700,
                          ),
                  ),
                ),
              if (intent != null)
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 3,
                  ),
                  decoration: BoxDecoration(
                    color: isDark
                        ? SupportWorkColors.warningSoft
                        : AppColors.warning.withValues(alpha: 0.14),
                    borderRadius: AppRadius.full,
                    border: isDark
                        ? null
                        : Border.all(
                            color: AppColors.warning.withValues(alpha: 0.45),
                          ),
                  ),
                  child: Text(
                    intent,
                    style: isDark
                        ? SupportWorkText.sans(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: SupportWorkColors.warning,
                          )
                        : AppTextStyles.labelSmall.copyWith(
                            fontSize: 11,
                            color: AppColors.warning,
                            fontWeight: FontWeight.w700,
                          ),
                  ),
                ),
            ],
          ),
          Padding(
            padding: const EdgeInsets.symmetric(vertical: AppSpacing.md),
            child: Divider(height: 1, color: dividerColor),
          ),
          Text(
            'MÔ TẢ SỰ CỐ',
            style: isDark
                ? SupportWorkText.sans(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 0.6,
                    color: SupportWorkColors.textMuted,
                  )
                : AppTextStyles.labelSmall.copyWith(
                    fontSize: 10.5,
                    letterSpacing: 0.6,
                    color: AppColors.textMuted,
                  ),
          ),
          const SizedBox(height: 6),
          SelectableText(
            report.description,
            style: isDark
                ? SupportWorkText.sans(
                    fontSize: 14,
                    height: 1.55,
                    color: SupportWorkColors.text,
                  )
                : AppTextStyles.bodyMedium.copyWith(
                    height: 1.55,
                    color: AppColors.textPrimary,
                  ),
          ),
        ],
      ),
    );
  }
}

class RiskReportEvidenceCard extends StatelessWidget {
  const RiskReportEvidenceCard({
    required this.report,
    required this.attachments,
    this.showJourney = true,
    super.key,
  });

  final RiskReport report;
  final List<RiskReportAttachmentView>? attachments;
  final bool showJourney;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    spacing: AppSpacing.md,
    children: [
      if (report.order.pickupAddress.trim().isNotEmpty ||
          report.order.deliveryAddress.trim().isNotEmpty)
        _CompactOrderRouteStrip(order: report.order),
      if (showJourney && report.orderId.isNotEmpty)
        Align(
          alignment: Alignment.centerLeft,
          child: OutlinedButton.icon(
            onPressed: () => showDialog<void>(
              context: context,
              builder: (_) => RiskJourneyDialog(report: report),
            ),
            icon: const Icon(Icons.route_outlined, size: 18),
            label: const Text(RiskJourneyStrings.open),
          ),
        ),
      RiskAttachmentSection(items: attachments),
    ],
  );
}

class _CompactOrderRouteStrip extends StatelessWidget {
  const _CompactOrderRouteStrip({required this.order});

  final RiskOrderSummary order;

  @override
  Widget build(BuildContext context) {
    final isDark = isSupportWorkSurface(context);
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.md,
        vertical: AppSpacing.sm,
      ),
      decoration: BoxDecoration(
        color: isDark
            ? SupportWorkColors.bgPage
            : AppColors.bgLight.withValues(alpha: 0.65),
        borderRadius: isDark ? SupportWorkRadius.controlBorder : AppRadius.md,
        border: Border.all(
          color: isDark ? SupportWorkColors.border : AppColors.border,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (order.pickupAddress.trim().isNotEmpty)
            _RoutePointRow(
              icon: Icons.radio_button_checked_rounded,
              color: isDark ? SupportWorkColors.success : AppColors.markerPickup,
              label: 'Lấy hàng',
              address: order.pickupAddress,
            ),
          if (order.pickupAddress.trim().isNotEmpty &&
              order.deliveryAddress.trim().isNotEmpty)
            const SizedBox(height: 6),
          if (order.deliveryAddress.trim().isNotEmpty)
            _RoutePointRow(
              icon: Icons.location_on_rounded,
              color: isDark ? SupportWorkColors.cyan : AppColors.markerDrop,
              label: 'Giao hàng',
              address: order.deliveryAddress,
            ),
        ],
      ),
    );
  }
}

class _RoutePointRow extends StatelessWidget {
  const _RoutePointRow({
    required this.icon,
    required this.color,
    required this.label,
    required this.address,
  });

  final IconData icon;
  final Color color;
  final String label;
  final String address;

  @override
  Widget build(BuildContext context) {
    final isDark = isSupportWorkSurface(context);
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(top: 2),
          child: Icon(icon, size: 15, color: color),
        ),
        const SizedBox(width: AppSpacing.sm),
        Text(
          '$label:',
          style: isDark
              ? SupportWorkText.sans(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w600,
                  color: SupportWorkColors.textMuted,
                )
              : AppTextStyles.labelSmall.copyWith(
                  color: AppColors.textMuted,
                  fontWeight: FontWeight.w600,
                ),
        ),
        const SizedBox(width: 6),
        Expanded(
          child: Text(
            address,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: isDark
                ? SupportWorkText.sans(
                    fontSize: 13,
                    color: SupportWorkColors.text,
                    height: 1.4,
                  )
                : AppTextStyles.bodySmall.copyWith(
                    color: AppColors.textPrimary,
                  ),
          ),
        ),
      ],
    );
  }
}

String? _extractIntentTag(RiskReport report) {
  if (report.requestsCargoCancellation) {
    return RiskReportStrings.cargoCancellationRequest;
  }
  final trimmed = report.description.trimLeft();
  if (!trimmed.startsWith('[')) return null;
  final end = trimmed.indexOf(']');
  if (end <= 1 || end > 36) return null;
  return trimmed.substring(1, end).trim();
}

String _reporterRoleLabel(RiskReporterRole role) => switch (role) {
  RiskReporterRole.driver => 'Tài xế',
  RiskReporterRole.customer => 'Khách hàng',
  RiskReporterRole.support => 'CSKH',
  RiskReporterRole.admin => 'Admin',
  RiskReporterRole.unknown => 'Hệ thống',
};
