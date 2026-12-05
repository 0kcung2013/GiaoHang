import 'package:flutter/material.dart';
import 'package:giaohang_design/giaohang_design.dart';

import '../../support_reviews/twin/review_hud_theme.dart';
import '../models/risk_report.dart';
import '../constants/risk_report_strings.dart';
import '../utils/risk_report_ui.dart';
import 'risk_work_hud.dart';

class RiskReportDetailHeader extends StatelessWidget {
  const RiskReportDetailHeader({
    required this.report,
    required this.onClose,
    this.onRefresh,
    super.key,
  });

  final RiskReport report;
  final VoidCallback? onClose;
  final VoidCallback? onRefresh;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final sla = riskWorkSlaBadge(report);
    final sevColor = isDark
        ? riskSeverityHudColor(report.severity)
        : RiskReportUi.severityColor(report.severity);
    final statusColor = RiskReportUi.statusColor(report.status);
    final categoryColor = isDark ? ReviewHudColors.violet : AppColors.accent;
    final showSlaSeparate =
        isDark && sla.label != RiskReportUi.statusLabel(report.status);

    return Container(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.xl,
        AppSpacing.md,
        AppSpacing.md,
        AppSpacing.md,
      ),
      decoration: BoxDecoration(
        color: isDark ? ReviewHudColors.surfaceStrong : AppColors.bgCard,
        border: Border(
          bottom: BorderSide(
            color: isDark
                ? ReviewHudColors.border
                : AppColors.accent.withValues(alpha: 0.22),
          ),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Tooltip(
                  message: report.title,
                  child: Text(
                    report.title,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: AppTextStyles.headingMedium.copyWith(
                      fontSize: 17,
                      color: isDark
                          ? ReviewHudColors.text
                          : AppColors.textPrimary,
                    ),
                  ),
                ),
              ),
              if (onRefresh != null)
                IconButton(
                  tooltip: 'Tải lại hồ sơ',
                  onPressed: onRefresh,
                  color: isDark ? ReviewHudColors.cyan : null,
                  icon: const Icon(Icons.refresh_rounded, size: 20),
                ),
              if (onClose != null)
                IconButton(
                  tooltip: 'Đóng',
                  onPressed: onClose,
                  color: isDark
                      ? ReviewHudColors.textSecondary
                      : AppColors.textSecondary,
                  icon: const Icon(Icons.close_rounded, size: 20),
                ),
            ],
          ),
          const SizedBox(height: AppSpacing.xs),
          Wrap(
            spacing: AppSpacing.sm,
            runSpacing: AppSpacing.xs,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              _HeaderChip(
                label: RiskReportUi.statusLabel(report.status),
                icon: RiskReportUi.statusIcon(report.status),
                color: statusColor,
                isDark: isDark,
              ),
              _HeaderChip(
                label: RiskReportUi.severityLabel(report.severity),
                icon: RiskReportUi.severityIcon(report.severity),
                color: sevColor,
                isDark: isDark,
              ),
              _HeaderChip(
                label: RiskReportUi.categoryLabel(report.category),
                icon: RiskReportUi.categoryIcon(report.category),
                color: categoryColor,
                isDark: isDark,
              ),
              if (showSlaSeparate)
                _HeaderChip(
                  label: sla.label,
                  icon: Icons.schedule_rounded,
                  color: sla.tone,
                  isDark: isDark,
                ),
              if (report.isSystemIncident)
                _HeaderChip(
                  label: 'Sự cố hệ thống',
                  icon: Icons.dns_outlined,
                  color: isDark ? ReviewHudColors.cyan : AppColors.primary,
                  isDark: isDark,
                )
              else if (report.order.trackingCode.isNotEmpty)
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 3,
                  ),
                  decoration: BoxDecoration(
                    color: isDark
                        ? ReviewHudColors.surfaceSubtle
                        : AppColors.bgLight,
                    borderRadius: AppRadius.full,
                    border: Border.all(
                      color: isDark
                          ? ReviewHudColors.borderStrong
                          : AppColors.border,
                    ),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.receipt_long_outlined,
                        size: 13,
                        color: isDark
                            ? ReviewHudColors.cyan
                            : AppColors.primary,
                      ),
                      const SizedBox(width: 4),
                      Flexible(
                        child: SelectableText(
                          report.order.trackingCode,
                          style: AppTextStyles.mono.copyWith(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w700,
                            color: isDark
                                ? ReviewHudColors.cyan
                                : AppColors.primary,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    Icons.support_agent_outlined,
                    size: 14,
                    color: isDark
                        ? ReviewHudColors.textMuted
                        : AppColors.textSecondary,
                  ),
                  const SizedBox(width: 4),
                  Flexible(
                    child: Text(
                      report.assignedTo == null
                          ? RiskReportStrings.unassigned
                          : 'Phụ trách: ${report.assignedToName ?? 'Đã tiếp nhận'}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTextStyles.bodySmall.copyWith(
                        color: isDark
                            ? ReviewHudColors.textSecondary
                            : AppColors.textSecondary,
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _HeaderChip extends StatelessWidget {
  const _HeaderChip({
    required this.label,
    required this.icon,
    required this.color,
    required this.isDark,
  });

  final String label;
  final IconData icon;
  final Color color;
  final bool isDark;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
    decoration: BoxDecoration(
      color: color.withValues(alpha: isDark ? 0.16 : 0.1),
      borderRadius: AppRadius.full,
      border: Border.all(color: color.withValues(alpha: isDark ? 0.45 : 0.25)),
    ),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 13, color: color),
        const SizedBox(width: 4),
        Flexible(
          child: Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: AppTextStyles.labelSmall.copyWith(
              fontSize: 11,
              fontWeight: FontWeight.w700,
              color: color,
            ),
          ),
        ),
      ],
    ),
  );
}

class RiskOrderRoute extends StatelessWidget {
  const RiskOrderRoute({required this.report, super.key});
  final RiskReport report;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    if (report.isSystemIncident) {
      return Container(
        padding: const EdgeInsets.all(AppSpacing.lg),
        decoration: BoxDecoration(
          color: isDark
              ? ReviewHudColors.cyan.withValues(alpha: 0.12)
              : AppColors.primary.withValues(alpha: 0.06),
          borderRadius: AppRadius.lg,
          border: Border.all(
            color: isDark
                ? ReviewHudColors.borderStrong
                : AppColors.primary.withValues(alpha: 0.2),
          ),
        ),
        child: Row(
          children: [
            Icon(
              Icons.dns_outlined,
              color: isDark ? ReviewHudColors.cyan : AppColors.primary,
            ),
            const SizedBox(width: AppSpacing.md),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Phạm vi toàn hệ thống',
                    style: AppTextStyles.labelMedium.copyWith(
                      color: isDark ? ReviewHudColors.text : null,
                    ),
                  ),
                  Text(
                    report.component?.trim().isNotEmpty == true
                        ? 'Thành phần: ${report.component}'
                        : 'Chưa xác định thành phần bị ảnh hưởng',
                    style: AppTextStyles.bodySmall.copyWith(
                      color: isDark
                          ? ReviewHudColors.textSecondary
                          : AppColors.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      );
    }
    return Container(
      padding: const EdgeInsets.all(AppSpacing.lg),
      decoration: BoxDecoration(
        color: isDark ? ReviewHudColors.surface : AppColors.bgCard,
        borderRadius: AppRadius.lg,
        border: Border.all(
          color: isDark ? ReviewHudColors.border : AppColors.border,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            RiskReportStrings.orderOverview,
            style: AppTextStyles.labelSmall.copyWith(
              color: isDark ? ReviewHudColors.textMuted : null,
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          SelectableText(
            report.order.trackingCode,
            style: AppTextStyles.mono.copyWith(
              color: isDark ? ReviewHudColors.cyan : null,
            ),
          ),
          const SizedBox(height: AppSpacing.xs),
          Text(
            RiskReportUi.orderStatusLabel(report.order.status),
            style: AppTextStyles.labelMedium.copyWith(
              color: isDark ? ReviewHudColors.cyan : AppColors.info,
            ),
          ),
          const SizedBox(height: AppSpacing.lg),
          _RouteLine(
            icon: Icons.radio_button_checked_rounded,
            color: AppColors.markerPickup,
            text: report.order.pickupAddress,
          ),
          Padding(
            padding: const EdgeInsets.only(left: 9),
            child: Align(
              alignment: Alignment.centerLeft,
              child: SizedBox(
                height: 16,
                child: VerticalDivider(
                  color: isDark ? ReviewHudColors.border : AppColors.border,
                  width: 1,
                ),
              ),
            ),
          ),
          _RouteLine(
            icon: Icons.location_on_rounded,
            color: AppColors.markerDrop,
            text: report.order.deliveryAddress,
          ),
        ],
      ),
    );
  }
}

class _RouteLine extends StatelessWidget {
  const _RouteLine({
    required this.icon,
    required this.color,
    required this.text,
  });
  final IconData icon;
  final Color color;
  final String text;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Row(
      children: [
        Icon(icon, size: 19, color: color),
        const SizedBox(width: AppSpacing.md),
        Expanded(
          child: Text(
            text,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: AppTextStyles.bodySmall.copyWith(
              color: isDark ? ReviewHudColors.text : AppColors.textPrimary,
            ),
          ),
        ),
      ],
    );
  }
}

class RiskEventTimeline extends StatelessWidget {
  const RiskEventTimeline({required this.events, super.key});
  final List<RiskReportEvent>? events;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    if (events == null) return const _TimelineLoading();
    return Column(
      children: events!
          .map(
            (event) => Padding(
              padding: const EdgeInsets.only(bottom: AppSpacing.md),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    width: 34,
                    height: 34,
                    decoration: BoxDecoration(
                      color: isDark
                          ? ReviewHudColors.surfaceSubtle
                          : AppColors.bgLight,
                      borderRadius: AppRadius.full,
                      border: isDark
                          ? Border.all(color: ReviewHudColors.border)
                          : null,
                    ),
                    child: Icon(
                      RiskReportUi.statusIcon(event.toStatus),
                      size: 18,
                      color: RiskReportUi.statusColor(event.toStatus),
                    ),
                  ),
                  const SizedBox(width: AppSpacing.md),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          RiskReportUi.eventLabel(event.eventType),
                          style: AppTextStyles.labelMedium.copyWith(
                            color: isDark ? ReviewHudColors.text : null,
                          ),
                        ),
                        Text(
                          RiskReportUi.formatDateTime(event.createdAt),
                          style: AppTextStyles.bodySmall.copyWith(
                            color: isDark
                                ? ReviewHudColors.textMuted
                                : AppColors.textMuted,
                          ),
                        ),
                        if ((event.note ?? '').isNotEmpty)
                          Text(
                            event.note!,
                            style: AppTextStyles.bodySmall.copyWith(
                              color: isDark
                                  ? ReviewHudColors.textSecondary
                                  : null,
                            ),
                          ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          )
          .toList(),
    );
  }
}

class RiskResolutionBlock extends StatelessWidget {
  const RiskResolutionBlock({required this.text, super.key});
  final String text;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final tone = isDark ? ReviewHudColors.emerald : AppColors.success;
    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: tone.withValues(alpha: isDark ? 0.14 : 0.07),
        borderRadius: AppRadius.md,
        border: Border.all(color: tone.withValues(alpha: isDark ? 0.45 : 0.2)),
      ),
      child: Text(
        'Kết luận: $text',
        style: AppTextStyles.bodySmall.copyWith(
          color: isDark ? ReviewHudColors.text : null,
        ),
      ),
    );
  }
}

class _TimelineLoading extends StatelessWidget {
  const _TimelineLoading();

  @override
  Widget build(BuildContext context) {
    return const Column(
      children: [
        _TimelinePlaceholder(width: 220),
        SizedBox(height: AppSpacing.md),
        _TimelinePlaceholder(width: 170),
      ],
    );
  }
}

class _TimelinePlaceholder extends StatelessWidget {
  const _TimelinePlaceholder({required this.width});
  final double width;

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: Alignment.centerLeft,
      child: Container(
        width: width,
        height: 18,
        decoration: const BoxDecoration(
          color: AppColors.border,
          borderRadius: AppRadius.sm,
        ),
      ),
    );
  }
}
