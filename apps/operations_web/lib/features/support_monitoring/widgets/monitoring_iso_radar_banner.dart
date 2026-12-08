import 'dart:math' as math;

import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

import '../../../core/widgets/iso_draw.dart';
import '../../support/widgets/support_work_theme.dart';
import 'monitoring_hud_header.dart';

/// Khối diorama Isometric 3D hiển thị trực quan trạng thái hệ thống giám sát:
/// trạm điều phối trung tâm, tín hiệu GPS tài xế, điểm giao/khách và kho lưu trữ R2 14 ngày.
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
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF0A1D36), Color(0xFF061124)],
        ),
        borderRadius: SupportWorkRadius.modalBorder,
        border: Border.all(
          color: hasAlert
              ? SupportWorkColors.errorBorder
              : SupportWorkColors.borderStrong,
        ),
        boxShadow: [
          BoxShadow(
            color: (hasAlert ? SupportWorkColors.error : SupportWorkColors.cyan)
                .withValues(alpha: 0.10),
            blurRadius: 16,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      clipBehavior: Clip.antiAlias,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final showScene = constraints.maxWidth >= 560;
          return Row(
            children: [
              Expanded(
                flex: 3,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(14, 10, 12, 10),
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
                            'ISOMETRIC TELEMETRY · GPS & PHÂN CÔNG',
                            style: SupportWorkText.mono(
                              fontSize: 10.5,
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
                          height: 1.35,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              if (showScene)
                SizedBox(
                  width: constraints.maxWidth >= 980 ? 276 : 210,
                  height: 92,
                  child: TweenAnimationBuilder<double>(
                    tween: Tween<double>(
                      end: mode == MonitoringWorkspaceMode.incidents ? 0.0 : 1.0,
                    ),
                    duration: supportWorkMotion(context, 260),
                    curve: Curves.easeOutCubic,
                    builder: (_, focusValue, _) => CustomPaint(
                      painter: _IsoMonitoringScenePainter(
                        focusJourneys: focusValue,
                        hasAlert: hasAlert,
                        hasTracking: trackingCount > 0,
                        hasArchives: archiveCount > 0,
                      ),
                      child: Align(
                        alignment: Alignment.bottomRight,
                        child: Padding(
                          padding: const EdgeInsets.only(right: 10, bottom: 6),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(
                                CupertinoIcons.antenna_radiowaves_left_right,
                                size: 11,
                                color: SupportWorkColors.cyan,
                              ),
                              const SizedBox(width: 4),
                              Text(
                                mode == MonitoringWorkspaceMode.incidents
                                    ? 'LIVE RADAR'
                                    : 'R2 ARCHIVE 14D',
                                style: SupportWorkText.mono(
                                  fontSize: 9.5,
                                  fontWeight: FontWeight.w700,
                                  color: SupportWorkColors.cyan,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          );
        },
      ),
    );
  }
}

class _IsoMonitoringScenePainter extends CustomPainter {
  const _IsoMonitoringScenePainter({
    required this.focusJourneys,
    required this.hasAlert,
    required this.hasTracking,
    required this.hasArchives,
  });

  final double focusJourneys;
  final bool hasAlert;
  final bool hasTracking;
  final bool hasArchives;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width * 0.50, size.height * 0.62);
    final rx = math.min(size.width * 0.43, 108.0);
    final ry = rx * 0.36;

    // 1. Nền bệ kim cương isometric 3D.
    IsoDraw.slab(
      canvas,
      center: center,
      rx: rx,
      ry: ry,
      thickness: 8,
      color: hasAlert ? SupportWorkColors.error : SupportWorkColors.cyan,
      lit: hasAlert,
    );

    // 2. Các vòng radar isometric đồng tâm.
    for (final factor in const [0.76, 0.50, 0.26]) {
      IsoDraw.diamondOutline(
        canvas,
        center: center,
        rx: rx * factor,
        ry: ry * factor,
        color: SupportWorkColors.cyan.withValues(alpha: factor * 0.32),
        strokeWidth: 0.9,
      );
    }

    // 3. Vị trí 3 khối node: Tài xế (trái), Trạm giám sát (giữa), Kho R2 14 ngày (phải).
    final driverBase = center.translate(-rx * 0.52, -ry * 0.05);
    final hubBase = center.translate(0, -ry * 0.10);
    final archiveBase = center.translate(rx * 0.52, -ry * 0.02);

    // Đường nối truyền dữ liệu isometric giữa các node.
    final driverTone = hasAlert
        ? SupportWorkColors.error
        : hasTracking
        ? SupportWorkColors.warning
        : SupportWorkColors.success;
    final archiveTone = SupportWorkColors.cyan;

    _drawRouteLink(
      canvas,
      driverBase,
      hubBase,
      color: driverTone,
      active: focusJourneys < 0.5,
    );
    _drawRouteLink(
      canvas,
      hubBase,
      archiveBase,
      color: archiveTone,
      active: focusJourneys >= 0.5 || hasArchives,
    );

    // 4. Node Tài xế / GPS (bên trái) với vòng cảnh báo nếu có sự cố.
    if (hasAlert) {
      IsoDraw.diamondOutline(
        canvas,
        center: driverBase,
        rx: 20,
        ry: 8.5,
        color: SupportWorkColors.error.withValues(alpha: 0.72),
        strokeWidth: 1.5,
      );
    }
    IsoDraw.box(
      canvas,
      base: driverBase,
      rx: 12,
      ry: 5.5,
      height: hasAlert ? 22 : 16,
      color: driverTone,
      lit: hasAlert || focusJourneys < 0.5,
      windows: 1,
    );

    // 5. Trạm giám sát trung tâm (Core Tower + radar disc).
    IsoDraw.box(
      canvas,
      base: hubBase,
      rx: 15,
      ry: 7,
      height: 28,
      color: SupportWorkColors.cyan,
      lit: true,
      windows: 2,
    );
    IsoDraw.disc(
      canvas,
      center: hubBase.translate(0, -31),
      rx: 9,
      ry: 4,
      depth: 3,
      topColor: hasAlert ? SupportWorkColors.error : SupportWorkColors.cyan,
      sideColor: const Color(0xFF0A2444),
      rimColor: Colors.white.withValues(alpha: 0.75),
    );

    // 6. Khối lưu trữ hành trình R2 14 ngày (xếp lớp isometric bên phải).
    for (var i = 0; i < 3; i++) {
      IsoDraw.box(
        canvas,
        base: archiveBase.translate(0, -i * 6.5),
        rx: 11,
        ry: 5,
        height: 4.5,
        color: archiveTone,
        lit: focusJourneys >= 0.5 && i == 2,
      );
    }

    // 7. Hạt tín hiệu di chuyển dọc tuyến theo trạng thái chế độ hiện tại.
    final activePath = focusJourneys < 0.5
        ? [driverBase.translate(0, -4), hubBase.translate(0, -6)]
        : [hubBase.translate(0, -6), archiveBase.translate(0, -4)];
    final pulsePoint = IsoDraw.samplePolyline(
      activePath,
      focusJourneys < 0.5 ? 0.58 : 0.62,
    );
    canvas.drawCircle(
      pulsePoint,
      5.5,
      Paint()
        ..color = (focusJourneys < 0.5 ? driverTone : archiveTone).withValues(
          alpha: 0.28,
        ),
    );
    canvas.drawCircle(
      pulsePoint,
      2.6,
      Paint()..color = Colors.white,
    );
  }

  void _drawRouteLink(
    Canvas canvas,
    Offset start,
    Offset end, {
    required Color color,
    required bool active,
  }) {
    canvas.drawLine(
      start.translate(0, -4),
      end.translate(0, -6),
      Paint()
        ..color = color.withValues(alpha: active ? 0.8 : 0.32)
        ..strokeWidth = active ? 1.8 : 1.1
        ..strokeCap = StrokeCap.round,
    );
  }

  @override
  bool shouldRepaint(covariant _IsoMonitoringScenePainter oldDelegate) =>
      oldDelegate.focusJourneys != focusJourneys ||
      oldDelegate.hasAlert != hasAlert ||
      oldDelegate.hasTracking != hasTracking ||
      oldDelegate.hasArchives != hasArchives;
}
