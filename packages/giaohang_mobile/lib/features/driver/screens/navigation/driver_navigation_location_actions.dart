part of 'driver_navigation_screen.dart';

extension _DriverNavigationLocationActions on _DriverNavigationScreenState {
  bool get _hasFreshDriverFix =>
      ref
          .read(driverArrivalFixProvider)
          ?.canRestore(
            now: DateTime.now(),
            currentMode: ref.read(driverLocationModeProvider),
            currentTrafficDemoKey: _currentOrder.trafficDemoKey,
          ) ??
      false;

  Future<void> _seedDriverPosition() async {
    final order = _currentOrder;
    final id = order.driverId;
    final publisher = ref.read(driverPositionPublisherProvider);
    final user = _authenticatedUser;
    if (id != null && id.isNotEmpty && (user == null || user.id == id)) {
      await publisher.restoreLatest(
        driverUserId: id,
        orderId: order.id,
        trafficDemoKey: order.trafficDemoKey,
      );
    }
    if (!mounted ||
        _currentOrder.id != order.id ||
        ref.read(driverPhysicalPositionProvider) != null) {
      return;
    }
    if (id != null && id.isNotEmpty) {
      try {
        final driver = await ref.read(driverByUserIdProvider(id).future);
        if (!mounted || _currentOrder.id != order.id) return;
        if (driver?.currentLat != null && driver?.currentLng != null) {
          publisher.seedLastKnown(
            LatLng(driver!.currentLat!, driver.currentLng!),
          );
        }
      } catch (_) {
        /* GPS stream may still supply the first capture. */
      }
    }
    if (!mounted ||
        _currentOrder.id != order.id ||
        ref.read(driverPhysicalPositionProvider) != null) {
      return;
    }
    final mode = ref.read(driverLocationModeProvider);
    if (mode == DriverLocationMode.demoHcm) {
      final point = mode.resolveRawGps(
        email: _authenticatedUser?.email,
        lat: 0,
        lng: 0,
      );
      if (point.latitude != 0 || point.longitude != 0) {
        publisher.seedLastKnown(point);
      }
    }
  }

  void _restoreNavSession() {
    final saved = ref.read(driverNavSessionsProvider)[_currentOrder.id];
    _driverPos = ref.read(driverPhysicalPositionProvider);
    if (saved == null || saved.status == 'returning') return;
    if (!saved.canRestoreFor(
      activeOrderId: _currentOrder.id,
      activeStatus: _currentOrder.status,
      activeLocationMode: ref.read(driverLocationModeProvider),
    )) {
      return;
    }
    _pickupConfirmed =
        _currentOrder.status == 'picking_up' &&
        (saved.pickupConfirmed || _currentOrder.actualPickedUpAt != null);
    _simulationRequested =
        _usesRouteSimulation && saved.movementRunning && _hasFreshDriverFix;
    // Coordinates, arrival and route index belong to a past route, not this driver fix.
    _simRouteIndex = 0;
    _restoreArrivalFromDriverFix();
  }

  void _restoreArrivalFromDriverFix() {
    final current = ref.read(driverPhysicalPositionProvider);
    final fix = ref.read(driverArrivalFixProvider);
    _driverPos = current;
    final target = DeliveryMapUtils.nextTarget(
      status: _currentOrder.status,
      pickupLat: _currentOrder.pickupLat,
      pickupLng: _currentOrder.pickupLng,
      deliveryLat: _currentOrder.deliveryLat,
      deliveryLng: _currentOrder.deliveryLng,
    );
    _arrivedAtTarget =
        _ownsDeliveryNavigation &&
        current != null &&
        fix != null &&
        _hasFreshDriverFix &&
        DriverArrivalPolicy.isWithinArrivalRadius(
          current: fix.position,
          target: target,
        ) &&
        DriverArrivalPolicy.isWithinArrivalRadius(
          current: current,
          target: target,
        );
    _routeCompleted =
        _usesRouteSimulation &&
        _arrivedAtTarget &&
        (_routeCompleted ||
            (ref.read(driverNavSessionsProvider)[_currentOrder.id]?.status ==
                    _currentOrder.status &&
                ref
                        .read(driverNavSessionsProvider)[_currentOrder.id]
                        ?.routeCompleted ==
                    true));
    if (_routeCompleted) _simulationRequested = false;
  }

  void _applySharedPosition(LatLng? position) {
    if (!mounted) return;
    final previous = _driverPos;
    final wasArrived = _arrivedAtTarget;
    _restoreArrivalFromDriverFix();
    _updateUi(() => _driverPos = position);
    if (position == null) return;
    final route = _routePoints;
    final offRoute =
        route != null &&
        DriverNavigationRouteLogic.distanceFromRoute(route, position) > 60;
    if (offRoute) {
      _routePoints = null;
      _navigationSteps = const [];
      _totalDistance = null;
      _totalDuration = null;
      _lastRouteStatus = null;
    }
    if (_navigationOwner.state == _currentOrder.id) {
      final fix = ref.read(driverArrivalFixProvider);
      if (fix != null && _hasFreshDriverFix) {
        _observeEtaDeparture(
          position,
          fix.simulated
              ? DriverPositionSource.simulation
              : DriverPositionSource.deviceGps,
          fix.capturedAt,
          fix.accuracy,
        );
      }
      _persistNavSession();
      _advanceNavigationStep(position);
      _followCamera(
        position,
        force: previous == null || (!wasArrived && _arrivedAtTarget),
      );
      if (!_isRouting && (_routePoints == null || offRoute)) {
        unawaited(_loadRoute());
      }
    }
  }

  void _persistNavSession() {
    if (_exitingForOrderCancellation || !_ownsDeliveryNavigation) return;
    final pos = _driverPos;
    if (pos == null) return;
    final snapshot = DriverNavSession(
      orderId: _currentOrder.id,
      status: _currentOrder.status,
      lat: pos.latitude,
      lng: pos.longitude,
      arrivedAtTarget: _arrivedAtTarget,
      routeCompleted: _routeCompleted,
      pickupConfirmed: _pickupConfirmed,
      simRouteIndex: 0,
      movementRunning: _canSimulateMovement,
      locationMode: _navigationLocationMode.state,
      updatedAt: DateTime.now(),
    );
    Future<void>(() async {
      if (_navSessionsNotifier.mounted) {
        await _navSessionsNotifier.upsert(snapshot);
      }
    });
  }

  Future<void> _onDriverMoved(
    LatLng newPos, {
    required DriverPositionSource source,
    bool forceSync = false,
    DateTime? gpsTimestamp,
    double? gpsAccuracy,
  }) async {
    if (!mounted ||
        !_ownsDeliveryNavigation ||
        _navigationOwner.state != _currentOrder.id) {
      return;
    }
    if (source == DriverPositionSource.simulation && !_canSimulateMovement) {
      return;
    }
    DriverArrivalFix? fix;
    if (source == DriverPositionSource.simulation) {
      fix = DriverArrivalFix(
        position: newPos,
        capturedAt: DateTime.now(),
        accuracy: 0,
        mode: ref.read(driverLocationModeProvider),
        simulated: true,
        trafficDemoKey: _currentOrder.trafficDemoKey,
      );
    } else if (source == DriverPositionSource.deviceGps &&
        gpsTimestamp != null &&
        gpsAccuracy != null) {
      fix = DriverArrivalFix(
        position: newPos,
        capturedAt: gpsTimestamp,
        accuracy: gpsAccuracy,
        mode: ref.read(driverLocationModeProvider),
      );
    } else if (forceSync && _usesRouteSimulation) {
      fix = ref
          .read(driverPositionPublisherProvider)
          .stationarySimulationFix(
            trafficDemoKey: _currentOrder.trafficDemoKey,
          );
    }
    if (fix != null && _currentOrder.driverId != null) {
      final accepted = await ref
          .read(driverPositionPublisherProvider)
          .publish(
            fix: fix,
            driverUserId: _currentOrder.driverId!,
            orderId: _currentOrder.id,
            force: forceSync,
            speedKmh: fix.simulated ? _movementSpeedKmh : null,
          );
      if (!accepted && forceSync) throw StateError('DELIVERY_LOCATION_STALE');
    }
    if (!mounted) return;
    _applySharedPosition(ref.read(driverPhysicalPositionProvider));
  }

  void _startSimulation() {
    _simTimer?.cancel();
    if (!_canSimulateMovement) return;
    final points = _routePoints;
    final position = _driverPos;
    if (points == null || points.length < 2 || position == null) {
      debugPrint(
        '[SIM] Cannot start simulation: _routePoints is null or too short',
      );
      return;
    }

    _simRouteIndex = DeliveryMapUtils.nextRouteVertexIndex(
      route: points,
      current: position,
    );

    debugPrint(
      '[SIM] Starting simulation points=${points.length} '
      'fromIndex=$_simRouteIndex',
    );

    _simTimer = Timer.periodic(_DriverNavigationScreenState._simulationTick, (
      timer,
    ) {
      if (!mounted) {
        timer.cancel();
        return;
      }
      if (!_canSimulateMovement) {
        timer.cancel();
        _persistNavSession();
        return;
      }
      final pts = _routePoints;
      if (pts == null) {
        return;
      }
      final current = _driverPos;
      if (current == null) {
        return;
      }
      final profile = _routeSpeedProfile;
      final step = DriverNavigationMotion.advanceAlongRoute(
        route: pts,
        current: current,
        nextRouteIndex: _simRouteIndex,
        maxDistanceMeters:
            (profile?.metersForDuration(
                  current,
                  _DriverNavigationScreenState._simulationTick,
                ) ??
                DriverNavigationMotion.defaultSimulationSpeedKmh /
                    3.6 *
                    _DriverNavigationScreenState
                        ._simulationTick
                        .inMilliseconds /
                    1000) *
            (profile?.geometryScale ?? 1),
      );
      _simRouteIndex = step.nextRouteIndex;
      unawaited(
        _onDriverMoved(
          step.position,
          source: DriverPositionSource.simulation,
          forceSync: step.reachedEnd,
        ).catchError((Object error) {
          debugPrint('[SIM] Location sync pending: $error');
        }),
      );
      if (step.reachedEnd) {
        timer.cancel();
        _updateUi(() {
          _simulationRequested = false;
          _routeCompleted =
              _arrivedAtTarget &&
              ref.read(driverPhysicalPositionProvider) == step.position;
        });
        _persistNavSession();
        debugPrint('[SIM] Reached end of simulation route');
      }
    });
  }

  void _startSimulationFromMap() {
    if (!_usesRouteSimulation ||
        !_ownsDeliveryNavigation ||
        !DriverDeliveryWorkflow.canSimulateMovement(
          status: _currentOrder.status,
          pickupConfirmed: _pickupConfirmed,
          arrivedAtTarget: _arrivedAtTarget,
          routeCompleted: _routeCompleted,
        ) ||
        _routePoints == null ||
        _routePoints!.length < 2) {
      return;
    }
    // A map opened above this screen may have cleared ownership on dispose.
    // An explicit Start resumes publishing for the visible order.
    ref.read(driverPriorityOrderIdProvider.notifier).state = _currentOrder.id;
    _navigationOwner.state = _currentOrder.id;
    _updateUi(() => _simulationRequested = true);
    _persistNavSession();
    _startSimulation();
  }

  void _stopSimulationFromMap() {
    _simTimer?.cancel();
    _updateUi(() => _simulationRequested = false);
    _persistNavSession();
    final point = _driverPos;
    if (point != null) {
      unawaited(
        _onDriverMoved(
          point,
          source: DriverPositionSource.restoredSession,
          forceSync: true,
        ),
      );
    }
  }

  Future<void> _resumeAfterReturnCancelled(
    ReturnRedeliveryResult result,
  ) async {
    _simTimer?.cancel();
    _simulationRequested = false;
    _updateUi(() {
      _currentOrder = result.order;
      _driverPos = ref.read(driverPhysicalPositionProvider);
      _arrivedAtTarget = false;
      _routeCompleted = false;
      _pickupConfirmed = false;
      _lastRouteStatus = null;
      _routePoints = null;
      _simRouteIndex = 0;
    });
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _navigationOwner.state = _currentOrder.id;
    });
    _persistNavSession();
    if (mounted) await _loadRoute();
  }
}
