import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:latlong2/latlong.dart';

import '../location/driver_arrival_fix.dart';
import '../location/driver_latest_fix_store.dart';
import '../location/driver_location_producer_policy.dart';
import '../location/driver_workload_policy.dart';
import 'customer_providers.dart';
import 'driver_task_priority_provider.dart';
import 'location_providers.dart';

final driverPositionPublisherProvider = Provider(DriverPositionPublisher.new);

/// Một vị trí vật lý cho tài xế; tuyến đường không được sửa mẫu này.
class DriverPositionPublisher {
  DriverPositionPublisher(this.ref) {
    ref.onDispose(() => _disposed = true);
  }

  final Ref ref;
  final _store = DriverLatestFixStore();
  Future<void> _pending = Future<void>.value();
  Future<void> _pendingSave = Future<void>.value();
  ({String userId, DriverArrivalFix fix})? _lastSaved;
  bool _disposed = false;

  Future<void> restoreLatest({
    required String driverUserId,
    required String orderId,
    String? trafficDemoKey,
  }) async {
    if (ref.read(driverArrivalFixProvider) != null) return;
    final fix = await _store.load(driverUserId);
    if (_disposed ||
        fix == null ||
        ref.read(driverArrivalFixProvider) != null) {
      return;
    }

    final ownerId =
        ref.read(activeDriverNavigationOrderProvider) ??
        ref.read(driverLocationOwnerProvider(driverUserId))?.id;
    if (ownerId != orderId ||
        !fix.canRestore(
          now: DateTime.now(),
          currentMode: ref.read(driverLocationModeProvider),
          currentTrafficDemoKey: trafficDemoKey,
        )) {
      return;
    }
    _remember(fix);
  }

  DriverArrivalFix? stationarySimulationFix({String? trafficDemoKey}) {
    final current = ref.read(driverPhysicalPositionProvider);
    final fix = ref.read(driverArrivalFixProvider);
    if (current == null ||
        fix == null ||
        fix.trafficDemoKey != trafficDemoKey) {
      return null;
    }
    return fix.sampleStationarySimulation(
      current: current,
      currentMode: ref.read(driverLocationModeProvider),
      now: DateTime.now(),
    );
  }

  void _remember(DriverArrivalFix fix) {
    ref.read(driverArrivalFixProvider.notifier).state = fix;
    ref.read(driverPhysicalPositionProvider.notifier).state = fix.position;
  }

  Future<void> _saveLatest(
    String userId,
    DriverArrivalFix fix, {
    required bool force,
  }) {
    final last = _lastSaved;
    if (!force &&
        last != null &&
        last.userId == userId &&
        last.fix.mode == fix.mode &&
        last.fix.trafficDemoKey == fix.trafficDemoKey &&
        last.fix.simulated == fix.simulated &&
        fix.capturedAt.difference(last.fix.capturedAt) <
            const Duration(seconds: 5)) {
      return _pendingSave;
    }
    _lastSaved = (userId: userId, fix: fix);
    return _pendingSave = _pendingSave.then((_) => _store.save(userId, fix));
  }

  void seedLastKnown(LatLng position) {
    if (ref.read(driverPhysicalPositionProvider) == null &&
        position.latitude.isFinite &&
        position.longitude.isFinite &&
        position.latitude.abs() <= 90 &&
        position.longitude.abs() <= 180) {
      ref.read(driverPhysicalPositionProvider.notifier).state = position;
    }
  }

  Future<bool> publish({
    required DriverArrivalFix fix,
    required String driverUserId,
    String? driverProfileId,
    String? orderId,
    double? speedKmh,
    bool force = false,
  }) async {
    final mode = ref.read(driverLocationModeProvider);
    if (!fix.canRestore(
      now: DateTime.now(),
      currentMode: mode,
      currentTrafficDemoKey: fix.trafficDemoKey,
    )) {
      return false;
    }
    final previous = ref.read(driverArrivalFixProvider);
    if (previous != null &&
        previous.mode == mode &&
        fix.capturedAt.isBefore(previous.capturedAt)) {
      return false;
    }
    final owner = ref.read(driverLocationOwnerProvider(driverUserId));
    if (fix.simulated && owner != null && orderId != owner.id) return false;

    _remember(fix);
    final saved = _saveLatest(driverUserId, fix, force: force);
    final primaryId = orderId ?? owner?.id;
    if (primaryId == null) {
      await saved;
      return true;
    }
    final orders =
        ref.read(driverOrdersProvider(driverUserId)).valueOrNull ?? [];
    final recipients = <String>{
      primaryId,
      for (final o in orders)
        if (o.driverId == driverUserId &&
            (DriverWorkloadPolicy.isWorking(o) || o.isRecipientHeld))
          o.id,
    };
    final send = _pending.then((_) async {
      final latest = ref.read(driverArrivalFixProvider);
      final superseded = latest?.capturedAt.isAfter(fix.capturedAt) ?? false;
      if (!force && superseded) {
        return;
      }
      final outgoing =
          force && superseded && latest != null && latest.mode == mode
          ? latest
          : fix;
      await ref
          .read(locationIngestServiceProvider)
          .ingest(
            driverProfileId: driverProfileId,
            driverUserId: driverUserId,
            orderId: primaryId,
            lat: outgoing.position.latitude,
            lng: outgoing.position.longitude,
            accuracy: outgoing.accuracy,
            capturedAt: outgoing.capturedAt,
            speed: speedKmh == null ? null : speedKmh / 3.6,
            prioritySync: true,
            force: force,
            coordinateSpace: LocationIngestCoordinateSpace.mapCoordinates,
          );
      if (ref
              .read(driverArrivalFixProvider)
              ?.capturedAt
              .isAfter(outgoing.capturedAt) ??
          false) {
        return;
      }
      final realtime = ref.read(realtimeServiceProvider);
      await Future.wait([
        for (final id in recipients)
          realtime.broadcastDriverLocation(
            orderId: id,
            lat: outgoing.position.latitude,
            lng: outgoing.position.longitude,
            speedKmh: speedKmh,
            sampledAt: outgoing.capturedAt,
          ),
      ]);
    });
    _pending = send.catchError((Object _) {});
    await Future.wait([send, saved]);
    return true;
  }
}
