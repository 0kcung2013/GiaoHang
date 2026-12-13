import 'dart:async';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:device_preview/device_preview.dart';
import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart' show RealtimeChannel;
import 'package:flutter/rendering.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:latlong2/latlong.dart';
import 'package:giaohang_domain/giaohang_domain.dart';
import 'package:giaohang_design/giaohang_design.dart';
import 'package:giaohang_mobile/core/location/driver_location_producer_policy.dart';
import 'package:giaohang_mobile/core/location/driver_presence_session.dart';
import 'package:giaohang_mobile/core/location/location_ingest_service.dart';
import 'package:giaohang_mobile/core/models/order_model.dart';
import 'package:giaohang_mobile/core/providers/customer_providers.dart';
import 'package:giaohang_mobile/core/providers/driver_online_presence_provider.dart';
import 'package:giaohang_mobile/core/services/realtime_service.dart';
import 'package:giaohang_mobile/features/driver/screens/home/driver_home_strings.dart';
import 'package:giaohang_mobile/features/driver/screens/widgets/driver_cold_start_gate.dart';
import 'package:giaohang_mobile/features/driver/screens/widgets/driver_online_presence_host.dart';
import 'package:giaohang_mobile/features/driver/violations/driver_violation_repository.dart';
import 'package:giaohang_mobile/features/driver/violations/driver_violations_screen.dart';

import 'driver_presence_session_test.dart' show Gps, fix;
import 'helpers/utraffic_capture_fonts.dart';

class _Transport implements LocationIngestService {
  int calls = 0;
  bool available = true;
  @override
  LatLng resolveCoordinates({
    required LocationIngestCoordinateSpace coordinateSpace,
    required double lat,
    required double lng,
  }) => LatLng(lat, lng);
  @override
  Future<bool> ingestOnlinePresence({
    String? driverProfileId,
    String? driverUserId,
    required double lat,
    required double lng,
    double? heading,
    double? speed,
    double? accuracy,
    DateTime? capturedAt,
    bool isWeb = false,
    bool moving = false,
    bool force = true,
    LocationIngestCoordinateSpace coordinateSpace =
        LocationIngestCoordinateSpace.rawGps,
  }) async {
    calls++;
    return available;
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _AvailabilityChannel implements RealtimeService {
  late ValueChanged<bool> availabilityChanged;
  late VoidCallback subscribed;
  bool closed = false;
  int subscriptions = 0;

  @override
  VoidCallback subscribeToDriverAvailability(
    String userId, {
    required ValueChanged<bool> onAvailability,
    required VoidCallback onSubscribed,
  }) {
    subscriptions++;
    availabilityChanged = onAvailability;
    subscribed = onSubscribed;
    return () => closed = true;
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _ViolationSummary implements DriverViolationRepository {
  int reads = 0;

  @override
  RealtimeChannel? watchRecoveries(void Function() refresh) => null;

  @override
  Future<({List<ViolationRow> items, int points, int total})> fetch({
    String? id,
    int offset = 0,
  }) async {
    reads++;
    return (items: <ViolationRow>[], points: 0, total: 0);
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  setUpAll(prepareUtrafficCaptureFonts);

  testWidgets('Realtime profile refresh keeps the violations tab mounted', (
    tester,
  ) async {
    final availability = _AvailabilityChannel();
    final profileReads = <Completer<DriverModel?>>[];
    final violations = _ViolationSummary();
    final profile = DriverModel(
      id: 'profile',
      userId: 'driver',
      isAvailable: false,
      updatedAt: DateTime.now(),
      totalDeliveries: 0,
    );
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          realtimeServiceProvider.overrideWithValue(availability),
          driverByUserIdProvider('driver').overrideWith((_) {
            final response = Completer<DriverModel?>();
            profileReads.add(response);
            return response.future;
          }),
          driverOrdersProvider('driver').overrideWith((_) => Stream.value([])),
          driverViolationRepositoryProvider.overrideWithValue(violations),
        ],
        child: const MaterialApp(
          home: Scaffold(
            body: DriverColdStartGate(
              userId: 'driver',
              child: DriverOnlinePresenceHost(
                userId: 'driver',
                child: DriverViolationsContent(),
              ),
            ),
          ),
        ),
      ),
    );
    final preparing = find.text(DriverHomeStrings.coldStartLoading);
    final summary = find.text('0 điểm còn hiệu lực');
    expect(preparing, findsOneWidget);
    profileReads.single.complete(profile);
    await tester.pumpAndSettle();
    expect(summary, findsOneWidget);

    for (final reconnect in [false, true]) {
      availability.subscribed();
      await tester.pump();
      await tester.pump();
      expect(preparing, findsNothing);
      expect(summary, findsOneWidget);
      if (reconnect) {
        profileReads.last.completeError(StateError('Temporary network error'));
      } else {
        profileReads.last.complete(profile);
      }
      await tester.pumpAndSettle();
      expect(summary, findsOneWidget);
    }
    expect(availability.subscriptions, 1);
    expect(profileReads, hasLength(3));
    expect(violations.reads, 1);
  });

  testWidgets(
    'session survives tab content errors; resume syncs; active task stops only idle GPS',
    (tester) async {
      final gps = Gps(() async => fix(DateTime.now()));
      final transport = _Transport();
      final orders = StreamController<List<OrderModel>>();
      final availability = _AvailabilityChannel();
      var isAvailable = true;
      var profileReads = 0;
      final container = ProviderContainer(
        overrides: [
          realtimeServiceProvider.overrideWithValue(availability),
          driverOnlineLocationServiceProvider.overrideWithValue(gps),
          locationIngestServiceProvider.overrideWithValue(transport),
          driverByUserIdProvider('driver').overrideWith((_) async {
            profileReads++;
            return DriverModel(
              id: 'profile',
              userId: 'driver',
              isAvailable: isAvailable,
              updatedAt: DateTime.now(),
              totalDeliveries: 0,
            );
          }),
          driverOrdersProvider('driver').overrideWith((_) => orders.stream),
        ],
      );
      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: const MaterialApp(
            home: Scaffold(
              body: DriverOnlinePresenceHost(
                userId: 'driver',
                child: Text('Lỗi tải danh sách đơn'),
              ),
            ),
          ),
        ),
      );
      await tester.pump();
      expect(gps.tracking, isFalse);
      expect(transport.calls, 0);
      orders.addError(StateError('orders temporarily unavailable'));
      await tester.pump();
      await tester.pump();
      await tester.pump();
      expect(transport.calls, greaterThanOrEqualTo(1));
      expect(gps.tracking, isTrue);
      orders.add([]);
      await tester.pump();
      expect(find.text('Chưa sẵn sàng nhận đơn'), findsNothing);
      final beforeResume = transport.calls;
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await tester.pump();
      await tester.pump();
      expect(transport.calls, greaterThan(beforeResume));
      orders.add([
        OrderModel.fromJson({
          'id': 'task',
          'driver_id': 'driver',
          'customer_id': 'customer',
          'status': 'assigned',
          'pickup_address': 'Lấy',
          'delivery_address': 'Giao',
          'pickup_lat': 10.8,
          'pickup_lng': 106.7,
          'delivery_lat': 10.81,
          'delivery_lng': 106.71,
          'created_at': DateTime.now().toIso8601String(),
          'updated_at': DateTime.now().toIso8601String(),
        }),
      ]);
      await tester.pump();
      await tester.pump();
      await tester.pumpAndSettle();
      expect(gps.tracking, isFalse);
      orders.add([]);
      await tester.pump();
      await tester.pump();
      await tester.pump();
      expect(gps.tracking, isTrue);
      expect(gps.starts, 2);
      final readsBeforeGpsUpdate = profileReads;
      availability.availabilityChanged(true);
      await tester.pump();
      expect(profileReads, readsBeforeGpsUpdate);

      isAvailable = false;
      availability.availabilityChanged(false);
      await tester.pumpAndSettle();
      expect(gps.tracking, isFalse);
      expect(
        container.read(driverByUserIdProvider('driver')).value?.isAvailable,
        isFalse,
      );

      isAvailable = true;
      availability.subscribed();
      await tester.pumpAndSettle();
      expect(gps.tracking, isTrue);

      final beforeMissedOffline = transport.calls;
      isAvailable = false;
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await tester.pumpAndSettle();
      expect(gps.tracking, isFalse);
      expect(transport.calls, beforeMissedOffline);

      await tester.pumpWidget(const SizedBox.shrink());
      container.dispose();
      expect(availability.closed, isTrue);
      availability.availabilityChanged(false);
      unawaited(orders.close());
    },
  );

  for (final size in [
    const Size(320, 568),
    Devices.android.samsungGalaxyS20.screenSize,
    const Size(1024, 768),
  ]) {
    testWidgets('GPS statuses never insert banners or shift content at $size', (
      tester,
    ) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = size;
      addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.view.resetPhysicalSize);
      const contentKey = ValueKey('driver-tab-content');

      for (final status in [
        DriverPresenceStatus.gpsTimedOut,
        ...DriverPresenceStatus.values.where(
          (value) => value != DriverPresenceStatus.gpsTimedOut,
        ),
      ]) {
        final gps = Gps(() async => null);
        final session = DriverPresenceSession(
          location: gps,
          publish: (_) async => false,
          onPosition: (_) {},
        )..status = status;
        final container = ProviderContainer(
          overrides: [
            driverAvailabilityRealtimeProvider('driver').overrideWith((_) {}),
            driverByUserIdProvider('driver').overrideWith(
              (_) async => DriverModel(
                id: 'profile',
                userId: 'driver',
                isAvailable: true,
                updatedAt: DateTime.now(),
                totalDeliveries: 0,
              ),
            ),
            driverOrdersProvider(
              'driver',
            ).overrideWith((_) => Stream.value([])),
            driverPresenceSessionProvider(
              'profile',
            ).overrideWith((_) => session),
          ],
        );
        final boundary = GlobalKey();
        await tester.pumpWidget(
          UncontrolledProviderScope(
            key: ValueKey(status),
            container: container,
            child: MaterialApp(
              home: MediaQuery(
                data: MediaQueryData(
                  size: size,
                  textScaler: const TextScaler.linear(1.6),
                ),
                child: RepaintBoundary(
                  key: boundary,
                  child: Scaffold(
                    backgroundColor: AppColors.bgLight,
                    body: DriverOnlinePresenceHost(
                      userId: 'driver',
                      child: SizedBox.expand(
                        key: contentKey,
                        child: Center(
                          child: Text(
                            'Tổng quan',
                            style: AppTextStyles.headingMedium,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        // The session must stay mounted even though it has no status UI.
        expect(
          container.exists(driverPresenceSessionProvider('profile')),
          isTrue,
        );
        expect(
          find.text('Chưa sẵn sàng nhận đơn'),
          findsNothing,
          reason: status.name,
        );
        expect(
          find.text('Đang cập nhật vị trí'),
          findsNothing,
          reason: status.name,
        );
        expect(find.text('Thử lại GPS'), findsNothing, reason: status.name);
        expect(
          tester.getTopLeft(find.byKey(contentKey)),
          Offset.zero,
          reason: status.name,
        );
        expect(
          tester.getSize(find.byKey(contentKey)),
          size,
          reason: status.name,
        );
        expect(tester.takeException(), isNull, reason: status.name);

        if (size == Devices.android.samsungGalaxyS20.screenSize &&
            status == DriverPresenceStatus.gpsTimedOut) {
          await tester.runAsync(() async {
            final image =
                await (boundary.currentContext!.findRenderObject()
                        as RenderRepaintBoundary)
                    .toImage();
            final bytes = await image.toByteData(
              format: ui.ImageByteFormat.png,
            );
            final output = File(
              '../../artifacts/driver_presence_without_banner.png',
            );
            await output.parent.create(recursive: true);
            await output.writeAsBytes(bytes!.buffer.asUint8List());
            image.dispose();
          });
        }
        await tester.pumpWidget(const SizedBox.shrink());
        container.dispose();
        session.dispose();
        await tester.pump();
      }
    });
  }
}
