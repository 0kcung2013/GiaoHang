import 'journey_map_tiles.dart';
import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:giaohang_design/giaohang_design.dart';
import 'package:giaohang_domain/giaohang_domain.dart';
import 'package:latlong2/latlong.dart';

import '../../risk_reports/constants/risk_journey_strings.dart';
import '../../risk_reports/models/risk_journey.dart';
import '../constants/journey_palette.dart';
import '../constants/journey_strings.dart';

class JourneyPlayback extends StatefulWidget {
  const JourneyPlayback({
    required this.order,
    required this.journey,
    required this.mapHeight,
    this.tileProvider,
    this.topOverlay,
    this.eventsOverlay,
    super.key,
  });
  final RiskOrderSummary order;
  final RiskJourney journey;
  final double mapHeight;
  final TileProvider? tileProvider;
  final Widget? topOverlay;
  final Widget? eventsOverlay;

  @override
  State<JourneyPlayback> createState() => _JourneyPlaybackState();
}

class _JourneyPlaybackState extends State<JourneyPlayback> {
  final _map = MapController();
  Timer? _timer;
  late int _index = widget.journey.points.length - 1;
  int _speed = 1;
  bool _showEvents = false;
  bool get _playing => _timer != null;

  List<LatLng> get _stops => [
    if (widget.order.pickupLat != null && widget.order.pickupLng != null)
      LatLng(widget.order.pickupLat!, widget.order.pickupLng!),
    if (widget.order.deliveryLat != null && widget.order.deliveryLng != null)
      LatLng(widget.order.deliveryLat!, widget.order.deliveryLng!),
  ];

  List<LatLng> get _bounds => [
    ..._stops,
    ...widget.journey.points.map((p) => p.position),
  ];

  List<LatLng> get _latestBounds => [
    ..._stops,
    ...widget.journey.segments.last,
  ];

  CameraFit _cameraFit(List<LatLng> coordinates) => CameraFit.coordinates(
    coordinates: coordinates,
    padding: const EdgeInsets.fromLTRB(56, 84, 64, 96),
    maxZoom: 17,
  );

  void _showLatest() {
    _timer?.cancel();
    setState(() {
      _timer = null;
      _index = widget.journey.points.length - 1;
    });
    _map.fitCamera(_cameraFit(_latestBounds));
  }

  Iterable<Polyline> _routeLines() sync* {
    var remaining = _index + 1;
    for (final segment in widget.journey.segments) {
      final recorded = remaining.clamp(0, segment.length);
      remaining -= recorded;
      if (segment.length < 2) continue;
      yield Polyline(
        points: segment,
        color: JourneyPalette.track,
        strokeWidth: 4,
      );
      if (recorded >= 2) {
        yield Polyline(
          points: recorded == segment.length
              ? segment
              : segment.sublist(0, recorded),
          color: JourneyPalette.accent,
          strokeWidth: 4,
        );
      }
    }
  }

  void _zoomBy(double delta) {
    final nextZoom = (_map.camera.zoom + delta).clamp(3.0, 19.0);
    _map.move(_map.camera.center, nextZoom);
  }

  @override
  void dispose() {
    _timer?.cancel();
    _map.dispose();
    super.dispose();
  }

  void _select(int index) {
    setState(() => _index = index);
    _map.move(widget.journey.points[index].position, _map.camera.zoom);
  }

  Duration get _tickDuration => Duration(milliseconds: (650 / _speed).round());

  void _startTimer() {
    _timer?.cancel();
    _timer = Timer.periodic(_tickDuration, (_) {
      if (_index == widget.journey.points.length - 1) {
        _toggle();
      } else {
        _select(_index + 1);
      }
    });
  }

  void _toggle() {
    if (_playing) {
      _timer!.cancel();
      setState(() => _timer = null);
      return;
    }
    if (_index == widget.journey.points.length - 1) _select(0);
    setState(_startTimer);
  }

  void _setSpeed(int speed) {
    if (_speed == speed) return;
    setState(() {
      _speed = speed;
      if (_playing) _startTimer();
    });
  }

  @override
  Widget build(BuildContext context) {
    final points = widget.journey.points;
    final latest = _index == points.length - 1;
    final hasOverlay = widget.topOverlay != null;

    return SizedBox(
      height: widget.mapHeight,
      child: Stack(
        children: [
          Positioned.fill(
            child: FlutterMap(
              mapController: _map,
              options: MapOptions(
                backgroundColor: JourneyPalette.subtleBg,
                initialCenter: points.last.position,
                initialZoom: 16,
                initialCameraFit: _bounds.length > 1
                    ? _cameraFit(_bounds)
                    : null,
              ),
              children: [
                JourneyMapTiles(tileProvider: widget.tileProvider),
                PolylineLayer(polylines: [..._routeLines()]),
                MarkerLayer(
                  markers: [
                    if (widget.order.pickupLat != null &&
                        widget.order.pickupLng != null)
                      _stopPillMarker(
                        LatLng(
                          widget.order.pickupLat!,
                          widget.order.pickupLng!,
                        ),
                        label: 'Lấy',
                        tooltip: RiskJourneyStrings.pickup,
                        color: const Color(0xFF2563EB),
                        isSquare: false,
                      ),
                    if (widget.order.deliveryLat != null &&
                        widget.order.deliveryLng != null)
                      _stopPillMarker(
                        LatLng(
                          widget.order.deliveryLat!,
                          widget.order.deliveryLng!,
                        ),
                        label: 'Giao',
                        tooltip: RiskJourneyStrings.delivery,
                        color: JourneyPalette.accent,
                        isSquare: true,
                      ),
                    _driverMarker(
                      points[_index].position,
                      tooltip: latest
                          ? JourneyStrings.latestGps
                          : JourneyStrings.selectedGps,
                    ),
                  ],
                ),
                const RichAttributionWidget(
                  alignment: AttributionAlignment.bottomLeft,
                  attributions: [
                    TextSourceAttribution('© OpenStreetMap contributors'),
                  ],
                ),
              ],
            ),
          ),
          if (hasOverlay)
            Positioned(
              left: 14,
              top: 14,
              right: 68,
              child: Align(
                alignment: Alignment.topLeft,
                child: widget.topOverlay!,
              ),
            ),
          Positioned(
            right: 14,
            top: 14,
            child: _FloatingControlCard(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  _MapIconButton(
                    tooltip: 'Phóng to',
                    icon: Icons.add_rounded,
                    onPressed: () => _zoomBy(1),
                  ),
                  const Divider(
                    height: 1,
                    thickness: 1,
                    color: JourneyPalette.cardBorder,
                  ),
                  _MapIconButton(
                    tooltip: 'Thu nhỏ',
                    icon: Icons.remove_rounded,
                    onPressed: () => _zoomBy(-1),
                  ),
                  const Divider(
                    height: 1,
                    thickness: 1,
                    color: JourneyPalette.cardBorder,
                  ),
                  _MapIconButton(
                    tooltip: JourneyStrings.fit,
                    icon: Icons.fit_screen_rounded,
                    onPressed: () => _map.fitCamera(_cameraFit(_bounds)),
                  ),
                  const Divider(
                    height: 1,
                    thickness: 1,
                    color: JourneyPalette.cardBorder,
                  ),
                  _MapIconButton(
                    tooltip: JourneyStrings.showLatest,
                    icon: Icons.my_location_rounded,
                    onPressed: _showLatest,
                  ),
                ],
              ),
            ),
          ),
          Positioned(
            left: 14,
            right: 14,
            bottom: 14,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (_showEvents && widget.eventsOverlay != null)
                  Container(
                    margin: const EdgeInsets.only(bottom: 10),
                    constraints: const BoxConstraints(maxHeight: 220),
                    decoration: BoxDecoration(
                      color: JourneyPalette.cardBg,
                      borderRadius: AppRadius.md,
                      border: Border.all(color: JourneyPalette.cardBorder),
                      boxShadow: AppShadow.card,
                    ),
                    child: SingleChildScrollView(child: widget.eventsOverlay!),
                  ),
                if (widget.journey.unavailableChunks > 0)
                  Container(
                    margin: const EdgeInsets.only(bottom: 8),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: JourneyPalette.criticalBg,
                      borderRadius: AppRadius.sm,
                      border: Border.all(color: JourneyPalette.criticalBorder),
                    ),
                    child: Text(
                      RiskJourneyStrings.partial(
                        widget.journey.unavailableChunks,
                      ),
                      style: AppTextStyles.labelSmall.copyWith(
                        color: JourneyPalette.criticalText,
                        letterSpacing: 0,
                      ),
                    ),
                  ),
                _FloatingControlCard(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 8,
                  ),
                  radius: 14,
                  child: LayoutBuilder(
                    builder: (context, box) {
                      final playButton = SizedBox(
                        width: 36,
                        height: 36,
                        child: FilledButton(
                          onPressed: points.length > 1 ? _toggle : null,
                          style: FilledButton.styleFrom(
                            backgroundColor: JourneyPalette.accent,
                            foregroundColor: JourneyPalette.workspaceBg,
                            padding: EdgeInsets.zero,
                            minimumSize: const Size(36, 36),
                            shape: const CircleBorder(),
                          ),
                          child: Icon(
                            _playing
                                ? Icons.pause_rounded
                                : Icons.play_arrow_rounded,
                            size: 20,
                          ),
                        ),
                      );
                      final sliderWidget = points.length > 1
                          ? SliderTheme(
                              data: SliderTheme.of(context).copyWith(
                                trackHeight: 3,
                                thumbShape: const RoundSliderThumbShape(
                                  enabledThumbRadius: 6,
                                ),
                                overlayShape: const RoundSliderOverlayShape(
                                  overlayRadius: 12,
                                ),
                                activeTrackColor: JourneyPalette.accent,
                                inactiveTrackColor: JourneyPalette.cardBorder,
                                thumbColor: JourneyPalette.accent,
                              ),
                              child: Slider(
                                value: _index.toDouble(),
                                max: (points.length - 1).toDouble(),
                                semanticFormatterCallback: (value) =>
                                    RiskJourneyStrings.formatTime(
                                      points[value.round()].time,
                                    ),
                                onChanged: (value) {
                                  if (_playing) _toggle();
                                  _select(value.round());
                                },
                              ),
                            )
                          : const SizedBox.shrink();
                      final timeText = Text(
                        JourneyStrings.playbackPosition(
                          _index + 1,
                          points.length,
                          RiskJourneyStrings.formatTime(points[_index].time),
                        ),
                        style: AppTextStyles.mono.copyWith(
                          fontSize: 11.5,
                          color: JourneyPalette.inkSecondary,
                        ),
                      );
                      final speedControl = Container(
                        padding: const EdgeInsets.all(2),
                        decoration: BoxDecoration(
                          color: JourneyPalette.subtleBg,
                          borderRadius: AppRadius.sm,
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            for (final s in const [1, 2, 4])
                              InkWell(
                                borderRadius: AppRadius.xs,
                                onTap: () => _setSpeed(s),
                                child: Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 6,
                                    vertical: 3,
                                  ),
                                  decoration: BoxDecoration(
                                    color: _speed == s
                                        ? JourneyPalette.cardBg
                                        : Colors.transparent,
                                    borderRadius: AppRadius.xs,
                                  ),
                                  child: Text(
                                    '${s}x',
                                    style: AppTextStyles.labelSmall.copyWith(
                                      fontSize: 10.5,
                                      letterSpacing: 0,
                                      color: _speed == s
                                          ? JourneyPalette.ink
                                          : JourneyPalette.inkMuted,
                                      fontWeight: _speed == s
                                          ? FontWeight.w700
                                          : FontWeight.w500,
                                    ),
                                  ),
                                ),
                              ),
                          ],
                        ),
                      );
                      final eventsButton = widget.eventsOverlay == null
                          ? null
                          : InkWell(
                              borderRadius: AppRadius.sm,
                              onTap: () =>
                                  setState(() => _showEvents = !_showEvents),
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 9,
                                  vertical: 6,
                                ),
                                decoration: BoxDecoration(
                                  color: _showEvents
                                      ? JourneyPalette.accentSoft
                                      : JourneyPalette.subtleBg,
                                  borderRadius: AppRadius.sm,
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Text(
                                      'Mốc sự kiện',
                                      style: AppTextStyles.labelSmall.copyWith(
                                        fontSize: 11,
                                        letterSpacing: 0,
                                        color: _showEvents
                                            ? JourneyPalette.accentDark
                                            : JourneyPalette.inkSecondary,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                    const SizedBox(width: 2),
                                    Icon(
                                      _showEvents
                                          ? Icons.expand_less_rounded
                                          : Icons.expand_more_rounded,
                                      size: 15,
                                      color: _showEvents
                                          ? JourneyPalette.accentDark
                                          : JourneyPalette.inkMuted,
                                    ),
                                  ],
                                ),
                              ),
                            );

                      if (box.maxWidth >= 540) {
                        return Row(
                          children: [
                            playButton,
                            const SizedBox(width: 10),
                            if (points.length > 1)
                              Expanded(child: sliderWidget)
                            else
                              const Spacer(),
                            const SizedBox(width: 6),
                            timeText,
                            const SizedBox(width: 10),
                            speedControl,
                            if (eventsButton != null) ...[
                              const SizedBox(width: 8),
                              eventsButton,
                            ],
                          ],
                        );
                      }
                      return Column(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Row(
                            children: [
                              playButton,
                              const SizedBox(width: 8),
                              if (points.length > 1)
                                Expanded(child: sliderWidget)
                              else
                                const Spacer(),
                            ],
                          ),
                          const SizedBox(height: 6),
                          Wrap(
                            spacing: 8,
                            runSpacing: 6,
                            alignment: WrapAlignment.spaceBetween,
                            crossAxisAlignment: WrapCrossAlignment.center,
                            children: [timeText, speedControl, ?eventsButton],
                          ),
                        ],
                      );
                    },
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Marker _stopPillMarker(
    LatLng position, {
    required String label,
    required String tooltip,
    required Color color,
    required bool isSquare,
  }) => Marker(
    point: position,
    width: 112,
    height: 40,
    child: Tooltip(
      message: tooltip,
      child: Center(
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
            decoration: BoxDecoration(
              color: JourneyPalette.cardBg,
              borderRadius: AppRadius.full,
              boxShadow: AppShadow.card,
              border: Border.all(color: JourneyPalette.cardBorder),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 8,
                  height: 8,
                  decoration: BoxDecoration(
                    color: color,
                    borderRadius: isSquare
                        ? const BorderRadius.all(Radius.circular(2))
                        : AppRadius.full,
                  ),
                ),
                const SizedBox(width: 5),
                Text(
                  label,
                  style: AppTextStyles.labelSmall.copyWith(
                    fontSize: 11,
                    color: JourneyPalette.ink,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 0,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    ),
  );

  Marker _driverMarker(LatLng position, {required String tooltip}) => Marker(
    point: position,
    width: 48,
    height: 48,
    child: Tooltip(
      message: tooltip,
      child: Center(
        child: Container(
          width: 44,
          height: 44,
          decoration: BoxDecoration(
            color: JourneyPalette.accent.withValues(alpha: 0.18),
            shape: BoxShape.circle,
          ),
          child: Center(
            child: Container(
              width: 30,
              height: 30,
              decoration: BoxDecoration(
                color: JourneyPalette.cardBg,
                shape: BoxShape.circle,
                border: Border.all(color: JourneyPalette.accent, width: 2),
                boxShadow: AppShadow.subtle,
              ),
              child: const Icon(
                Icons.navigation_rounded,
                color: JourneyPalette.accent,
                size: 16,
              ),
            ),
          ),
        ),
      ),
    ),
  );
}

class _FloatingControlCard extends StatelessWidget {
  const _FloatingControlCard({
    required this.child,
    this.padding = EdgeInsets.zero,
    this.radius = 10,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final double radius;

  @override
  Widget build(BuildContext context) => Container(
    padding: padding,
    decoration: BoxDecoration(
      color: JourneyPalette.cardBg.withValues(alpha: 0.96),
      borderRadius: BorderRadius.all(Radius.circular(radius)),
      border: Border.all(color: JourneyPalette.cardBorder),
      boxShadow: AppShadow.card,
    ),
    child: child,
  );
}

class _MapIconButton extends StatelessWidget {
  const _MapIconButton({
    required this.tooltip,
    required this.icon,
    required this.onPressed,
  });

  final String tooltip;
  final IconData icon;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) => SizedBox(
    width: 34,
    height: 34,
    child: IconButton(
      tooltip: tooltip,
      padding: EdgeInsets.zero,
      iconSize: 17,
      color: JourneyPalette.inkSecondary,
      onPressed: onPressed,
      icon: Icon(icon),
    ),
  );
}
