import 'dart:async';
import 'package:flutter/widgets.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/providers/location_providers.dart';
import '../../../../core/providers/driver_position_publisher_provider.dart';
import '../../../../core/location/driver_foreground_location_service.dart';
import '../../../../core/location/location_ingest_config.dart';
import '../../../../core/location/driver_active_delivery_tracking_policy.dart';

/// Giữ mẫu mô phỏng khi đóng map; GPS thực thuộc Driver Shell.
class DriverOrderLocationHeartbeat extends ConsumerStatefulWidget {
  const DriverOrderLocationHeartbeat({
    required this.orderId,
    required this.driverProfileId,
    required this.driverUserId,
    this.trafficDemoKey,
    this.demoEmail,
    super.key,
  });
  final String orderId;
  final String driverProfileId;
  final String driverUserId;
  final String? trafficDemoKey;
  final String? demoEmail;
  @override
  ConsumerState<DriverOrderLocationHeartbeat> createState() =>
      _DriverOrderLocationHeartbeatState();
}

class _DriverOrderLocationHeartbeatState
    extends ConsumerState<DriverOrderLocationHeartbeat> {
  Timer? _timer;
  bool _pending = false;
  bool _usingRouteSimulation = false;
  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(
      LocationIngestConfig.adaptiveGps
          ? LocationIngestConfig.stoppedInterval
          : const Duration(seconds: 15),
      (_) => unawaited(_sample()),
    );
    WidgetsBinding.instance.addPostFrameCallback((_) => unawaited(_sample()));
  }

  @override
  void didUpdateWidget(covariant DriverOrderLocationHeartbeat oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.orderId != widget.orderId ||
        oldWidget.trafficDemoKey != widget.trafficDemoKey) {
      WidgetsBinding.instance.addPostFrameCallback((_) => unawaited(_sample()));
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  Future<void> _sample() async {
    if (!mounted ||
        _pending ||
        ref.read(activeDriverNavigationOrderProvider) != null) {
      return;
    }
    final orderId = widget.orderId;
    final trafficDemoKey = widget.trafficDemoKey;
    final mode = ref.read(driverLocationModeProvider);
    _pending = true;
    try {
      if (DriverActiveDeliveryTrackingPolicy.usesRouteSimulation(
        isWeb: kIsWeb,
        locationMode: mode,
        isTrafficDemo: trafficDemoKey != null,
      )) {
        if (!_usingRouteSimulation) {
          await DriverForegroundLocationService.stop();
          _usingRouteSimulation = true;
        }
        if (!mounted ||
            widget.orderId != orderId ||
            widget.trafficDemoKey != trafficDemoKey ||
            ref.read(activeDriverNavigationOrderProvider) != null) {
          return;
        }
        final userId = widget.driverUserId;
        final publisher = ref.read(driverPositionPublisherProvider);
        await publisher.restoreLatest(
          driverUserId: userId,
          orderId: orderId,
          trafficDemoKey: trafficDemoKey,
        );
        if (!mounted ||
            widget.orderId != orderId ||
            widget.driverUserId != userId ||
            widget.trafficDemoKey != trafficDemoKey ||
            ref.read(activeDriverNavigationOrderProvider) != null) {
          return;
        }
        final fix = publisher.stationarySimulationFix(
          demoEmail: widget.demoEmail,
          trafficDemoKey: trafficDemoKey,
        );
        if (fix == null) return;
        await publisher.publish(
          driverProfileId: widget.driverProfileId,
          driverUserId: userId,
          orderId: orderId,
          fix: fix,
        );
      }
    } catch (error) {
      debugPrint('[DriverMonitoring] heartbeat pending: $error');
    } finally {
      _pending = false;
    }
  }

  @override
  Widget build(BuildContext context) => const SizedBox.shrink();
}
