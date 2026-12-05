import 'package:flutter/material.dart';
import 'package:giaohang_design/giaohang_design.dart';

import '../../support_reviews/twin/review_hud_theme.dart';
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
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final intent = _extractIntentTag(report);
    final borderColor = isDark ? ReviewHudColors.border : AppColors.border;
    final dividerColor = isDark
        ? ReviewHudColors.borderSubtle
        : AppColors.border;

    return Container(
      key: const Key('risk-summary-card'),
      decoration: BoxDecoration(
        color: isDark ? ReviewHudColors.surface : AppColors.bgCard,
        borderRadius: AppRadius.lg,
        border: Border.all(color: borderColor),
        boxShadow: isDark ? null : AppShadow.subtle,
      ),
      clipBehavior: Clip.antiAlias,
      child: IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Container(
              width: 3,
              color: isDark ? ReviewHudColors.cyan : AppColors.accent,
            ),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.all(AppSpacing.lg),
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
                              size: 15,
                              color: isDark
                                  ? ReviewHudColors.cyan
                                  : AppColors.textSecondary,
                            ),
                            const SizedBox(width: 6),
                            Flexible(
                              child: Text(
                                '${report.reporterName ?? 'Người báo cáo'} · ${_reporterRoleLabel(report.reporterRole)}',
                                style: AppTextStyles.labelMedium.copyWith(
                                  color: isDark
                                      ? ReviewHudColors.text
                                      : AppColors.textPrimary,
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
                                  ? ReviewHudColors.cyan.withValues(alpha: 0.12)
                                  : AppColors.bgLight,
                              borderRadius: AppRadius.full,
                              border: Border.all(
                                color: isDark
                                    ? ReviewHudColors.border
                                    : AppColors.border,
                              ),
                            ),
                            child: Text(
                              RiskReportUi.orderStatusLabel(
                                report.order.status,
                              ),
                              style: AppTextStyles.labelSmall.copyWith(
                                fontSize: 11,
                                color: isDark
                                    ? ReviewHudColors.cyan
                                    : AppColors.info,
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
                              color:
                                  (isDark
                                          ? ReviewHudColors.amber
                                          : AppColors.warning)
                                      .withValues(alpha: 0.14),
                              borderRadius: AppRadius.full,
                              border: Border.all(
                                color:
                                    (isDark
                                            ? ReviewHudColors.amber
                                            : AppColors.warning)
                                        .withValues(alpha: 0.45),
                              ),
                            ),
                            child: Text(
                              intent,
                              style: AppTextStyles.labelSmall.copyWith(
                                fontSize: 11,
                                color: isDark
                                    ? ReviewHudColors.amber
                                    : AppColors.warning,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                      ],
                    ),
                    Padding(
                      padding: const EdgeInsets.symmetric(
                        vertical: AppSpacing.md,
                      ),
                      child: Divider(height: 1, color: dividerColor),
                    ),
                    Text(
                      'MÔ TẢ SỰ CỐ',
                      style: AppTextStyles.labelSmall.copyWith(
                        fontSize: 10.5,
                        letterSpacing: 0.6,
                        color: isDark
                            ? ReviewHudColors.textMuted
                            : AppColors.textMuted,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.xs),
                    SelectableText(
                      report.description,
                      style: AppTextStyles.bodyMedium.copyWith(
                        height: 1.55,
                        color: isDark
                            ? ReviewHudColors.text
                            : AppColors.textPrimary,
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
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.md,
        vertical: AppSpacing.sm,
      ),
      decoration: BoxDecoration(
        color: isDark
            ? ReviewHudColors.bgDeep.withValues(alpha: 0.65)
            : AppColors.bgLight.withValues(alpha: 0.65),
        borderRadius: AppRadius.md,
        border: Border.all(
          color: isDark ? ReviewHudColors.borderSubtle : AppColors.border,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (order.pickupAddress.trim().isNotEmpty)
            _RoutePointRow(
              icon: Icons.radio_button_checked_rounded,
              color: isDark ? ReviewHudColors.emerald : AppColors.markerPickup,
              label: 'Lấy hàng',
              address: order.pickupAddress,
            ),
          if (order.pickupAddress.trim().isNotEmpty &&
              order.deliveryAddress.trim().isNotEmpty)
            const SizedBox(height: 6),
          if (order.deliveryAddress.trim().isNotEmpty)
            _RoutePointRow(
              icon: Icons.location_on_rounded,
              color: isDark ? ReviewHudColors.cyan : AppColors.markerDrop,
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
    final isDark = Theme.of(context).brightness == Brightness.dark;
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
          style: AppTextStyles.labelSmall.copyWith(
            color: isDark ? ReviewHudColors.textMuted : AppColors.textMuted,
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(width: 6),
        Expanded(
          child: Text(
            address,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: AppTextStyles.bodySmall.copyWith(
              color: isDark
                  ? ReviewHudColors.textSecondary
                  : AppColors.textPrimary,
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
