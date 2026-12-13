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
        demoEmail: _authenticatedUser?.email,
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
