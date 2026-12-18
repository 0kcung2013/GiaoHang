import 'dart:async';

import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:giaohang_domain/giaohang_domain.dart';
import 'package:latlong2/latlong.dart';

import '../../risk_reports/constants/risk_journey_strings.dart';
import '../../risk_reports/models/risk_journey.dart';
import '../../support/widgets/support_work_theme.dart';
import '../constants/journey_strings.dart';
import 'journey_map_tiles.dart';

class JourneyPlayback extends StatefulWidget {
  const JourneyPlayback({
    required this.order,
    required this.journey,
    required this.mapHeight,
    this.tileProvider,
    this.topOverlay,
    this.eventsOverlay,
    this.eventsBuilder,
    super.key,
  });
  final RiskOrderSummary order;
  final RiskJourney journey;
  final double mapHeight;
  final TileProvider? tileProvider;
  final Widget? topOverlay;
  final Widget? eventsOverlay;
  final Widget Function(
    DateTime? selectedTime,
    ValueChanged<DateTime> onSelect,
  )?
  eventsBuilder;

  @override
  State<JourneyPlayback> createState() => _JourneyPlaybackState();
}

class _JourneyPlaybackState extends State<JourneyPlayback> {
  final _map = MapController();
  Timer? _timer;
  late int _index = widget.journey.points.length - 1;
  int _speed = 1;
  bool _showEvents = false;
  DateTime? _selectedEventTime;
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
      _selectedEventTime = null;
      _index = widget.journey.points.length - 1;
    });
    _map.fitCamera(_cameraFit(_latestBounds));
  }

  void _jumpToTime(DateTime time) {
    if (widget.journey.points.isEmpty) return;
    _timer?.cancel();
    final idx = widget.journey.closestIndex(time);
    setState(() {
      _timer = null;
      _selectedEventTime = time;
      _index = idx;
    });
    _map.move(widget.journey.points[idx].position, _map.camera.zoom);
  }

  /// Đoạn chưa phát lại: nét đứt cyan mờ; đoạn đã đi: nét liền cyan #22D3EE.
  /// Khoảng trống GPS (khác segment) giữ ngắt đoạn, không nối liền.
  Iterable<Polyline> _routeLines() sync* {
    var remaining = _index + 1;
    for (final segment in widget.journey.segments) {
      final recorded = remaining.clamp(0, segment.length);
      remaining -= recorded;
      if (segment.length < 2) continue;
      yield Polyline(
        points: segment,
        color: SupportWorkColors.cyan.withValues(alpha: 0.35),
        strokeWidth: 3.5,
        pattern: StrokePattern.dashed(segments: const [8, 6]),
      );
      if (recorded >= 2) {
        yield Polyline(
          points: recorded == segment.length
              ? segment
              : segment.sublist(0, recorded),
          color: SupportWorkColors.cyan,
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
    final hasEvents =
        widget.eventsBuilder != null || widget.eventsOverlay != null;

    return SizedBox(
      height: widget.mapHeight,
      child: Stack(
        children: [
          Positioned.fill(
            child: FlutterMap(
              mapController: _map,
              options: MapOptions(
                backgroundColor: SupportWorkColors.bgPage,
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
                        icon: CupertinoIcons.cube_box_fill,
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
                        icon: CupertinoIcons.flag_fill,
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
          // Thanh thông tin phía trên bản đồ: Mốc đang xem, GPS cuối, số mẫu/đoạn & điều khiển
          Positioned(
            left: 12,
            top: 12,
            right: 60,
            child: Align(
              alignment: Alignment.topLeft,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (widget.topOverlay != null) ...[
                    widget.topOverlay!,
                    const SizedBox(height: 6),
                  ],
                  _FloatingControlCard(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 6,
                    ),
                    child: Wrap(
                      spacing: 12,
                      runSpacing: 4,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        _TopMetaPair(
                          label: 'Mốc đang xem',
                          value: RiskJourneyStrings.formatTime(
                            points[_index].time,
                          ),
                          highlight: !latest,
                        ),
                        _TopMetaPair(
                          label: 'GPS cuối',
                          value: RiskJourneyStrings.formatTime(
                            points.last.time,
                          ),
                        ),
                        Text(
                          '${points.length} mẫu · ${widget.journey.segments.length} đoạn',
                          style: SupportWorkText.mono(
                            fontSize: 11,
                            color: SupportWorkColors.cyan,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
          Positioned(
            right: 12,
            top: 12,
            child: _FloatingControlCard(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  _MapIconButton(
                    tooltip: 'Phóng to',
                    icon: CupertinoIcons.plus,
                    onPressed: () => _zoomBy(1),
                  ),
                  const Divider(
                    height: 1,
                    thickness: 1,
                    color: SupportWorkColors.border,
                  ),
                  _MapIconButton(
                    tooltip: 'Thu nhỏ',
                    icon: CupertinoIcons.minus,
                    onPressed: () => _zoomBy(-1),
                  ),
                  const Divider(
                    height: 1,
                    thickness: 1,
                    color: SupportWorkColors.border,
                  ),
                  _MapIconButton(
                    tooltip: JourneyStrings.fit,
                    icon: CupertinoIcons.fullscreen,
                    onPressed: () => _map.fitCamera(_cameraFit(_bounds)),
                  ),
                  const Divider(
                    height: 1,
                    thickness: 1,
                    color: SupportWorkColors.border,
                  ),
                  _MapIconButton(
                    tooltip: JourneyStrings.showLatest,
                    icon: CupertinoIcons.location,
                    onPressed: _showLatest,
                  ),
                ],
              ),
            ),
          ),
          Positioned(
            left: 12,
            right: 12,
            bottom: 12,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (_showEvents && hasEvents)
                  Container(
                    margin: const EdgeInsets.only(bottom: 8),
                    constraints: const BoxConstraints(maxHeight: 220),
                    decoration: BoxDecoration(
                      color: SupportWorkColors.panel.withValues(alpha: 0.96),
                      borderRadius: SupportWorkRadius.controlBorder,
                      border: Border.all(color: SupportWorkColors.border),
                      boxShadow: SupportWorkColors.cardShadow,
                    ),
                    child: SingleChildScrollView(
                      child:
                          widget.eventsBuilder?.call(
                            _selectedEventTime,
                            _jumpToTime,
                          ) ??
                          widget.eventsOverlay!,
                    ),
                  ),
                if (widget.journey.unavailableChunks > 0)
                  Container(
                    margin: const EdgeInsets.only(bottom: 8),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: SupportWorkColors.errorSoft,
                      borderRadius: SupportWorkRadius.controlBorder,
                      border: Border.all(color: SupportWorkColors.errorBorder),
                    ),
                    child: Text(
                      RiskJourneyStrings.partial(
                        widget.journey.unavailableChunks,
                      ),
                      style: SupportWorkText.sans(
                        fontSize: 12,
                        color: SupportWorkColors.error,
                      ),
                    ),
                  ),
                _FloatingControlCard(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 8,
                  ),
                  child: LayoutBuilder(
                    builder: (context, box) {
                      final playButton = SizedBox(
                        width: 34,
                        height: 34,
                        child: FilledButton(
                          onPressed: points.length > 1 ? _toggle : null,
                          style: FilledButton.styleFrom(
                            backgroundColor: SupportWorkColors.cyan,
                            foregroundColor: SupportWorkColors.textOnCyan,
                            padding: EdgeInsets.zero,
                            minimumSize: const Size(34, 34),
                            shape: const RoundedRectangleBorder(
                              borderRadius: SupportWorkRadius.controlBorder,
                            ),
                          ),
                          child: Icon(
                            _playing
                                ? CupertinoIcons.pause_fill
                                : CupertinoIcons.play_fill,
                            size: 16,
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
                                activeTrackColor: SupportWorkColors.cyan,
                                inactiveTrackColor: SupportWorkColors.border,
                                thumbColor: SupportWorkColors.cyan,
                                overlayColor: SupportWorkColors.cyanSoft,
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
                        style: SupportWorkText.mono(
                          fontSize: 11.5,
                          color: SupportWorkColors.textSecondary,
                        ),
                      );
                      final speedControl = Container(
                        padding: const EdgeInsets.all(2),
                        decoration: BoxDecoration(
                          color: SupportWorkColors.bgPage,
                          borderRadius: SupportWorkRadius.controlBorder,
                          border: Border.all(color: SupportWorkColors.border),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            for (final s in const [1, 2, 4])
                              InkWell(
                                borderRadius: BorderRadius.circular(4),
                                onTap: () => _setSpeed(s),
                                child: Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 6,
                                    vertical: 3,
                                  ),
                                  decoration: BoxDecoration(
                                    color: _speed == s
                                        ? SupportWorkColors.cyanSoft
                                        : Colors.transparent,
                                    borderRadius: BorderRadius.circular(4),
                                  ),
                                  child: Text(
                                    '${s}x',
                                    style: SupportWorkText.mono(
                                      fontSize: 11,
                                      color: _speed == s
                                          ? SupportWorkColors.cyan
                                          : SupportWorkColors.textMuted,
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
                      final eventsButton = !hasEvents
                          ? null
                          : InkWell(
                              borderRadius: SupportWorkRadius.controlBorder,
                              onTap: () =>
                                  setState(() => _showEvents = !_showEvents),
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 9,
                                  vertical: 6,
                                ),
                                decoration: BoxDecoration(
                                  color: _showEvents
                                      ? SupportWorkColors.cyanSoft
                                      : SupportWorkColors.bgPage,
                                  borderRadius: SupportWorkRadius.controlBorder,
                                  border: Border.all(
                                    color: _showEvents
                                        ? SupportWorkColors.cyanBorder
                                        : SupportWorkColors.border,
                                  ),
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Text(
                                      'Mốc trạng thái',
                                      style: SupportWorkText.sans(
                                        fontSize: 11.5,
                                        color: _showEvents
                                            ? SupportWorkColors.cyan
                                            : SupportWorkColors.textSecondary,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                    const SizedBox(width: 4),
                                    Icon(
                                      _showEvents
                                          ? CupertinoIcons.chevron_down
                                          : CupertinoIcons.chevron_up,
                                      size: 12,
                                      color: SupportWorkColors.cyan,
                                    ),
                                  ],
                                ),
                              ),
                            );

                      if (box.maxWidth >= 740) {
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
    required IconData icon,
  }) => Marker(
    point: position,
    width: 96,
    height: 36,
    child: Tooltip(
      message: tooltip,
      child: Center(
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
            decoration: BoxDecoration(
              color: SupportWorkColors.panel,
              borderRadius: SupportWorkRadius.pillBorder,
              border: Border.all(color: SupportWorkColors.cyanBorder),
              boxShadow: SupportWorkColors.cardShadow,
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(icon, size: 12, color: SupportWorkColors.cyan),
                const SizedBox(width: 4),
                Text(
                  label,
                  style: SupportWorkText.sans(
                    fontSize: 11,
                    color: SupportWorkColors.text,
                    fontWeight: FontWeight.w700,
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
    width: 44,
    height: 44,
    child: Tooltip(
      message: tooltip,
      child: _DriverPulseDot(active: _playing),
    ),
  );
}

/// Chấm xanh lá của tài xế kèm vòng sáng nhẹ; chỉ phát xung động khi đang phát lại và không bật prefers-reduced-motion.
class _DriverPulseDot extends StatefulWidget {
  const _DriverPulseDot({required this.active});

  final bool active;

  @override
  State<_DriverPulseDot> createState() => _DriverPulseDotState();
}

class _DriverPulseDotState extends State<_DriverPulseDot>
    with SingleTickerProviderStateMixin {
  late final _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1800),
    value: 0.35,
  );

  void _syncAnimation() {
    final reduced = MediaQuery.disableAnimationsOf(context);
    if (widget.active && !reduced) {
      if (!_controller.isAnimating) _controller.repeat();
    } else {
      if (_controller.isAnimating) _controller.stop();
      _controller.value = 0.35;
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _syncAnimation();
  }

  @override
  void didUpdateWidget(covariant _DriverPulseDot oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.active != widget.active) _syncAnimation();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: _controller,
    builder: (_, _) {
      final t = _controller.value;
      final ringSize = widget.active ? 18 + (24 * t) : 28.0;
      final ringOpacity = widget.active ? (1 - t) * 0.45 : 0.24;
      return Center(
        child: Stack(
          alignment: Alignment.center,
          children: [
            Container(
              width: ringSize,
              height: ringSize,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: SupportWorkColors.success.withValues(alpha: ringOpacity),
              ),
            ),
            Container(
              width: 16,
              height: 16,
              decoration: BoxDecoration(
                color: SupportWorkColors.success,
                shape: BoxShape.circle,
                border: Border.all(color: SupportWorkColors.panel, width: 2.5),
                boxShadow: SupportWorkColors.cardShadow,
              ),
            ),
          ],
        ),
      );
    },
  );
}

class _TopMetaPair extends StatelessWidget {
  const _TopMetaPair({
    required this.label,
    required this.value,
    this.highlight = false,
  });

  final String label;
  final String value;
  final bool highlight;

  @override
  Widget build(BuildContext context) => Text.rich(
    TextSpan(
      children: [
        TextSpan(
          text: '$label: ',
          style: SupportWorkText.sans(
            fontSize: 11.5,
            color: SupportWorkColors.textSecondary,
          ),
        ),
        TextSpan(
          text: value,
          style: SupportWorkText.mono(
            fontSize: 11.5,
            fontWeight: FontWeight.w600,
            color: highlight ? SupportWorkColors.cyan : SupportWorkColors.text,
          ),
        ),
      ],
    ),
    maxLines: 1,
    overflow: TextOverflow.ellipsis,
  );
}

class _FloatingControlCard extends StatelessWidget {
  const _FloatingControlCard({
    required this.child,
    this.padding = EdgeInsets.zero,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) => Container(
    padding: padding,
    decoration: BoxDecoration(
      color: SupportWorkColors.panel.withValues(alpha: 0.96),
      borderRadius: SupportWorkRadius.controlBorder,
      border: Border.all(color: SupportWorkColors.border),
      boxShadow: SupportWorkColors.cardShadow,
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
      iconSize: 16,
      color: SupportWorkColors.cyan,
      onPressed: onPressed,
      icon: Icon(icon),
    ),
  );
}
