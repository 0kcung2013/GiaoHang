import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:giaohang_design/giaohang_design.dart';

import '../../support/widgets/support_work_theme.dart';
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
    final isDark = isSupportWorkSurface(context);
    final sla = riskWorkSlaBadge(report);
    final sevColor = isDark
        ? riskSeverityHudColor(report.severity)
        : RiskReportUi.severityColor(report.severity);
    final statusColor = isDark
        ? switch (report.status) {
            RiskStatus.open ||
            RiskStatus.waitingCustomer => SupportWorkColors.warning,
            RiskStatus.investigating ||
            RiskStatus.actionRequired => SupportWorkColors.cyan,
            RiskStatus.waitingAdmin => SupportWorkColors.error,
            RiskStatus.resolved => SupportWorkColors.success,
            RiskStatus.dismissed => SupportWorkColors.textSecondary,
          }
        : RiskReportUi.statusColor(report.status);
    final categoryColor = isDark
        ? SupportWorkColors.textSecondary
        : AppColors.accent;
    final showSlaSeparate =
        isDark && sla.label != RiskReportUi.statusLabel(report.status);

    return Container(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.xl,
        14,
        AppSpacing.md,
        14,
      ),
      decoration: BoxDecoration(
        color: isDark ? SupportWorkColors.panel : AppColors.bgCard,
        border: Border(
          bottom: BorderSide(
            color: isDark
                ? SupportWorkColors.border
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
                    style: isDark
                        ? SupportWorkText.sans(
                            fontSize: 17.5,
                            fontWeight: FontWeight.w700,
                            color: SupportWorkColors.text,
                            height: 1.25,
                          )
                        : AppTextStyles.headingMedium.copyWith(
                            fontSize: 17,
                            color: AppColors.textPrimary,
                          ),
                  ),
                ),
              ),
              if (onRefresh != null)
                IconButton(
                  tooltip: 'Tải lại hồ sơ',
                  onPressed: onRefresh,
                  color: isDark ? SupportWorkColors.textSecondary : null,
                  icon: Icon(
                    isDark
                        ? CupertinoIcons.arrow_2_circlepath
                        : Icons.refresh_rounded,
                    size: isDark ? 17 : 20,
                  ),
                ),
              if (onClose != null)
                IconButton(
                  tooltip: 'Đóng',
                  onPressed: onClose,
                  color: isDark
                      ? SupportWorkColors.textSecondary
                      : AppColors.textSecondary,
                  icon: Icon(
                    isDark ? CupertinoIcons.xmark : Icons.close_rounded,
                    size: isDark ? 17 : 20,
                  ),
                ),
            ],
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 6,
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
                  color: isDark ? SupportWorkColors.cyan : AppColors.primary,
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
                        ? SupportWorkColors.panelElevated
                        : AppColors.bgLight,
                    borderRadius: AppRadius.full,
                    border: isDark
                        ? null
                        : Border.all(color: AppColors.border),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        isDark
                            ? CupertinoIcons.cube_box
                            : Icons.receipt_long_outlined,
                        size: 13,
                        color: isDark
                            ? SupportWorkColors.textMuted
                            : AppColors.primary,
                      ),
                      const SizedBox(width: 5),
                      Flexible(
                        child: SelectableText(
                          report.order.trackingCode,
                          style: isDark
                              ? SupportWorkText.mono(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600,
                                  color: SupportWorkColors.text,
                                )
                              : AppTextStyles.mono.copyWith(
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.w700,
                                  color: AppColors.primary,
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
                        ? SupportWorkColors.textMuted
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
                      style: isDark
                          ? SupportWorkText.sans(
                              fontSize: 12.5,
                              color: SupportWorkColors.textSecondary,
                            )
                          : AppTextStyles.bodySmall.copyWith(
                              color: AppColors.textSecondary,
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
      color: color.withValues(alpha: isDark ? 0.14 : 0.1),
      borderRadius: AppRadius.full,
      border: isDark
          ? null
          : Border.all(color: color.withValues(alpha: 0.25)),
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
            style: isDark
                ? SupportWorkText.sans(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: color,
                    height: 1.2,
                  )
                : AppTextStyles.labelSmall.copyWith(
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
    final isDark = isSupportWorkSurface(context);
    if (report.isSystemIncident) {
      return Container(
        padding: const EdgeInsets.all(AppSpacing.lg),
        decoration: BoxDecoration(
          color: isDark
              ? SupportWorkColors.cyanSoft
              : AppColors.primary.withValues(alpha: 0.06),
          borderRadius: isDark ? SupportWorkRadius.controlBorder : AppRadius.lg,
          border: Border.all(
            color: isDark
                ? SupportWorkColors.cyanBorder
                : AppColors.primary.withValues(alpha: 0.2),
          ),
        ),
        child: Row(
          children: [
            Icon(
              Icons.dns_outlined,
              color: isDark ? SupportWorkColors.cyan : AppColors.primary,
            ),
            const SizedBox(width: AppSpacing.md),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Phạm vi toàn hệ thống',
                    style: AppTextStyles.labelMedium.copyWith(
                      color: isDark ? SupportWorkColors.text : null,
                    ),
                  ),
                  Text(
                    report.component?.trim().isNotEmpty == true
                        ? 'Thành phần: ${report.component}'
                        : 'Chưa xác định thành phần bị ảnh hưởng',
                    style: AppTextStyles.bodySmall.copyWith(
                      color: isDark
                          ? SupportWorkColors.textSecondary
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
        color: isDark ? SupportWorkColors.panel : AppColors.bgCard,
        borderRadius: isDark ? SupportWorkRadius.controlBorder : AppRadius.lg,
        border: Border.all(
          color: isDark ? SupportWorkColors.border : AppColors.border,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            RiskReportStrings.orderOverview,
            style: AppTextStyles.labelSmall.copyWith(
              color: isDark ? SupportWorkColors.textMuted : null,
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          SelectableText(
            report.order.trackingCode,
            style: isDark
                ? SupportWorkText.mono(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: SupportWorkColors.text,
                  )
                : AppTextStyles.mono,
          ),
          const SizedBox(height: AppSpacing.xs),
          Text(
            RiskReportUi.orderStatusLabel(report.order.status),
            style: AppTextStyles.labelMedium.copyWith(
              color: isDark ? SupportWorkColors.cyan : AppColors.info,
            ),
          ),
          const SizedBox(height: AppSpacing.lg),
          _RouteLine(
            icon: Icons.radio_button_checked_rounded,
            color: isDark ? SupportWorkColors.success : AppColors.markerPickup,
            text: report.order.pickupAddress,
          ),
          Padding(
            padding: const EdgeInsets.only(left: 9),
            child: Align(
              alignment: Alignment.centerLeft,
              child: SizedBox(
                height: 16,
                child: VerticalDivider(
                  color: isDark ? SupportWorkColors.border : AppColors.border,
                  width: 1,
                ),
              ),
            ),
          ),
          _RouteLine(
            icon: Icons.location_on_rounded,
            color: isDark ? SupportWorkColors.cyan : AppColors.markerDrop,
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
    final isDark = isSupportWorkSurface(context);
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
              color: isDark ? SupportWorkColors.text : AppColors.textPrimary,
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
    final isDark = isSupportWorkSurface(context);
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
                    width: 32,
                    height: 32,
                    decoration: BoxDecoration(
                      color: isDark
                          ? SupportWorkColors.bgPage
                          : AppColors.bgLight,
                      borderRadius: AppRadius.full,
                      border: isDark
                          ? Border.all(color: SupportWorkColors.border)
                          : null,
                    ),
                    child: Icon(
                      RiskReportUi.statusIcon(event.toStatus),
                      size: 16,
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
                          style: isDark
                              ? SupportWorkText.sans(
                                  fontSize: 13.5,
                                  fontWeight: FontWeight.w600,
                                  color: SupportWorkColors.text,
                                )
                              : AppTextStyles.labelMedium,
                        ),
                        Text(
                          RiskReportUi.formatDateTime(event.createdAt),
                          style: isDark
                              ? SupportWorkText.mono(
                                  fontSize: 12,
                                  color: SupportWorkColors.textMuted,
                                )
                              : AppTextStyles.bodySmall.copyWith(
                                  color: AppColors.textMuted,
                                ),
                        ),
                        if ((event.note ?? '').isNotEmpty)
                          Padding(
                            padding: const EdgeInsets.only(top: 2),
                            child: Text(
                              event.note!,
                              style: isDark
                                  ? SupportWorkText.sans(
                                      fontSize: 13,
                                      color: SupportWorkColors.textSecondary,
                                      height: 1.4,
                                    )
                                  : AppTextStyles.bodySmall,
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
    final isDark = isSupportWorkSurface(context);
    final tone = isDark ? SupportWorkColors.success : AppColors.success;
    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: isDark
            ? SupportWorkColors.successSoft
            : tone.withValues(alpha: 0.07),
        borderRadius: isDark ? SupportWorkRadius.controlBorder : AppRadius.md,
        border: Border.all(
          color: isDark
              ? SupportWorkColors.successBorder
              : tone.withValues(alpha: 0.2),
        ),
      ),
      child: Text(
        'Kết luận: $text',
        style: isDark
            ? SupportWorkText.sans(
                fontSize: 13.5,
                color: SupportWorkColors.text,
                height: 1.45,
              )
            : AppTextStyles.bodySmall,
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
