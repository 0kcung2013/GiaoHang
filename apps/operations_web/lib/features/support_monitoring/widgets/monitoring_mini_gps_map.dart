import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:giaohang_domain/giaohang_domain.dart';
import 'package:latlong2/latlong.dart';

import '../../support/widgets/support_work_theme.dart';
import '../../support_orders/utils/support_order_ui.dart';
import 'journey_map_tiles.dart';

/// Bản đồ tối thu nhỏ + dòng "GPS cuối" cho cột GPS và đối soát trong chế độ Sự cố giám sát.
/// Chỉ dùng dữ liệu thật đang có trên `RiskOrderSummary`; nếu thiếu tọa độ hiển thị trạng thái rỗng.
class MonitoringMiniGpsMap extends StatelessWidget {
  const MonitoringMiniGpsMap({
    required this.order,
    this.tileProvider,
    this.now,
    this.onOpenJourneyReplay,
    super.key,
  });

  final RiskOrderSummary order;
  final TileProvider? tileProvider;
  final DateTime? now;
  final VoidCallback? onOpenJourneyReplay;

  static const _gpsLossThreshold = Duration(minutes: 10);

  LatLng? _validPoint(double? lat, double? lng) {
    if (lat == null || lng == null || !lat.isFinite || !lng.isFinite) {
      return null;
    }
    if (lat.abs() > 85 || lng.abs() > 180) return null;
    return LatLng(lat, lng);
  }

  @override
  Widget build(BuildContext context) {
    final monitoring = order.driverMonitoring;
    final pickup = _validPoint(order.pickupLat, order.pickupLng);
    final drop = _validPoint(order.deliveryLat, order.deliveryLng);
    final driver = _validPoint(monitoring?.lastLat, monitoring?.lastLng);
    final points = [?pickup, ?drop, ?driver];

    final lastGpsAt = monitoring?.lastReceivedAt ?? monitoring?.lastCapturedAt;
    final current = (now ?? DateTime.now()).toUtc();
    final elapsed = lastGpsAt == null
        ? null
        : current.difference(lastGpsAt.toUtc());
    final gpsOverdue =
        monitoring?.incidentReason == 'gps_lost' ||
        (elapsed != null && elapsed >= _gpsLossThreshold);

    return Container(
      decoration: BoxDecoration(
        color: SupportWorkColors.bgPage,
        borderRadius: SupportWorkRadius.controlBorder,
        border: Border.all(
          color: gpsOverdue
              ? SupportWorkColors.errorBorder
              : SupportWorkColors.border,
        ),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(
            height: 172,
            child: points.isEmpty
                ? Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(
                          CupertinoIcons.location_slash,
                          size: 20,
                          color: SupportWorkColors.cyan,
                        ),
                        const SizedBox(height: 6),
                        Text(
                          'Chưa có tọa độ GPS',
                          style: SupportWorkText.sans(
                            fontSize: 12,
                            color: SupportWorkColors.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  )
                : FlutterMap(
                    key: ValueKey(
                      'mini-gps-${order.id}-${driver?.latitude}-${driver?.longitude}',
                    ),
                    options: MapOptions(
                      backgroundColor: SupportWorkColors.bgPage,
                      initialCenter: driver ?? points.first,
                      initialZoom: 14,
                      initialCameraFit: points.length > 1
                          ? CameraFit.coordinates(
                              coordinates: points,
                              padding: const EdgeInsets.all(28),
                              maxZoom: 16,
                            )
                          : null,
                      interactionOptions: const InteractionOptions(
                        flags: InteractiveFlag.pinchZoom | InteractiveFlag.drag,
                      ),
                    ),
                    children: [
                      JourneyMapTiles(tileProvider: tileProvider),
                      MarkerLayer(
                        markers: [
                          if (pickup != null)
                            _marker(
                              pickup,
                              icon: CupertinoIcons.cube_box_fill,
                              color: SupportWorkColors.cyan,
                              tooltip: 'Điểm lấy hàng',
                            ),
                          if (drop != null)
                            _marker(
                              drop,
                              icon: CupertinoIcons.flag_fill,
                              color: SupportWorkColors.cyan,
                              tooltip: 'Điểm giao hàng',
                            ),
                          if (driver != null)
                            _marker(
                              driver,
                              icon: CupertinoIcons.location_fill,
                              color: gpsOverdue
                                  ? SupportWorkColors.error
                                  : SupportWorkColors.success,
                              tooltip: 'GPS gần nhất của tài xế',
                            ),
                        ],
                      ),
                    ],
                  ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
            decoration: const BoxDecoration(
              color: SupportWorkColors.panel,
              border: Border(top: BorderSide(color: SupportWorkColors.border)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Icon(
                      CupertinoIcons.location_north,
                      size: 13.5,
                      color: gpsOverdue
                          ? SupportWorkColors.error
                          : SupportWorkColors.cyan,
                    ),
                    const SizedBox(width: 6),
                    Text(
                      'GPS cuối',
                      style: SupportWorkText.sans(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: SupportWorkColors.textSecondary,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        lastGpsAt == null
                            ? 'Chưa có mẫu GPS'
                            : '${SupportOrderUi.formatDateTime(lastGpsAt.toLocal())}${elapsed != null && elapsed.inMinutes >= 1 ? ' · ${_shortAgo(elapsed)}' : ''}',
                        textAlign: TextAlign.right,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: SupportWorkText.mono(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w600,
                          color: gpsOverdue
                              ? SupportWorkColors.error
                              : lastGpsAt == null
                              ? SupportWorkColors.textMuted
                              : SupportWorkColors.text,
                        ),
                      ),
                    ),
                  ],
                ),
                if (onOpenJourneyReplay != null) ...[
                  const SizedBox(height: 8),
                  OutlinedButton.icon(
                    key: const Key('monitoring-open-journey-replay'),
                    onPressed: onOpenJourneyReplay,
                    style: OutlinedButton.styleFrom(
                      foregroundColor: SupportWorkColors.cyan,
                      backgroundColor: SupportWorkColors.cyanSoft,
                      side: const BorderSide(color: SupportWorkColors.cyanBorder),
                      minimumSize: const Size(double.infinity, 32),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 4,
                      ),
                      shape: const RoundedRectangleBorder(
                        borderRadius: SupportWorkRadius.controlBorder,
                      ),
                      textStyle: SupportWorkText.sans(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    icon: const Icon(
                      CupertinoIcons.play_circle_fill,
                      size: 14,
                    ),
                    label: const Text('Phát lại hành trình GPS 14 ngày'),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  Marker _marker(
    LatLng point, {
    required IconData icon,
    required Color color,
    required String tooltip,
  }) => Marker(
    point: point,
    width: 30,
    height: 30,
    child: Tooltip(
      message: tooltip,
      child: Container(
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: SupportWorkColors.panel,
          shape: BoxShape.circle,
          border: Border.all(color: color, width: 2),
          boxShadow: [
            BoxShadow(color: color.withValues(alpha: 0.3), blurRadius: 6),
          ],
        ),
        child: Icon(icon, size: 13.5, color: color),
      ),
    ),
  );

  static String _shortAgo(Duration d) {
    if (d.inMinutes < 60) return '${d.inMinutes}p trước';
    if (d.inHours < 24) return '${d.inHours}g trước';
    return '${d.inDays}n trước';
  }
}
