import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:giaohang_design/giaohang_design.dart';
import 'package:latlong2/latlong.dart';

import '../../../support_reviews/twin/review_hud_theme.dart';
import '../../constants/admin_twin_strings.dart';
import '../../models/admin_section.dart';
import '../../models/admin_twin_snapshot.dart';
import 'admin_twin_panel.dart';

/// Bản đồ Digital Twin hiển thị phân bố đơn hàng, đội tài xế và hồ sơ CSKH.
/// Dùng tile nền tối Esri World Dark Gray (không cần API key, hỗ trợ CORS Web)
/// và `CircleLayer` dựng GPU 1 lượt thay cho hàng trăm Marker có BoxShadow.
class AdminTwinMapPanel extends StatefulWidget {
  const AdminTwinMapPanel({
    required this.snapshot,
    required this.onNavigate,
    this.tileProvider,
    super.key,
  });

  final AdminTwinSnapshot snapshot;
  final ValueChanged<AdminSection> onNavigate;
  final TileProvider? tileProvider;

  @override
  State<AdminTwinMapPanel> createState() => _AdminTwinMapPanelState();
}

class _AdminTwinMapPanelState extends State<AdminTwinMapPanel> {
  final _mapController = MapController();
  AdminTwinPointKind? _layer;
  AdminTwinPoint? _selected;
  bool _mapReady = false;

  List<AdminTwinPoint> get _filtered => _layer == null
      ? widget.snapshot.points
      : widget.snapshot.pointsOf(_layer!);

  List<AdminTwinPoint> get _validPoints => [
    for (final p in _filtered)
      if (p.lat.isFinite &&
          p.lng.isFinite &&
          p.lat.abs() <= 85 &&
          p.lng.abs() <= 180)
        p,
  ];

  Color _color(AdminTwinPoint point) => switch (point.kind) {
    AdminTwinPointKind.order =>
      point.flag ? ReviewHudColors.red : ReviewHudColors.cyan,
    AdminTwinPointKind.driver =>
      point.flag ? ReviewHudColors.amber : ReviewHudColors.emerald,
    AdminTwinPointKind.ticket =>
      point.flag ? ReviewHudColors.red : ReviewHudColors.violet,
  };

  String _kindName(AdminTwinPoint point) => switch (point.kind) {
    AdminTwinPointKind.order =>
      point.flag ? AdminTwinStrings.mapOrdersLate : AdminTwinStrings.mapOrders,
    AdminTwinPointKind.driver =>
      point.flag
          ? AdminTwinStrings.mapDriverBusy
          : AdminTwinStrings.mapDriverFree,
    AdminTwinPointKind.ticket => AdminTwinStrings.mapTickets,
  };

  AdminSection _sectionFor(AdminTwinPointKind kind) => switch (kind) {
    AdminTwinPointKind.order => AdminSection.orders,
    AdminTwinPointKind.driver => AdminSection.journeys,
    AdminTwinPointKind.ticket => AdminSection.monitoring,
  };

  void _fitPoints(List<AdminTwinPoint> points) {
    if (!_mapReady || points.isEmpty) return;
    if (points.length == 1) {
      _mapController.move(LatLng(points.first.lat, points.first.lng), 13);
      return;
    }
    _mapController.fitCamera(
      CameraFit.coordinates(
        coordinates: [for (final p in points) LatLng(p.lat, p.lng)],
        padding: const EdgeInsets.all(42),
        maxZoom: 14,
      ),
    );
  }

  void _zoomBy(double delta) {
    if (!_mapReady) return;
    final cam = _mapController.camera;
    final next = (cam.zoom + delta).clamp(4.0, 18.0);
    _mapController.move(cam.center, next);
  }

  void _selectLayer(AdminTwinPointKind? layer) {
    if (_layer == layer) return;
    setState(() {
      _layer = layer;
      _selected = null;
    });
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _fitPoints(_validPoints);
    });
  }

  void _handleTap(LatLng tapLatLng, List<AdminTwinPoint> points) {
    if (points.isEmpty) return;
    final zoom = _mapReady ? _mapController.camera.zoom : 10.0;
    // Bán kính chọn theo độ tỷ lệ nghịch với mức zoom (~24px trên màn hình).
    final thresholdDeg = 18.0 / math.pow(2, zoom);
    AdminTwinPoint? nearest;
    var bestDist = double.infinity;
    for (final p in points) {
      final dLat = p.lat - tapLatLng.latitude;
      final dLng = p.lng - tapLatLng.longitude;
      final d = math.sqrt(dLat * dLat + dLng * dLng);
      if (d < bestDist && d <= thresholdDeg) {
        bestDist = d;
        nearest = p;
      }
    }
    if (nearest != _selected) {
      setState(() => _selected = nearest);
    }
  }

  @override
  Widget build(BuildContext context) {
    final points = _validPoints;
    final selected = _selected;
    final circles = <CircleMarker>[
      // Vòng hào quang mềm phía sau (vẽ phẳng, không blur nên cực nhanh trên Web).
      for (final point in points)
        CircleMarker(
          point: LatLng(point.lat, point.lng),
          radius: point == selected ? 13 : (point.flag ? 9 : 7),
          color: _color(point).withValues(alpha: point == selected ? 0.36 : 0.2),
        ),
      // Lõi điểm sắc nét ở trên.
      for (final point in points)
        CircleMarker(
          point: LatLng(point.lat, point.lng),
          radius: point == selected ? 5.5 : (point.flag ? 4.5 : 3.5),
          color: _color(point),
          borderColor: point == selected
              ? Colors.white
              : ReviewHudColors.bgDeep,
          borderStrokeWidth: point == selected ? 2 : 1.2,
        ),
    ];

    final layerTabs = Wrap(
      spacing: 4,
      runSpacing: 4,
      children: [
        ReviewHudPillButton(
          label: 'Tất cả (${widget.snapshot.points.length})',
          selected: _layer == null,
          onTap: () => _selectLayer(null),
        ),
        ReviewHudPillButton(
          label:
              'Đơn (${widget.snapshot.pointsOf(AdminTwinPointKind.order).length})',
          selected: _layer == AdminTwinPointKind.order,
          onTap: () => _selectLayer(AdminTwinPointKind.order),
        ),
        ReviewHudPillButton(
          label:
              'Tài xế (${widget.snapshot.pointsOf(AdminTwinPointKind.driver).length})',
          selected: _layer == AdminTwinPointKind.driver,
          onTap: () => _selectLayer(AdminTwinPointKind.driver),
        ),
        ReviewHudPillButton(
          label:
              'CSKH (${widget.snapshot.pointsOf(AdminTwinPointKind.ticket).length})',
          selected: _layer == AdminTwinPointKind.ticket,
          onTap: () => _selectLayer(AdminTwinPointKind.ticket),
        ),
      ],
    );

    return RepaintBoundary(
      child: AdminTwinPanel(
        title: AdminTwinStrings.mapTitle,
        icon: Icons.public_rounded,
        trailing: Text(
          '${points.length} điểm',
          style: AppTextStyles.mono.copyWith(
            fontSize: 10.5,
            color: ReviewHudColors.cyan,
            fontWeight: FontWeight.w700,
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            layerTabs,
            const SizedBox(height: 10),
            ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: Container(
                height: 440,
                decoration: BoxDecoration(
                  color: ReviewHudColors.mapBg,
                  border: Border.all(color: ReviewHudColors.border),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: points.isEmpty
                    ? const Center(
                        child: AdminTwinNote(AdminTwinStrings.mapEmpty),
                      )
                    : Stack(
                        children: [
                          Positioned.fill(
                            child: FlutterMap(
                              mapController: _mapController,
                              options: MapOptions(
                                backgroundColor: ReviewHudColors.mapBg,
                                initialCenter: LatLng(
                                  points.first.lat,
                                  points.first.lng,
                                ),
                                initialZoom: 11,
                                minZoom: 4,
                                maxZoom: 18,
                                initialCameraFit: points.length > 1
                                    ? CameraFit.coordinates(
                                        coordinates: [
                                          for (final p in points)
                                            LatLng(p.lat, p.lng),
                                        ],
                                        padding: const EdgeInsets.all(42),
                                        maxZoom: 14,
                                      )
                                    : null,
                                onMapReady: () => _mapReady = true,
                                onTap: (_, latLng) =>
                                    _handleTap(latLng, points),
                              ),
                              children: [
                                TileLayer(
                                  tileProvider: widget.tileProvider,
                                  urlTemplate:
                                      'https://server.arcgisonline.com/ArcGIS/rest/services/Canvas/World_Dark_Gray_Base/MapServer/tile/{z}/{y}/{x}',
                                  fallbackUrl:
                                      'https://services.arcgisonline.com/ArcGIS/rest/services/Canvas/World_Dark_Gray_Base/MapServer/tile/{z}/{y}/{x}',
                                  userAgentPackageName:
                                      'com.datn.giaohang.operations',
                                  maxNativeZoom: 16,
                                  evictErrorTileStrategy:
                                      EvictErrorTileStrategy.dispose,
                                ),
                                if (widget.tileProvider == null)
                                  TileLayer(
                                    urlTemplate:
                                        'https://server.arcgisonline.com/ArcGIS/rest/services/Canvas/World_Dark_Gray_Reference/MapServer/tile/{z}/{y}/{x}',
                                    userAgentPackageName:
                                        'com.datn.giaohang.operations',
                                    maxNativeZoom: 16,
                                    evictErrorTileStrategy:
                                        EvictErrorTileStrategy.dispose,
                                  ),
                                CircleLayer(circles: circles),
                              ],
                            ),
                          ),
                          // Khung điều khiển zoom & căn giữa HUD góc trên phải.
                          Positioned(
                            top: 10,
                            right: 10,
                            child: Column(
                              children: [
                                _MapHudButton(
                                  icon: Icons.add_rounded,
                                  tooltip: 'Phóng to',
                                  onTap: () => _zoomBy(1.2),
                                ),
                                const SizedBox(height: 4),
                                _MapHudButton(
                                  icon: Icons.remove_rounded,
                                  tooltip: 'Thu nhỏ',
                                  onTap: () => _zoomBy(-1.2),
                                ),
                                const SizedBox(height: 6),
                                _MapHudButton(
                                  icon: Icons.fit_screen_rounded,
                                  tooltip: 'Xem toàn bộ điểm',
                                  onTap: () => _fitPoints(points),
                                ),
                              ],
                            ),
                          ),
                          // Thẻ xem nhanh khi bấm vào một điểm trên bản đồ.
                          if (selected != null)
                            Positioned(
                              left: 10,
                              right: 54,
                              bottom: 10,
                              child: _SelectedPointBanner(
                                point: selected,
                                color: _color(selected),
                                kindName: _kindName(selected),
                                onOpen: () => widget.onNavigate(
                                  _sectionFor(selected.kind),
                                ),
                                onClose: () => setState(() => _selected = null),
                              ),
                            ),
                        ],
                      ),
              ),
            ),
            const SizedBox(height: 10),
            const Wrap(
              spacing: 14,
              runSpacing: 6,
              children: [
                AdminTwinLegendDot(
                  color: ReviewHudColors.cyan,
                  label: AdminTwinStrings.mapOrders,
                ),
                AdminTwinLegendDot(
                  color: ReviewHudColors.red,
                  label: AdminTwinStrings.mapOrdersLate,
                ),
                AdminTwinLegendDot(
                  color: ReviewHudColors.amber,
                  label: AdminTwinStrings.mapDriverBusy,
                ),
                AdminTwinLegendDot(
                  color: ReviewHudColors.emerald,
                  label: AdminTwinStrings.mapDriverFree,
                ),
                AdminTwinLegendDot(
                  color: ReviewHudColors.violet,
                  label: AdminTwinStrings.mapTickets,
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _MapHudButton extends StatelessWidget {
  const _MapHudButton({
    required this.icon,
    required this.tooltip,
    required this.onTap,
  });
  final IconData icon;
  final String tooltip;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Tooltip(
    message: tooltip,
    child: Material(
      color: const Color(0xE6061328),
      borderRadius: BorderRadius.circular(6),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        hoverColor: ReviewHudColors.cyan.withValues(alpha: 0.14),
        child: Container(
          width: 30,
          height: 30,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(6),
            border: Border.all(color: ReviewHudColors.border),
          ),
          child: Icon(icon, size: 16, color: ReviewHudColors.text),
        ),
      ),
    ),
  );
}

class _SelectedPointBanner extends StatelessWidget {
  const _SelectedPointBanner({
    required this.point,
    required this.color,
    required this.kindName,
    required this.onOpen,
    required this.onClose,
  });
  final AdminTwinPoint point;
  final Color color;
  final String kindName;
  final VoidCallback onOpen;
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
    decoration: BoxDecoration(
      color: const Color(0xF0051126),
      borderRadius: BorderRadius.circular(8),
      border: Border.all(color: color.withValues(alpha: 0.65)),
    ),
    child: Row(
      children: [
        Container(
          width: 8,
          height: 8,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                point.code ?? kindName,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppTextStyles.mono.copyWith(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w700,
                  color: Colors.white,
                ),
              ),
              Text(
                '$kindName${point.status != null ? ' · ${AdminTwinStrings.statusLabel(point.status!)}' : ''}',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppTextStyles.bodySmall.copyWith(
                  fontSize: 10.5,
                  color: ReviewHudColors.textSecondary,
                ),
              ),
            ],
          ),
        ),
        TextButton(
          onPressed: onOpen,
          style: TextButton.styleFrom(
            foregroundColor: color,
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
            minimumSize: Size.zero,
            tapTargetSize: MaterialTapTargetSize.shrinkWrap,
          ),
          child: const Text(AdminTwinStrings.open),
        ),
        IconButton(
          onPressed: onClose,
          icon: const Icon(Icons.close_rounded, size: 15),
          color: ReviewHudColors.textMuted,
          padding: EdgeInsets.zero,
          constraints: const BoxConstraints(minWidth: 26, minHeight: 26),
        ),
      ],
    ),
  );
}
