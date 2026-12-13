part of '../tracking_screen.dart';

class _TrackingMap extends ConsumerStatefulWidget {
  const _TrackingMap({
    required this.order,
    required this.trackingCode,
    this.isFullscreen = false,
    this.height = 260,
  });

  final OrderModel order;
  final String trackingCode;
  final bool isFullscreen;
  final double height;

  @override
  ConsumerState<_TrackingMap> createState() => _TrackingMapState();
}

class _TrackingMapState extends ConsumerState<_TrackingMap>
    with TickerProviderStateMixin {
  /// Full polyline chặng hiện tại (OSRM).
  List<LatLng>? _fullRoute;
  TrackingTrafficRouteSnapshot? _trafficSnapshot;
  TrackingTrafficRouteProgress? _trafficProgress;
  List<DeliveryTrafficSegment> _visibleTrafficSegments = const [];
  TrackingRouteRequestGate _routeRequests = TrackingRouteRequestGate();
  bool _routeHasDriverOrigin = false;
  LatLng? _stableDriverPos;
  final _displayedDriverPosition = ValueNotifier<LatLng?>(null);
  LatLng? get _displayedDriverPos => _displayedDriverPosition.value;
  set _displayedDriverPos(LatLng? position) =>
      _displayedDriverPosition.value = position;
  LatLng? _motionStart;
  LatLng? _motionTarget;
  late final AnimationController _driverMotionController;
  DateTime? _lastRealtimeAt;
  bool _isPublishingPollFallback = false;
  bool _hasInitialCameraFit = false;
  Timer? _pollTimer;
  bool _pollInFlight = false;
  final _speedProfileCache = DeliveryEtaRouteProfileCache();
  Map<String, dynamic>? _observedEta;
  DeliveryEtaRouteProfile? get _speedProfile => _phase.isReturn
      ? null
      : _speedProfileCache.resolve(
          widget.order.copyWith(deliveryEtaData: _observedEta),
        );
  final MapController _mapController = MapController();

  TrackingMapPhase get _phase =>
      TrackingMapPhase.fromStatus(widget.order.status);

  OrderReturn? _activeReturn(OrderReturn? mission) =>
      mission?.status == OrderReturnStatus.cancelled ||
          mission?.orderId != widget.order.id
      ? null
      : mission;

  OrderReturn? get _returnMission => _phase.isReturn
      ? _activeReturn(
          ref.read(trackingOrderReturnProvider(widget.order.id)).valueOrNull,
        )
      : null;

  List<LatLng> _routeWaypoints(LatLng? driver, OrderReturn? mission) =>
      _phase.routeWaypoints(
        driver: driver,
        pickup: LatLng(widget.order.pickupLat, widget.order.pickupLng),
        delivery: LatLng(widget.order.deliveryLat, widget.order.deliveryLng),
        returnOrigin: mission == null
            ? null
            : LatLng(mission.routeOriginLat, mission.routeOriginLng),
        returnDestination: mission == null
            ? null
            : LatLng(mission.destinationLat, mission.destinationLng),
      );

  @override
  void initState() {
    super.initState();
    _driverMotionController = AnimationController(
      vsync: this,
      duration: TrackingLocationMotion.animationDuration(null),
    )..addListener(_onDriverMotionTick);
    _loadRoute();
    _syncLocationPolling();
  }

  @override
  void dispose() {
    _pollTimer?.cancel();
    _driverMotionController
      ..removeListener(_onDriverMotionTick)
      ..dispose();
    _displayedDriverPosition.dispose();
    super.dispose();
  }

  @override
  void didUpdateWidget(covariant _TrackingMap oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.order.id != widget.order.id ||
        oldWidget.order.status != widget.order.status ||
        oldWidget.order.driverId != widget.order.driverId ||
        oldWidget.order.pickupLat != widget.order.pickupLat ||
        oldWidget.order.pickupLng != widget.order.pickupLng ||
        oldWidget.order.deliveryLat != widget.order.deliveryLat ||
        oldWidget.order.deliveryLng != widget.order.deliveryLng ||
        oldWidget.order.deliveryEtaData?['computed_at'] !=
            widget.order.deliveryEtaData?['computed_at']) {
      _observedEta = null;
      _resetRoute();
      if (!_phase.tracksLiveDriver ||
          oldWidget.order.id != widget.order.id ||
          oldWidget.order.driverId != widget.order.driverId) {
        _driverMotionController.stop();
        _motionStart = null;
        _motionTarget = null;
        _stableDriverPos = null;
        _displayedDriverPos = null;
      }
      _syncLocationPolling();
      _loadRoute();
    }
  }

  void _resetRoute() {
    _routeRequests = TrackingRouteRequestGate();
    _fullRoute = null;
    _trafficSnapshot = null;
    _trafficProgress = null;
    _routeHasDriverOrigin = false;
    _visibleTrafficSegments = const [];
    _hasInitialCameraFit = false;
  }

  void _syncLocationPolling() {
    _pollTimer?.cancel();
    _pollTimer = null;
    if (!_phase.tracksLiveDriver) return;

    _pollTimer = Timer.periodic(const Duration(seconds: 2), (_) {
      unawaited(_pollDriverLocation());
    });
    unawaited(_pollDriverLocation());
  }

  Future<void> _pollDriverLocation() async {
    if (!mounted ||
        !_phase.tracksLiveDriver ||
        widget.order.driverId == null ||
        _pollInFlight ||
        !TrackingLocationMotion.shouldPollFallback(
          lastRealtimeAt: _lastRealtimeAt,
          now: DateTime.now(),
        )) {
      return;
    }
    _pollInFlight = true;
    final request = (
      driverId: widget.order.driverId!,
      orderId: widget.order.id,
    );
    final freshness = ref.read(trackingLocationFreshnessProvider(request));
    final startedAtRevision = freshness.revision;
    try {
      // Gọi service trực tiếp để đây là polling thật. Đọc FutureProvider đã
      // hoàn tất chỉ trả lại cache và không đảm bảo có tọa độ mới.
      final driver = await ref
          .read(driverServiceProvider)
          .getDriverForOrder(widget.order.id);
      if (!mounted ||
          !_phase.tracksLiveDriver ||
          widget.order.id != request.orderId ||
          widget.order.driverId != request.driverId) {
        return;
      }
      final lat = driver?.currentLat;
      final lng = driver?.currentLng;
      if (lat == null || lng == null || lat == 0.0 || lng == 0.0) return;

      final pos = TrackingDriverPositionResolver.resolve(
        live: null,
        profile: LatLng(lat, lng),
        stable: null,
      );
      if (pos == null) return;
      if (!freshness.acceptProfilePoll(startedAtRevision: startedAtRevision)) {
        return;
      }
      _isPublishingPollFallback = true;
      ref.read(liveDriverLatLngProvider(widget.order.id).notifier).state = (
        lat: pos.latitude,
        lng: pos.longitude,
      );
      _isPublishingPollFallback = false;
      _animateDriverPosition(pos);

      if (TrackingRouteRefreshPolicy.shouldReload(
        snapshot: _trafficSnapshot,
        current: pos,
        hasDriverOrigin: _routeHasDriverOrigin,
      )) {
        await _loadRoute(explicitDriverPos: pos);
      }
    } catch (_) {
      // Realtime vẫn là luồng chính; polling chỉ là fallback tự phục hồi.
    } finally {
      _pollInFlight = false;
    }
  }

  LatLng? _resolveDriverPos(
    DriverModel? driver,
    ({double lat, double lng})? live,
  ) {
    final livePoint = live == null ? null : LatLng(live.lat, live.lng);
    final profilePoint =
        driver?.currentLat == null || driver?.currentLng == null
        ? null
        : LatLng(driver!.currentLat!, driver.currentLng!);
    final resolved = TrackingDriverPositionResolver.resolve(
      live: livePoint,
      profile: profilePoint,
      stable: _stableDriverPos,
    );
    return resolved;
  }

  Future<void> _loadRoute({LatLng? explicitDriverPos}) async {
    final phase = _phase;
    final driverPos = phase.tracksLiveDriver
        ? explicitDriverPos ??
              _resolveDriverPos(
                ref.read(assignedDriverProvider(widget.order.id)).valueOrNull,
                ref.read(liveDriverLatLngProvider(widget.order.id)),
              )
        : null;

    final profile = _speedProfile;
    if (profile != null) {
      _acceptRoute(profile.points, current: driverPos, hasDriverOrigin: true);
      _fitCamera(driverPos);
      return;
    }

    final waypoints = _routeWaypoints(driverPos, _returnMission);
    if (waypoints.length < 2) return;

    final hash =
        '${widget.order.status}_${waypoints.map((w) => '${w.latitude.toStringAsFixed(3)}_${w.longitude.toStringAsFixed(3)}').join('|')}';
    final requests = _routeRequests;
    final request = requests.tryStart(
      hash: hash,
      hasAcceptedRoute: _fullRoute != null,
      now: DateTime.now(),
    );
    if (request == null) return;

    var accepted = false;
    try {
      final result = await OsrmService().getRouteWithWaypoints(
        waypoints: waypoints,
      );
      if (!mounted ||
          !identical(requests, _routeRequests) ||
          !requests.isCurrent(request)) {
        return;
      }

      // A route response must not restore the GPS captured at request start.
      final currentDriverPos = phase.tracksLiveDriver
          ? _resolveDriverPos(
              ref.read(assignedDriverProvider(widget.order.id)).valueOrNull,
              ref.read(liveDriverLatLngProvider(widget.order.id)),
            )
          : driverPos;

      if (result != null && result.points.length >= 2) {
        _acceptRoute(
          result.points,
          current: currentDriverPos,
          hasDriverOrigin: driverPos != null,
        );
        accepted = true;
        _fitCamera(currentDriverPos);
      } else if (_fullRoute == null && waypoints.length >= 2) {
        _acceptRoute(
          waypoints,
          current: currentDriverPos,
          hasDriverOrigin: driverPos != null,
        );
        accepted = true;
        _fitCamera(currentDriverPos);
      }
    } catch (_) {
      // Keep the accepted snapshot while OSRM is temporarily unavailable.
    } finally {
      requests.finish(request, accepted: accepted);
    }
  }

  void _acceptRoute(
    List<LatLng> route, {
    LatLng? current,
    required bool hasDriverOrigin,
  }) {
    final profile = _speedProfile;
    final snapshot = _phase.isReturn
        ? TrackingTrafficRouteSnapshot(
            routePoints: route,
            segments: const [],
            evaluatedAt: DateTime.now(),
          )
        : profile == null
        ? TrackingTrafficRouteSnapshot.build(
            routePoints: route,
            evaluatedAt:
                TrafficDemoClock.forecastAt(widget.order.trafficDemoKey) ??
                DateTime.now(),
          )
        : TrackingTrafficRouteSnapshot(
            routePoints: profile.points,
            segments: profile.trafficSegments,
            evaluatedAt: profile.forecastAt,
          );
    final progress = TrackingTrafficRouteProgress(snapshot);
    final currentPosition = current;
    _driverMotionController.stop();
    if (hasDriverOrigin && !_routeHasDriverOrigin) {
      _hasInitialCameraFit = false;
    }
    setState(() {
      _fullRoute = snapshot.routePoints;
      _routeHasDriverOrigin = hasDriverOrigin;
      _trafficSnapshot = snapshot;
      _trafficProgress = progress;
      _visibleTrafficSegments = progress.advanceTo(currentPosition);
      if (currentPosition != null) {
        _stableDriverPos = currentPosition;
        _displayedDriverPos = currentPosition;
      }
    });
  }

  void _animateDriverPosition(LatLng target) {
    final driverId = widget.order.driverId;
    final interval = driverId == null
        ? null
        : ref
              .read(
                trackingLocationFreshnessProvider((
                  driverId: driverId,
                  orderId: widget.order.id,
                )),
              )
              .sampleInterval;
    _driverMotionController.duration = TrackingLocationMotion.animationDuration(
      interval,
    );
    if (!_routeHasDriverOrigin && _fullRoute != null) {
      // Tuyến tạm L → G không còn đúng khi đã biết vị trí tài xế.
      _driverMotionController.stop();
      _fullRoute = null;
      _trafficSnapshot = null;
      _trafficProgress = null;
      _visibleTrafficSegments = const [];
      _hasInitialCameraFit = false;
    }
    final targetPosition = target;
    final currentPosition = _displayedDriverPos ?? _stableDriverPos ?? target;
    // A demo location switch can jump between cities. Reframe once instead
    // of animating across an unrelated route and keeping the old zoom.
    if (widget.order.trafficDemoKey != null &&
        const Distance()(currentPosition, target) > 1000) {
      _driverMotionController.stop();
      _motionStart = _motionTarget = null;
      _stableDriverPos = _displayedDriverPos = target;
      _hasInitialCameraFit = false;
      _fitCamera(target);
      return;
    }
    _motionStart = currentPosition;
    _motionTarget = target;
    _stableDriverPos = targetPosition;
    final trafficSegments = _trafficProgress?.advanceTo(targetPosition);
    if (currentPosition == targetPosition) {
      if (mounted) {
        setState(() {
          _displayedDriverPos = targetPosition;
          if (trafficSegments != null) {
            _visibleTrafficSegments = trafficSegments;
          }
        });
      }
      return;
    }
    if (mounted && trafficSegments != null) {
      setState(() => _visibleTrafficSegments = trafficSegments);
    }
    _driverMotionController.forward(from: 0);
  }

  void _onDriverMotionTick() {
    final from = _motionStart;
    final to = _motionTarget;
    if (!mounted || from == null || to == null) return;
    final progress = _driverMotionController.value;
    _displayedDriverPos = TrackingLocationMotion.interpolate(
      from,
      to,
      progress,
    );
  }

  @override
  Widget build(BuildContext context) {
    final order = widget.order;
    final phase = _phase;
    final returnState = phase.isReturn
        ? ref.watch(trackingOrderReturnProvider(order.id))
        : null;
    final mission = _activeReturn(returnState?.valueOrNull);
    if (phase.isReturn) {
      ref.listen(trackingOrderReturnProvider(order.id), (previous, next) {
        final before = _activeReturn(previous?.valueOrNull);
        final after = _activeReturn(next.valueOrNull);
        if (before?.id == after?.id &&
            before?.destinationLat == after?.destinationLat &&
            before?.destinationLng == after?.destinationLng &&
            before?.routeOriginLat == after?.routeOriginLat &&
            before?.routeOriginLng == after?.routeOriginLng) {
          return;
        }
        setState(_resetRoute);
        unawaited(_loadRoute());
      });
    }
    if (!phase.isReturn && order.driverId != null) {
      final data = ref.watch(orderEtaProvider(order.id)).valueOrNull?.data;
      if (data != null &&
          data['driver_id'] == order.driverId &&
          data['computed_at'] !=
              (_observedEta ?? order.deliveryEtaData)?['computed_at']) {
        _observedEta = data;
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) unawaited(_loadRoute());
        });
      }
    }
    final driverAsync = phase.tracksLiveDriver
        ? ref.watch(assignedDriverProvider(order.id))
        : const AsyncData<DriverModel?>(null);
    final live = phase.tracksLiveDriver
        ? ref.watch(liveDriverLatLngProvider(order.id))
        : null;

    if (phase.tracksLiveDriver && order.driverId != null) {
      ref.watch(
        driverLocationRealtimeProvider((
          driverId: order.driverId!,
          orderId: order.id,
        )),
      );
    }

    if (phase.tracksLiveDriver) {
      ref.listen<AsyncValue<DriverModel?>>(assignedDriverProvider(order.id), (
        prev,
        next,
      ) {
        final d = next.valueOrNull;
        if (d?.currentLat == null || d?.currentLng == null) return;
        if (d!.currentLat == 0 || d.currentLng == 0) return;
        final existing = ref.read(liveDriverLatLngProvider(order.id));
        if (existing == null) {
          ref.read(liveDriverLatLngProvider(order.id).notifier).state = (
            lat: d.currentLat!,
            lng: d.currentLng!,
          );
        }
      });

      ref.listen<({double lat, double lng})?>(
        liveDriverLatLngProvider(order.id),
        (previous, next) {
          if (next == null) return;
          if (_isPublishingPollFallback) return;
          _lastRealtimeAt = DateTime.now();
          final pos = TrackingDriverPositionResolver.resolve(
            live: LatLng(next.lat, next.lng),
            profile: null,
            stable: null,
          );
          if (pos == null) return;
          _animateDriverPosition(pos);
          if (TrackingRouteRefreshPolicy.shouldReload(
            snapshot: _trafficSnapshot,
            current: pos,
            hasDriverOrigin: _routeHasDriverOrigin,
          )) {
            unawaited(_loadRoute(explicitDriverPos: pos));
          }
        },
      );
    }

    final pickupPoint = LatLng(order.pickupLat, order.pickupLng);
    final deliveryPoint = LatLng(order.deliveryLat, order.deliveryLng);
    final returnDestination = mission == null
        ? null
        : LatLng(mission.destinationLat, mission.destinationLng);
    final midPoint = LatLng(
      (order.pickupLat + order.deliveryLat) / 2,
      (order.pickupLng + order.deliveryLng) / 2,
    );

    final resolvedDriverPosition =
        _displayedDriverPos ?? _resolveDriverPos(driverAsync.valueOrNull, live);
    final driverPosition = resolvedDriverPosition;
    final driverBearing = driverPosition == null || _fullRoute == null
        ? null
        : TrackingLocationMotion.projectOntoRoute(
            driverPosition,
            _fullRoute!,
          )?.bearingDegrees;
    final driverPos = phase.visibleDriverPosition(
      latestDriverPosition: driverPosition,
      delivery: deliveryPoint,
      returnDestination: returnDestination,
    );

    // Chỉ cắt snapshot đã chấm màu; GPS không phân loại lại từng đoạn.
    final map = TrackingMapCanvas(
      mapController: _mapController,
      initialCenter: driverPos ?? returnDestination ?? midPoint,
      fullRoute: _fullRoute,
      trafficSegments: _visibleTrafficSegments,
      pickupPoint: pickupPoint,
      deliveryPoint: deliveryPoint,
      isReturn: phase.isReturn,
      returnDestination: returnDestination,
      driverPosition: driverPos,
      driverPositionListenable: phase.tracksLiveDriver
          ? _displayedDriverPosition
          : null,
      driverBearing: driverBearing,
      completed: !phase.tracksLiveDriver,
      isFullscreen: widget.isFullscreen,
      phaseLegend: phase.legend,
      routeLabel: phase.isReturn
          ? mission?.destinationAddress ??
                (returnState?.isLoading == true
                    ? 'Đang tải điểm hoàn hàng…'
                    : 'Chưa tải được điểm hoàn hàng')
          : '${order.pickupAddress} → ${order.deliveryAddress}',
      onOpenFullscreen: () =>
          _openTrackingFullscreen(context, order, widget.trackingCode),
      onCloseFullscreen: () => Navigator.of(context).pop(),
    );

    if (widget.isFullscreen) {
      return Scaffold(body: map);
    }

    return Container(
      height: widget.height,
      decoration: BoxDecoration(
        color: SoftMinimalismColors.tint,
        borderRadius: AppRadius.lg,
        border: Border.all(color: SoftMinimalismColors.outline),
      ),
      clipBehavior: Clip.antiAlias,
      child: map,
    );
  }
}
