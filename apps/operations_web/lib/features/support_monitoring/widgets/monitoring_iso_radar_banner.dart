import 'package:flutter/cupertino.dart';

import '../../support/widgets/support_work_theme.dart';
import 'monitoring_hud_header.dart';

/// Thanh trạng thái tổng quan Light Operations cho tab Giám sát hành trình & sự cố.
class MonitoringIsoRadarBanner extends StatelessWidget {
  const MonitoringIsoRadarBanner({
    required this.mode,
    required this.interventionCount,
    required this.trackingCount,
    required this.automaticCount,
    required this.archiveCount,
    super.key,
  });

  final MonitoringWorkspaceMode mode;
  final int interventionCount;
  final int trackingCount;
  final int automaticCount;
  final int archiveCount;

  @override
  Widget build(BuildContext context) {
    final hasAlert = interventionCount > 0;
    final statusColor = hasAlert
        ? SupportWorkColors.error
        : trackingCount > 0
        ? SupportWorkColors.warning
        : SupportWorkColors.success;
    final statusBg = hasAlert
        ? SupportWorkColors.errorSoft
        : trackingCount > 0
        ? SupportWorkColors.warningSoft
        : SupportWorkColors.successSoft;
    final statusBorder = hasAlert
        ? SupportWorkColors.errorBorder
        : trackingCount > 0
        ? SupportWorkColors.warningBorder
        : SupportWorkColors.successBorder;
    final statusLabel = hasAlert
        ? 'CẢNH BÁO · $interventionCount CẦN CAN THIỆP'
        : trackingCount > 0
        ? 'ĐANG THEO DÕI · $trackingCount HỒ SƠ'
        : 'TÍN HIỆU GPS ỔN ĐỊNH';

    return Container(
      key: const Key('monitoring-iso-radar-banner'),
      decoration: BoxDecoration(
        color: SupportWorkColors.panel,
        borderRadius: SupportWorkRadius.modalBorder,
        border: Border.all(
          color: hasAlert
              ? SupportWorkColors.errorBorder
              : SupportWorkColors.border,
        ),
        boxShadow: SupportWorkColors.cardShadow,
      ),
      clipBehavior: Clip.antiAlias,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final showSummary = constraints.maxWidth >= 620;
          return IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Container(width: 4, color: statusColor),
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(14, 11, 14, 11),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Wrap(
                          spacing: 8,
                          runSpacing: 6,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          children: [
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 3,
                              ),
                              decoration: BoxDecoration(
                                color: statusBg,
                                borderRadius: SupportWorkRadius.pillBorder,
                                border: Border.all(color: statusBorder),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Container(
                                    width: 6,
                                    height: 6,
                                    decoration: BoxDecoration(
                                      color: statusColor,
                                      shape: BoxShape.circle,
                                    ),
                                  ),
                                  const SizedBox(width: 6),
                                  Text(
                                    statusLabel,
                                    style: SupportWorkText.mono(
                                      fontSize: 10.5,
                                      fontWeight: FontWeight.w700,
                                      color: statusColor,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            Text(
                              'GIÁM SÁT GPS & PHÂN CÔNG',
                              style: SupportWorkText.mono(
                                fontSize: 10.5,
                                fontWeight: FontWeight.w600,
                                color: SupportWorkColors.textMuted,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 6),
                        Text(
                          'Trung tâm giám sát hành trình & xử lý sự cố',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: SupportWorkText.sans(
                            fontSize: 15,
                            fontWeight: FontWeight.w700,
                            color: SupportWorkColors.text,
                          ),
                        ),
                        const SizedBox(height: 3),
                        Text(
                          hasAlert
                              ? 'Ưu tiên liên hệ trực tiếp tài xế/khách hàng, đối chiếu GPS gần nhất và chuyển báo cáo sự cố nếu cần.'
                              : 'Theo dõi tín hiệu GPS theo thời gian thực, nhật ký thu hồi tự động và kho phát lại hành trình 14 ngày.',
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: SupportWorkText.sans(
                            fontSize: 12,
                            color: SupportWorkColors.textSecondary,
                            height: 1.38,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                if (showSummary)
                  Container(
                    width: constraints.maxWidth >= 980 ? 250 : 200,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 10,
                    ),
                    decoration: const BoxDecoration(
                      color: SupportWorkColors.bgPage,
                      border: Border(
                        left: BorderSide(color: SupportWorkColors.border),
                      ),
                    ),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Container(
                              width: 28,
                              height: 28,
                              alignment: Alignment.center,
                              decoration: BoxDecoration(
                                color: SupportWorkColors.cyanSoft,
                                borderRadius: SupportWorkRadius.controlBorder,
                                border: Border.all(
                                  color: SupportWorkColors.cyanBorder,
                                ),
                              ),
                              child: Icon(
                                mode == MonitoringWorkspaceMode.incidents
                                    ? CupertinoIcons
                                          .antenna_radiowaves_left_right
                                    : CupertinoIcons.map_pin_ellipse,
                                size: 14,
                                color: SupportWorkColors.cyan,
                              ),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                mode == MonitoringWorkspaceMode.incidents
                                    ? 'Theo dõi trực tiếp'
                                    : 'Kho hành trình 14 ngày',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: SupportWorkText.sans(
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.w700,
                                  color: SupportWorkColors.text,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        Wrap(
                          spacing: 10,
                          runSpacing: 4,
                          children: [
                            _BannerStat(
                              label: 'Tự động',
                              value: '$automaticCount',
                              color: SupportWorkColors.textSecondary,
                            ),
                            _BannerStat(
                              label: 'Hành trình',
                              value: '$archiveCount',
                              color: SupportWorkColors.cyan,
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
              ],
            ),
          );
        },
      ),
    );
  }
}

class _BannerStat extends StatelessWidget {
  const _BannerStat({
    required this.label,
    required this.value,
    required this.color,
  });

  final String label;
  final String value;
  final Color color;

  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      Text(
        value,
        style: SupportWorkText.mono(
          fontSize: 12,
          fontWeight: FontWeight.w700,
          color: color,
        ),
      ),
      const SizedBox(width: 4),
      Text(
        label,
        style: SupportWorkText.sans(
          fontSize: 11.5,
          color: SupportWorkColors.textMuted,
        ),
      ),
    ],
  );
}
