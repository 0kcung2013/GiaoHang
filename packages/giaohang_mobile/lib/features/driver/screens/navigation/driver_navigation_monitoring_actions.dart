part of 'driver_navigation_screen.dart';

extension _DriverNavigationMonitoringActions on _DriverNavigationScreenState {
  Future<void> _publishMonitoringHeartbeat() async {
    if (!mounted ||
        _navigationOwner.state != _currentOrder.id ||
        _monitoringHeartbeatPending ||
        _exitingForOrderCancellation ||
        _authenticatedUser == null) {
      return;
    }
    // Real GPS is owned by Driver Shell, regardless of the displayed order.
    if (!_usesRouteSimulation) return;
    _monitoringHeartbeatPending = true;
    try {
      final order = _currentOrder;
      final driverId = order.driverId;
      final publisher = ref.read(driverPositionPublisherProvider);
      final fix = publisher.stationarySimulationFix(
        trafficDemoKey: order.trafficDemoKey,
      );
      if (fix == null || driverId == null) return;
      await publisher.publish(
        driverUserId: driverId,
        orderId: order.id,
        speedKmh: _movementSpeedKmh,
        fix: fix,
      );
    } finally {
      _monitoringHeartbeatPending = false;
    }
  }

  Future<void> _recoverMonitoringGps() async {
    if (_usesRouteSimulation) {
      await _publishMonitoringHeartbeat();
    } else {
      final position = await ref
          .read(locationServiceProvider)
          .getCurrentPosition();
      if (position == null) throw StateError('LOCATION_PERMISSION_REQUIRED');
      if (!mounted) return;
      await _onDriverMoved(
        LatLng(position.latitude, position.longitude),
        source: DriverPositionSource.deviceGps,
        gpsTimestamp: position.timestamp,
        gpsAccuracy: position.accuracy,
        forceSync: true,
      );
    }
    if (mounted) ref.invalidate(driverMonitoringProvider(_currentOrder.id));
  }

  Future<void> _handleMonitoringRelease(String? ticketId) async {
    if (_exitingForOrderCancellation || !mounted) return;
    _exitingForOrderCancellation = true;
    _simTimer?.cancel();
    _routeRefreshTimer?.cancel();
    _monitoringHeartbeatTimer?.cancel();
    if (!mounted) return;
    await handleDriverMonitoringRelease(
      context,
      ref,
      orderId: _currentOrder.id,
      userId: _authenticatedUser!.id,
      ticketId: ticketId,
    );
  }
}
