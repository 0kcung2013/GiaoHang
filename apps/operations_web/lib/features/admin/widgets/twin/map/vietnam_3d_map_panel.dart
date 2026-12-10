import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:giaohang_design/giaohang_design.dart';

import '../../../../support_reviews/twin/review_hud_theme.dart';
import '../../../constants/admin_twin_strings.dart';
import '../../../models/admin_section.dart';
import '../../../models/admin_twin_snapshot.dart';
import '../../../models/vietnam_province_models.dart';
import '../admin_twin_panel.dart';
import 'admin_weather_layer.dart';
import 'vietnam_3d_map_painter.dart';
import 'vietnam_province_card.dart';
import 'vietnam_province_extent.dart';
import 'vietnam_provinces_geo.dart';

/// Bản đồ 3D tương tác 34 tỉnh/thành phố Việt Nam theo phong cách Big-Screen Command Center.
/// - Không chạy vòng lặp Animation 60fps nền khi đứng yên (tránh giật lag Web & tránh lỗi render frame).
/// - Dùng ValueNotifier cho tooltip rê chuột & PathCache để chỉ repaint khi đổi tỉnh.
class Vietnam3DMapPanel extends StatefulWidget {
  const Vietnam3DMapPanel({
    required this.snapshot,
    required this.statsByCode,
    required this.selectedProvinceCode,
    required this.onSelectProvince,
    required this.onNavigate,
    this.isolateProvince = false,
    this.height = 510,
    super.key,
  });

  final AdminTwinSnapshot snapshot;
  final Map<String, VietnamProvinceStats> statsByCode;
  final String? selectedProvinceCode;
  final ValueChanged<String?> onSelectProvince;
  final ValueChanged<AdminSection> onNavigate;
  final double height;
  final bool isolateProvince;

  @override
  State<Vietnam3DMapPanel> createState() => _Vietnam3DMapPanelState();
}

class _Vietnam3DMapPanelState extends State<Vietnam3DMapPanel>
    with SingleTickerProviderStateMixin {
  final _pathCache = VietnamMapPathCache();
  static const _weatherStorageKey = 'admin-weather-map-layer';
  bool? _weatherOverride;
  bool get _showWeather =>
      _weatherOverride ??
      (PageStorage.maybeOf(
            context,
          )?.readState(context, identifier: _weatherStorageKey) ==
          true);

  void _toggleWeather() {
    final enabled = !_showWeather;
    setState(() => _weatherOverride = enabled);
    PageStorage.maybeOf(
      context,
    )?.writeState(context, enabled, identifier: _weatherStorageKey);
  }

  final _hover = ValueNotifier<({String code, Offset position})?>(null);

  late final AnimationController _transition = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 420),
    value: 1.0,
  );
  ({double cLng, double cLat, double sLng, double sLat}) _fromCamera =
      VietnamMapProjection.nationwideCamera();
  double _fromNeighborAlpha = 0.0;

  double _zoomMultiplier = 1.0;
  bool _fullExtent = false;
  AdminTwinPointKind? _layer;
  AdminTwinPoint? _selectedPoint;

  ({double cLng, double cLat, double sLng, double sLat}) _targetCameraFor(
    String? code, {
    required bool isolate,
    required bool fullExtent,
  }) {
    final geo = VietnamProvinceSpatialIndex.byCode[code];
    if (geo == null) return VietnamMapProjection.nationwideCamera();
    return VietnamMapProjection.provinceCamera(
      geo,
      bounds: isolate && !fullExtent
          ? VietnamProvinceExtent.forProvince(geo).main
          : null,
    );
  }

  @override
  void initState() {
    super.initState();
    if (widget.isolateProvince && widget.selectedProvinceCode != null) {
      _fromCamera = VietnamMapProjection.nationwideCamera();
      _fromNeighborAlpha = 0.85;
      _transition.forward(from: 0.0);
    }
  }

  @override
  void didUpdateWidget(covariant Vietnam3DMapPanel oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.selectedProvinceCode != widget.selectedProvinceCode ||
        oldWidget.isolateProvince != widget.isolateProvince) {
      _fromCamera = _currentCamera();
      _fromNeighborAlpha = oldWidget.isolateProvince ? 0.0 : 0.85;
      _zoomMultiplier = 1.0;
      _fullExtent = false;
      _selectedPoint = null;
      _hover.value = null;
      _transition.forward(from: 0.0);
    }
  }

  @override
  void dispose() {
    _transition.dispose();
    _hover.dispose();
    super.dispose();
  }

  ({double cLng, double cLat, double sLng, double sLat}) _currentCamera() {
    final target = _targetCameraFor(
      widget.selectedProvinceCode,
      isolate: widget.isolateProvince,
      fullExtent: _fullExtent,
    );
    final raw = _transition.value;
    if (raw >= 0.999) return target;
    final t = Curves.easeOutCubic.transform(raw);
    return (
      cLng: _fromCamera.cLng + (target.cLng - _fromCamera.cLng) * t,
      cLat: _fromCamera.cLat + (target.cLat - _fromCamera.cLat) * t,
      sLng: _fromCamera.sLng + (target.sLng - _fromCamera.sLng) * t,
      sLat: _fromCamera.sLat + (target.sLat - _fromCamera.sLat) * t,
    );
  }

  VietnamMapProjection _projectionFor(Size size) {
    final camera = _currentCamera();
    return VietnamMapProjection(
      size: size,
      centerLng: camera.cLng,
      centerLat: camera.cLat,
      spanLng: camera.sLng / _zoomMultiplier,
      spanLat: camera.sLat / _zoomMultiplier,
    );
  }

  void _handleHover(Offset localPosition, VietnamMapProjection projection) {
    if (widget.isolateProvince) return;
    final (lng, lat) = projection.unproject(localPosition);
    final current = _hover.value;
    final currentProvince = VietnamProvinceSpatialIndex.byCode[current?.code];
    if (currentProvince != null &&
        VietnamProvinceSpatialIndex.contains(currentProvince, lng, lat)) {
      return;
    }

    final code = VietnamProvinceSpatialIndex.findProvinceAt(
      lng,
      lat,
      coastalFallback: false,
    )?.code;
    if (code == current?.code) return;
    _hover.value = code == null ? null : (code: code, position: localPosition);
  }

  void _handleTap(Offset localPos, Size size) {
    final proj = _projectionFor(size);
    final selectedCode = widget.selectedProvinceCode;

    if (selectedCode != null) {
      final stats = widget.statsByCode[selectedCode];
      if (stats != null) {
        AdminTwinPoint? nearest;
        var bestDist = 18.0;
        for (final pt in stats.pointsOf(_layer)) {
          final p = proj.project(pt.lng, pt.lat);
          final d = (p - localPos).distance;
          if (d < bestDist) {
            bestDist = d;
            nearest = pt;
          }
        }
        if (nearest != null) {
          setState(() => _selectedPoint = nearest);
          return;
        }
      }
    }
    if (widget.isolateProvince) return;

    final (lng, lat) = proj.unproject(localPos);
    final hit = VietnamProvinceSpatialIndex.findProvinceAt(
      lng,
      lat,
      coastalFallback: false,
    );
    if (hit != null) {
      if (hit.code != selectedCode) {
        widget.onSelectProvince(hit.code);
      }
      return;
    }

    if (selectedCode == null) {
      for (final arch in vietnamArchipelagos) {
        final anchor = proj.project(arch.lng, arch.lat);
        final clamped = Offset(
          anchor.dx.clamp(68.0, size.width - 62.0),
          anchor.dy.clamp(42.0, size.height - 32.0),
        );
        if ((localPos - clamped).distance <= 44) {
          widget.onSelectProvince(arch.adminOf == 'Đà Nẵng' ? '48' : '56');
          return;
        }
      }
    } else {
      widget.onSelectProvince(null);
    }
  }

  void _zoomBy(double factor) {
    _hover.value = null;
    setState(() {
      _zoomMultiplier = (_zoomMultiplier * factor).clamp(0.75, 2.8);
    });
  }

  Widget _mapSurface(Size size, bool isWide) {
    final selectedCode = widget.selectedProvinceCode;
    return AnimatedBuilder(
      animation: _transition,
      builder: (context, _) {
        final projection = _projectionFor(size);
        final raw = _transition.value;
        final eased = Curves.easeOutCubic.transform(raw);
        final neighborAlpha = widget.isolateProvince
            ? (_fromNeighborAlpha * (1.0 - (eased * 1.25).clamp(0.0, 1.0)))
            : 1.0;
        final focusProgress = selectedCode == null ? 1.0 : eased;

        return Focus(
          autofocus: false,
          onKeyEvent: (_, event) {
            if (event is KeyDownEvent &&
                event.logicalKey == LogicalKeyboardKey.escape &&
                selectedCode != null) {
              widget.onSelectProvince(null);
              return KeyEventResult.handled;
            }
            return KeyEventResult.ignored;
          },
          child: ValueListenableBuilder(
            valueListenable: _hover,
            builder: (context, hover, child) => MouseRegion(
              cursor: hover == null
                  ? SystemMouseCursors.basic
                  : SystemMouseCursors.click,
              onHover: (event) => _handleHover(event.localPosition, projection),
              onExit: (_) => _hover.value = null,
              child: child,
            ),
            child: GestureDetector(
              key: const ValueKey('vietnam-3d-map-canvas'),
              behavior: HitTestBehavior.opaque,
              onTapUp: (event) => _handleTap(event.localPosition, size),
              child: Stack(
                fit: StackFit.expand,
                children: [
                  RepaintBoundary(
                    child: CustomPaint(
                      painter: Vietnam3DMapPainter(
                        statsByCode: widget.statsByCode,
                        projection: projection,
                        pathCache: _pathCache,
                        selectedCode: selectedCode,
                        isolateProvince: widget.isolateProvince,
                        neighborAlpha: neighborAlpha,
                        focusProgress: focusProgress,
                        layerFilter: _layer,
                        selectedPoint: _selectedPoint,
                        isWide: isWide,
                      ),
                    ),
                  ),
                  if (!widget.isolateProvince)
                    IgnorePointer(
                      child: RepaintBoundary(
                        child: CustomPaint(
                          painter: VietnamMapHoverPainter(
                            projection: projection,
                            pathCache: _pathCache,
                            selectedCode: selectedCode,
                            hover: _hover,
                          ),
                        ),
                      ),
                    ),
                  if (_showWeather)
                    AdminWeatherLayer(
                      project: projection.project,
                      provinceCode: selectedCode,
                    ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final activeProvinces = VietnamProvinceSpatialIndex.activeSorted(
      widget.statsByCode,
    );
    final selectedCode = widget.selectedProvinceCode;
    final selectedStats = selectedCode == null
        ? null
        : widget.statsByCode[selectedCode];
    final detached = widget.isolateProvince && selectedStats != null
        ? VietnamProvinceExtent.forProvince(selectedStats.geo).detached
        : null;

    return RepaintBoundary(
      child: LayoutBuilder(
        builder: (context, constraints) {
          final isWide = constraints.maxWidth >= 560;
          final showSideCard =
              !widget.isolateProvince &&
              selectedStats != null &&
              constraints.maxWidth >= 540;
          final mapHeight = math.max(360.0, widget.height);

          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Wrap(
                spacing: 8,
                runSpacing: 6,
                crossAxisAlignment: WrapCrossAlignment.center,
                alignment: WrapAlignment.spaceBetween,
                children: [
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(
                        Icons.public_rounded,
                        size: 15,
                        color: ReviewHudColors.cyan,
                      ),
                      const SizedBox(width: 6),
                      Text(
                        AdminTwinStrings.mapTitle,
                        style: AppTextStyles.mono.copyWith(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          letterSpacing: 0.9,
                          color: ReviewHudColors.text,
                        ),
                      ),
                    ],
                  ),
                  Wrap(
                    spacing: 4,
                    runSpacing: 4,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      _ProvinceDropdownPicker(
                        statsByCode: widget.statsByCode,
                        selectedCode: selectedCode,
                        onSelected: widget.onSelectProvince,
                      ),
                      ReviewHudPillButton(
                        label: 'Tất cả',
                        selected: _layer == null,
                        onTap: () => setState(() => _layer = null),
                      ),
                      ReviewHudPillButton(
                        label: 'Đơn',
                        selected: _layer == AdminTwinPointKind.order,
                        onTap: () =>
                            setState(() => _layer = AdminTwinPointKind.order),
                      ),
                      ReviewHudPillButton(
                        label: 'Tài xế',
                        selected: _layer == AdminTwinPointKind.driver,
                        onTap: () =>
                            setState(() => _layer = AdminTwinPointKind.driver),
                      ),
                      ReviewHudPillButton(
                        label: 'CSKH',
                        selected: _layer == AdminTwinPointKind.ticket,
                        onTap: () =>
                            setState(() => _layer = AdminTwinPointKind.ticket),
                      ),
                      ReviewHudPillButton(
                        label: 'Thời tiết',
                        selected: _showWeather,
                        onTap: _toggleWeather,
                      ),
                    ],
                  ),
                ],
              ),
              const SizedBox(height: 8),

              SizedBox(
                height: mapHeight,
                child: LayoutBuilder(
                  builder: (context, mapBox) {
                    final mapSize = Size(mapBox.maxWidth, mapBox.maxHeight);
                    return ClipRRect(
                      borderRadius: BorderRadius.circular(8),
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          gradient: const RadialGradient(
                            center: Alignment(0, 0),
                            radius: 0.95,
                            colors: [Color(0xFF071A36), Color(0xFF030B19)],
                          ),
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(
                            color: ReviewHudColors.cyan.withValues(alpha: 0.34),
                          ),
                        ),
                        child: Stack(
                          children: [
                            Positioned.fill(
                              child: _mapSurface(mapSize, isWide),
                            ),
                            if (widget.isolateProvince &&
                                selectedStats != null &&
                                isWide)
                              Positioned(
                                left: 10,
                                bottom: 10,
                                child: VietnamNationwideMiniInset(
                                  selectedCode: selectedStats.geo.code,
                                  onTap: () => widget.onSelectProvince(null),
                                ),
                              ),
                            if (detached != null)
                              Positioned(
                                right: 10,
                                bottom: 10,
                                child: VietnamProvinceMapInset(
                                  detached: detached,
                                  fullExtent: _fullExtent,
                                  onToggle: () {
                                    _fromCamera = _currentCamera();
                                    _fromNeighborAlpha = 0.0;
                                    setState(() {
                                      _fullExtent = !_fullExtent;
                                      _zoomMultiplier = 1.0;
                                    });
                                    _transition.forward(from: 0.0);
                                  },
                                ),
                              ),
                            if (widget.isolateProvince &&
                                _selectedPoint != null)
                              Positioned(
                                left: isWide ? 98 : 10,
                                bottom: 10,
                                right: detached != null ? 104 : 10,
                                child: Align(
                                  alignment: Alignment.bottomLeft,
                                  child: ConstrainedBox(
                                    constraints: const BoxConstraints(
                                      maxWidth: 320,
                                    ),
                                    child: _IsolatedPointCallout(
                                      point: _selectedPoint!,
                                      onClear: () =>
                                          setState(() => _selectedPoint = null),
                                      onOpen: () => widget.onNavigate(
                                        switch (_selectedPoint!.kind) {
                                          AdminTwinPointKind.order =>
                                            AdminSection.orders,
                                          AdminTwinPointKind.driver =>
                                            AdminSection.journeys,
                                          AdminTwinPointKind.ticket =>
                                            AdminSection.monitoring,
                                        },
                                      ),
                                    ),
                                  ),
                                ),
                              ),

                            Positioned(
                              top: 10,
                              left: 10,
                              child: IgnorePointer(
                                child: Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 9,
                                    vertical: 5,
                                  ),
                                  decoration: BoxDecoration(
                                    color: const Color(0xDC041126),
                                    borderRadius: BorderRadius.circular(5),
                                    border: Border.all(
                                      color: ReviewHudColors.border,
                                    ),
                                  ),
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Container(
                                        width: 6,
                                        height: 6,
                                        decoration: BoxDecoration(
                                          color: selectedStats != null
                                              ? const Color(0xFFFFC13B)
                                              : ReviewHudColors.cyan,
                                          shape: BoxShape.circle,
                                        ),
                                      ),
                                      const SizedBox(width: 6),
                                      Text(
                                        selectedStats != null
                                            ? 'TỈNH ĐANG CHỌN: ${selectedStats.geo.name.toUpperCase()}'
                                            : 'BẤM VÀO TỈNH BẤT KỲ ĐỂ XEM CHI TIẾT (34 TỈNH/THÀNH)',
                                        style: AppTextStyles.mono.copyWith(
                                          fontSize: 9.5,
                                          fontWeight: FontWeight.w700,
                                          letterSpacing: 0.6,
                                          color: selectedStats != null
                                              ? const Color(0xFFFFE598)
                                              : ReviewHudColors.textSecondary,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ),

                            Positioned(
                              top: 10,
                              right: 10,
                              child: Column(
                                children: [
                                  _HudIconBtn(
                                    icon: Icons.add_rounded,
                                    tooltip: 'Phóng to',
                                    onTap: () => _zoomBy(1.25),
                                  ),
                                  const SizedBox(height: 4),
                                  _HudIconBtn(
                                    icon: Icons.remove_rounded,
                                    tooltip: 'Thu nhỏ',
                                    onTap: () => _zoomBy(0.8),
                                  ),
                                  const SizedBox(height: 6),
                                  _HudIconBtn(
                                    icon: Icons.fit_screen_rounded,
                                    tooltip: 'Xem toàn Việt Nam',
                                    onTap: () {
                                      setState(() => _zoomMultiplier = 1.0);
                                      widget.onSelectProvince(null);
                                    },
                                  ),
                                ],
                              ),
                            ),

                            // Tooltip nổi cập nhật độc lập qua ValueListenableBuilder (không rebuild bản đồ).
                            ValueListenableBuilder(
                              valueListenable: _hover,
                              builder: (context, hover, _) {
                                if (hover == null ||
                                    hover.code == selectedCode) {
                                  return const SizedBox.shrink();
                                }
                                final stats = widget.statsByCode[hover.code];
                                if (stats == null) {
                                  return const SizedBox.shrink();
                                }
                                return _HoverProvinceTooltip(
                                  stats: stats,
                                  position: hover.position,
                                  bounds: mapSize,
                                );
                              },
                            ),

                            if (showSideCard)
                              Positioned(
                                right: 12,
                                bottom: 12,
                                top: 52,
                                width: math.min(264.0, mapSize.width * 0.44),
                                child: Align(
                                  alignment: Alignment.bottomRight,
                                  child: SingleChildScrollView(
                                    child: VietnamProvinceTelemetryCard(
                                      stats: selectedStats,
                                      selectedPoint: _selectedPoint,
                                      activeProvinces: activeProvinces,
                                      onClose: () =>
                                          widget.onSelectProvince(null),
                                      onSelectProvince: widget.onSelectProvince,
                                      onSelectPoint: (p) =>
                                          setState(() => _selectedPoint = p),
                                      onNavigate: widget.onNavigate,
                                    ),
                                  ),
                                ),
                              ),

                            if (selectedStats == null &&
                                activeProvinces.isNotEmpty)
                              Positioned(
                                left: 10,
                                bottom: 10,
                                right: 10,
                                child: Wrap(
                                  spacing: 5,
                                  runSpacing: 4,
                                  crossAxisAlignment: WrapCrossAlignment.center,
                                  children: [
                                    Text(
                                      'ĐIỂM NÓNG:',
                                      style: AppTextStyles.mono.copyWith(
                                        fontSize: 9,
                                        color: ReviewHudColors.textMuted,
                                      ),
                                    ),
                                    for (final p in activeProvinces.take(5))
                                      InkWell(
                                        key: ValueKey(
                                          'vietnam-hotspot-${p.geo.code}',
                                        ),
                                        onTap: () =>
                                            widget.onSelectProvince(p.geo.code),
                                        borderRadius: BorderRadius.circular(4),
                                        child: Container(
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 7,
                                            vertical: 3,
                                          ),
                                          decoration: BoxDecoration(
                                            color: const Color(0xE0061B36),
                                            borderRadius: BorderRadius.circular(
                                              4,
                                            ),
                                            border: Border.all(
                                              color: p.hasAlert
                                                  ? ReviewHudColors.red
                                                        .withValues(alpha: 0.65)
                                                  : const Color(0x88FFC13B),
                                            ),
                                          ),
                                          child: Text(
                                            '${p.geo.name} · ${p.totalActivity}',
                                            style: AppTextStyles.mono.copyWith(
                                              fontSize: 9.5,
                                              fontWeight: FontWeight.w700,
                                              color: p.hasAlert
                                                  ? const Color(0xFFFF9AAD)
                                                  : const Color(0xFFFFE598),
                                            ),
                                          ),
                                        ),
                                      ),
                                  ],
                                ),
                              ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
              ),

              if (selectedStats != null &&
                  !showSideCard &&
                  !widget.isolateProvince) ...[
                const SizedBox(height: 10),
                VietnamProvinceTelemetryCard(
                  stats: selectedStats,
                  selectedPoint: _selectedPoint,
                  activeProvinces: activeProvinces,
                  onClose: () => widget.onSelectProvince(null),
                  onSelectProvince: widget.onSelectProvince,
                  onSelectPoint: (p) => setState(() => _selectedPoint = p),
                  onNavigate: widget.onNavigate,
                ),
              ],

              const SizedBox(height: 8),
              const Wrap(
                spacing: 12,
                runSpacing: 4,
                children: [
                  AdminTwinLegendDot(
                    color: Color(0xFFFFC13B),
                    label: 'Tỉnh / đầu mối',
                  ),
                  AdminTwinLegendDot(
                    color: ReviewHudColors.cyan,
                    label: AdminTwinStrings.mapOrders,
                  ),
                  AdminTwinLegendDot(
                    color: ReviewHudColors.red,
                    label: AdminTwinStrings.mapOrdersLate,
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
          );
        },
      ),
    );
  }
}

class _ProvinceDropdownPicker extends StatelessWidget {
  const _ProvinceDropdownPicker({
    required this.statsByCode,
    required this.selectedCode,
    required this.onSelected,
  });

  final Map<String, VietnamProvinceStats> statsByCode;
  final String? selectedCode;
  final ValueChanged<String?> onSelected;

  @override
  Widget build(BuildContext context) {
    final sorted = statsByCode.values.toList()
      ..sort((a, b) {
        final act = b.totalActivity.compareTo(a.totalActivity);
        return act != 0 ? act : a.geo.name.compareTo(b.geo.name);
      });
    final currentLabel = selectedCode == null
        ? 'Toàn quốc (34)'
        : statsByCode[selectedCode]?.geo.name ?? 'Toàn quốc';

    return PopupMenuButton<String>(
      key: const ValueKey('vietnam-province-picker'),
      tooltip: 'Chọn tỉnh / thành phố',
      color: const Color(0xF506152C),
      constraints: const BoxConstraints(maxHeight: 360, minWidth: 210),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(8),
        side: const BorderSide(color: ReviewHudColors.borderStrong),
      ),
      onSelected: (code) => onSelected(code == 'ALL' ? null : code),
      itemBuilder: (_) => [
        PopupMenuItem<String>(
          value: 'ALL',
          height: 34,
          child: Row(
            children: [
              const Icon(
                Icons.public_rounded,
                size: 14,
                color: ReviewHudColors.cyan,
              ),
              const SizedBox(width: 8),
              Text(
                'Toàn quốc (34 tỉnh/thành)',
                style: AppTextStyles.labelSmall.copyWith(
                  color: selectedCode == null
                      ? ReviewHudColors.cyan
                      : ReviewHudColors.text,
                ),
              ),
            ],
          ),
        ),
        const PopupMenuDivider(height: 6),
        for (final item in sorted)
          PopupMenuItem<String>(
            value: item.geo.code,
            height: 32,
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    item.geo.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTextStyles.bodySmall.copyWith(
                      fontSize: 12,
                      fontWeight: item.geo.code == selectedCode
                          ? FontWeight.w700
                          : FontWeight.w500,
                      color: item.geo.code == selectedCode
                          ? ReviewHudColors.cyan
                          : ReviewHudColors.text,
                    ),
                  ),
                ),
                if (item.totalActivity > 0)
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 6,
                      vertical: 1.5,
                    ),
                    decoration: BoxDecoration(
                      color: ReviewHudColors.cyan.withValues(alpha: 0.16),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Text(
                      '${item.totalActivity}',
                      style: AppTextStyles.mono.copyWith(
                        fontSize: 10,
                        fontWeight: FontWeight.w700,
                        color: ReviewHudColors.cyan,
                      ),
                    ),
                  ),
              ],
            ),
          ),
      ],
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4.5),
        decoration: BoxDecoration(
          color: const Color(0xFF071A36),
          borderRadius: BorderRadius.circular(4),
          border: Border.all(
            color: selectedCode != null
                ? const Color(0xAAFFC13B)
                : ReviewHudColors.borderStrong,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.location_on_outlined,
              size: 13,
              color: selectedCode != null
                  ? const Color(0xFFFFC13B)
                  : ReviewHudColors.cyan,
            ),
            const SizedBox(width: 4),
            Text(
              currentLabel,
              style: AppTextStyles.labelSmall.copyWith(
                fontSize: 11,
                letterSpacing: 0,
                color: selectedCode != null
                    ? const Color(0xFFFFE598)
                    : ReviewHudColors.cyan,
              ),
            ),
            const SizedBox(width: 3),
            const Icon(
              Icons.keyboard_arrow_down_rounded,
              size: 14,
              color: ReviewHudColors.textSecondary,
            ),
          ],
        ),
      ),
    );
  }
}

class _HoverProvinceTooltip extends StatelessWidget {
  const _HoverProvinceTooltip({
    required this.stats,
    required this.position,
    required this.bounds,
  });

  final VietnamProvinceStats stats;
  final Offset position;
  final Size bounds;

  @override
  Widget build(BuildContext context) {
    const w = 176.0;
    const h = 68.0;
    final left = (position.dx + 14 + w > bounds.width)
        ? math.max(8.0, position.dx - w - 14)
        : position.dx + 14;
    final top = (position.dy - 10 + h > bounds.height)
        ? math.max(8.0, bounds.height - h - 8)
        : math.max(42.0, position.dy - 10);

    return Positioned(
      left: left,
      top: top,
      width: w,
      child: IgnorePointer(
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 7),
          decoration: BoxDecoration(
            color: const Color(0xF0041227),
            borderRadius: BorderRadius.circular(6),
            border: Border.all(
              color: ReviewHudColors.cyan.withValues(alpha: 0.7),
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                stats.geo.name,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppTextStyles.labelSmall.copyWith(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w700,
                  color: Colors.white,
                  letterSpacing: 0,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                '${stats.orderCount} đơn · ${stats.driverCount} tài xế · ${stats.ticketCount} CSKH',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppTextStyles.mono.copyWith(
                  fontSize: 9.5,
                  color: ReviewHudColors.cyan,
                ),
              ),
              Text(
                'Bấm để phóng & xem chi tiết',
                style: AppTextStyles.bodySmall.copyWith(
                  fontSize: 9,
                  color: ReviewHudColors.textMuted,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _IsolatedPointCallout extends StatelessWidget {
  const _IsolatedPointCallout({
    required this.point,
    required this.onClear,
    required this.onOpen,
  });

  final AdminTwinPoint point;
  final VoidCallback onClear;
  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context) {
    final statusText = point.status != null
        ? AdminTwinStrings.statusLabel(point.status!)
        : switch (point.kind) {
            AdminTwinPointKind.order => AdminTwinStrings.mapOrders,
            AdminTwinPointKind.driver =>
              point.ready
                  ? AdminTwinStrings.mapDriverFree
                  : AdminTwinStrings.mapDriverBusy,
            AdminTwinPointKind.ticket => AdminTwinStrings.mapTickets,
          };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
      decoration: BoxDecoration(
        color: const Color(0xF2051731),
        borderRadius: BorderRadius.circular(7),
        border: Border.all(color: ReviewHudColors.cyan, width: 1.2),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(
            Icons.my_location_rounded,
            size: 14,
            color: ReviewHudColors.cyan,
          ),
          const SizedBox(width: 7),
          Flexible(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  '${point.code ?? 'Điểm vận hành'} · $statusText',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTextStyles.mono.copyWith(
                    fontSize: 10.5,
                    fontWeight: FontWeight.w700,
                    color: Colors.white,
                  ),
                ),
                if (point.subject != null || point.itemCategory != null)
                  Text(
                    point.subject ??
                        AdminTwinStrings.cargo(point.itemCategory!),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTextStyles.bodySmall.copyWith(
                      fontSize: 9.5,
                      color: ReviewHudColors.textSecondary,
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          InkWell(
            onTap: onOpen,
            child: Text(
              AdminTwinStrings.open,
              style: AppTextStyles.mono.copyWith(
                fontSize: 10,
                fontWeight: FontWeight.w700,
                color: ReviewHudColors.cyan,
              ),
            ),
          ),
          const SizedBox(width: 6),
          InkWell(
            onTap: onClear,
            child: const Icon(
              Icons.close_rounded,
              size: 14,
              color: ReviewHudColors.textMuted,
            ),
          ),
        ],
      ),
    );
  }
}

class _HudIconBtn extends StatelessWidget {
  const _HudIconBtn({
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
      color: const Color(0xE605142B),
      borderRadius: BorderRadius.circular(5),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        hoverColor: ReviewHudColors.cyan.withValues(alpha: 0.16),
        child: Container(
          width: 28,
          height: 28,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(5),
            border: Border.all(color: ReviewHudColors.borderStrong),
          ),
          child: Icon(icon, size: 15, color: ReviewHudColors.cyan),
        ),
      ),
    ),
  );
}
