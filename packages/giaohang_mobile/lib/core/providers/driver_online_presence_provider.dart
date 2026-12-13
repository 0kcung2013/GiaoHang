import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:geolocator/geolocator.dart';

import '../location/location_ingest_config.dart';
import '../location/driver_arrival_fix.dart';
import '../location/driver_location_producer_policy.dart';
import '../location/driver_presence_session.dart';
import '../location/physical_gps_policy.dart';
import '../services/location_service.dart';
import 'customer_providers.dart';
import 'location_providers.dart';

final driverAvailabilityRealtimeProvider = Provider.autoDispose
    .family<void, String>((ref, userId) {
      final driver = driverByUserIdProvider(userId);
      var disposed = false;
      final unsubscribe = ref
          .watch(realtimeServiceProvider)
          .subscribeToDriverAvailability(
            userId,
            onAvailability: (isAvailable) {
              if (!disposed &&
                  ref.read(driver).valueOrNull?.isAvailable != isAvailable) {
                ref.invalidate(driver);
              }
            },
            // Recover changes missed while this channel was disconnected.
            onSubscribed: () {
              if (!disposed) ref.invalidate(driver);
            },
          );
      ref.onDispose(() {
        disposed = true;
        unsubscribe();
      });
    });

// A late disposal of idle discovery cannot stop the active-delivery subscriber.
final driverOnlineLocationServiceProvider =
    Provider.autoDispose<LocationService>((ref) {
      final service = LocationIngestConfig.adaptiveGps
          ? LocationService(
              androidInterval: LocationIngestConfig.movingInterval,
            )
          : LocationService();
      ref.onDispose(service.dispose);
      return service;
    });

final driverPresenceSessionProvider = Provider.autoDispose
    .family<DriverPresenceSession, String>((ref, profileId) {
      final mode = ref.watch(driverLocationModeProvider);
      final ingest = ref.watch(locationIngestServiceProvider);
      final location = ref.watch(driverOnlineLocationServiceProvider);
      Future<bool?> send(
        Position p, {
        required bool moving,
        required bool force,
      }) => ingest.ingestOnlinePresence(
        driverProfileId: profileId,
        lat: p.latitude,
        lng: p.longitude,
        accuracy: p.accuracy,
        capturedAt: p.timestamp,
        heading: p.heading,
        speed: p.speed,
        isWeb: location.isWeb,
        coordinateSpace: mode.rawGpsCoordinateSpace,
        moving: moving,
        force: force,
      );
      final session = DriverPresenceSession(
        location: location,
        publishMoving: LocationIngestConfig.adaptiveGps
            ? (p, force) => send(p, moving: true, force: force)
            : null,
        publish: (p) => send(p, moving: false, force: true),
        onPosition: (p) {
          ref.read(locationServiceProvider).rememberOnlinePosition(p);
          final point = ingest.resolveCoordinates(
            coordinateSpace: mode.rawGpsCoordinateSpace,
            lat: p.latitude,
            lng: p.longitude,
          );
          ref.read(driverPhysicalPositionProvider.notifier).state = point;
          if (PhysicalGpsPolicy.accepts(
            now: DateTime.now(),
            capturedAt: p.timestamp,
            accuracy: p.accuracy,
          )) {
            ref
                .read(driverArrivalFixProvider.notifier)
                .state = DriverArrivalFix(
              position: point,
              capturedAt: p.timestamp,
              accuracy: p.accuracy,
              mode: mode,
              simulated: mode != DriverLocationMode.deviceGps,
            );
          }
        },
      );
      ref.onDispose(session.dispose);
      // Starting on listen keeps provider construction free of state mutations.
      Future.microtask(session.start);
      return session;
    });

final driverOnlinePresenceProvider = StreamProvider.autoDispose
    .family<DriverPresenceStatus, String>((ref, profileId) async* {
      final session = ref.watch(driverPresenceSessionProvider(profileId));
      yield session.status;
      yield* session.changes;
    });
