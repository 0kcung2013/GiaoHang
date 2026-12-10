import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:geolocator/geolocator.dart';
import 'package:giaohang_domain/giaohang_domain.dart';
import 'package:giaohang_mobile/core/location/driver_location_producer_policy.dart';
import 'package:giaohang_mobile/core/models/order_model.dart';
import 'package:giaohang_mobile/core/providers/business_settings_providers.dart';
import 'package:giaohang_mobile/core/providers/customer_providers.dart';
import 'package:giaohang_mobile/core/providers/driver_wallet_providers.dart';
import 'package:giaohang_mobile/core/providers/location_providers.dart';
import 'package:giaohang_mobile/core/services/driver_service.dart';
import 'package:giaohang_mobile/core/services/free_pick_service.dart';
import 'package:giaohang_mobile/features/driver/cancellation/driver_cancellation_providers.dart';
import 'package:giaohang_mobile/features/driver/cancellation/driver_cancellation_strings.dart';
import 'package:giaohang_mobile/features/driver/cancellation/models/driver_acceptance_state.dart';
import 'package:giaohang_mobile/features/driver/screens/free_pick/driver_free_pick_screen.dart';
import 'package:giaohang_mobile/features/driver/screens/free_pick/free_pick_providers.dart';
import 'package:giaohang_mobile/features/driver/screens/free_pick/free_pick_strings.dart';
import 'package:giaohang_mobile/features/driver/screens/free_pick/widgets/free_pick_offline_online_bar.dart';
import 'package:giaohang_mobile/features/driver/screens/free_pick/widgets/free_pick_radius_controls.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:image/image.dart' as image;
import 'package:latlong2/latlong.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'driver_presence_session_test.dart' show Gps;
import 'helpers/utraffic_capture_fonts.dart';

const _driverPos = LatLng(11.0308, 106.6220);
final _tilePng = image.encodePng(image.Image(width: 1, height: 1));

void main() {
  setUpAll(() async {
    await prepareUtrafficCaptureFonts();
    SharedPreferences.setMockInitialValues({});
    await Supabase.initialize(
      url: 'https://example.supabase.co',
      anonKey: 'test-anon-key',
      httpClient: MockClient((request) async {
        return http.Response(
          jsonEncode({
            'access_token': 'test-access-token',
            'refresh_token': 'test-refresh-token',
            'token_type': 'bearer',
            'expires_in': 3600,
            'user': {
              'id': 'driver-user',
              'aud': 'authenticated',
              'role': 'authenticated',
              'email': 'taixe@gmail.com',
              'app_metadata': <String, dynamic>{},
              'user_metadata': <String, dynamic>{},
              'created_at': '2026-10-08T00:00:00Z',
            },
          }),
          200,
          headers: {'content-type': 'application/json'},
        );
      }),
    );
    await Supabase.instance.client.auth.signInWithPassword(
      email: 'taixe@gmail.com',
      password: 'test-password',
    );
  });

  tearDownAll(() => Supabase.instance.dispose());

  _testWithTiles(
    'offline FreePick hides radius circle and controls, and shows bottom online button',
    (tester) async {
      final freePickService = _FakeFreePickService();
      await _pumpScreen(
        tester,
        initialOnline: false,
        freePickService: freePickService,
      );

      expect(find.byType(CircleLayer), findsNothing);
      expect(find.byType(FreePickRadiusControls), findsNothing);
      expect(find.text('Phạm vi tìm đơn ≤ 2 km'), findsNothing);
      expect(find.byType(FreePickOfflineOnlineBar), findsOneWidget);
      expect(
        find.byKey(const Key('free-pick-go-online-button')),
        findsOneWidget,
      );
      expect(find.text(FreePickStrings.goOnlineAction), findsOneWidget);
      expect(find.text(FreePickStrings.offlineStatus), findsOneWidget);
      expect(freePickService.viewportCalls, 0);
    },
  );

  _testWithTiles(
    'tapping bottom online button runs PIN + location flow then unlocks radius and search',
    (tester) async {
      final freePickService = _FakeFreePickService();
      final harness = await _pumpScreen(
        tester,
        initialOnline: false,
        freePickService: freePickService,
      );

      await tester.tap(find.byKey(const Key('free-pick-go-online-button')));
      await tester.pumpAndSettle();

      await tester.enterText(
        find.byKey(const ValueKey('driver-online-pin')),
        '123456',
      );
      await tester.pumpAndSettle();

      expect(harness.onlineCommands, 1);
      expect(find.byType(FreePickOfflineOnlineBar), findsNothing);
      expect(find.byType(CircleLayer), findsOneWidget);
      expect(
        tester
            .widget<CircleLayer>(find.byType(CircleLayer))
            .circles
            .single
            .radius,
        2000,
      );
      expect(find.byType(FreePickRadiusControls), findsOneWidget);
      expect(find.text('Phạm vi tìm đơn ≤ 2 km'), findsWidgets);

      await tester.tap(find.byKey(const Key('free-pick-radius-increase')));
      await tester.pump(const Duration(milliseconds: 700));
      await tester.pumpAndSettle();

      expect(
        tester
            .widget<CircleLayer>(find.byType(CircleLayer))
            .circles
            .single
            .radius,
        2500,
      );
      expect(freePickService.viewportCalls, greaterThanOrEqualTo(1));
    },
  );

  _testWithTiles(
    'offline FreePick disables online button and shows lock error when acceptance is locked',
    (tester) async {
      await _pumpScreen(tester, initialOnline: false, locked: true);

      expect(find.byType(CircleLayer), findsNothing);
      expect(find.byType(FreePickRadiusControls), findsNothing);
      expect(find.byType(FreePickOfflineOnlineBar), findsOneWidget);
      final button = tester.widget<FilledButton>(
        find.byKey(const Key('free-pick-go-online-button')),
      );
      expect(button.onPressed, isNull);
      expect(find.text(DriverCancellationStrings.lockTitle), findsOneWidget);
      expect(find.text(DriverCancellationStrings.lockError), findsOneWidget);
    },
  );

  _testWithTiles(
    'online driver with active order hides both bottom online bar and search radius',
    (tester) async {
      await _pumpScreen(tester, initialOnline: true, hasActiveOrder: true);

      expect(find.byType(FreePickOfflineOnlineBar), findsNothing);
      expect(find.byType(CircleLayer), findsNothing);
      expect(find.byType(FreePickRadiusControls), findsNothing);
      expect(find.text(FreePickStrings.busyStatus), findsOneWidget);
    },
  );

  testWidgets(
    'offline bottom online bar renders cleanly on narrow 320px viewport with 1.6x text scale',
    (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(320, 568);
      addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.view.resetPhysicalSize);

      await tester.pumpWidget(
        MaterialApp(
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(
              context,
            ).copyWith(textScaler: const TextScaler.linear(1.6)),
            child: child!,
          ),
          home: Scaffold(
            body: Align(
              alignment: Alignment.bottomCenter,
              child: FreePickOfflineOnlineBar(
                canGoOnline: true,
                isGoingOnline: false,
                onGoOnline: () {},
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(
        find.byKey(const Key('free-pick-go-online-button')),
        findsOneWidget,
      );
      expect(tester.takeException(), isNull);
    },
  );
}

void _testWithTiles(String description, WidgetTesterCallback body) {
  testWidgets(
    description,
    (tester) => http.runWithClient(
      () => body(tester),
      () => MockClient(
        (_) async => http.Response.bytes(
          _tilePng,
          200,
          headers: {'content-type': 'image/png'},
        ),
      ),
    ),
  );
}

class _Harness {
  int onlineCommands = 0;
  bool isOnline = false;
}

Future<_Harness> _pumpScreen(
  WidgetTester tester, {
  required bool initialOnline,
  bool locked = false,
  bool hasActiveOrder = false,
  _FakeFreePickService? freePickService,
  Size size = const Size(600, 844),
  double textScale = 1.0,
}) async {
  final harness = _Harness()..isOnline = initialOnline;
  final now = DateTime.utc(2026, 10, 8, 9);
  final fakeFreePick = freePickService ?? _FakeFreePickService();
  final client = SupabaseClient(
    'https://example.supabase.co',
    'test-key',
    authOptions: const AuthClientOptions(autoRefreshToken: false),
  );
  addTearDown(client.dispose);

  final position = Position(
    latitude: _driverPos.latitude,
    longitude: _driverPos.longitude,
    timestamp: now,
    accuracy: 10,
    altitude: 0,
    altitudeAccuracy: 0,
    heading: 0,
    headingAccuracy: 0,
    speed: 0,
    speedAccuracy: 0,
  );
  final gps = Gps(() async => position);
  final driverService = DriverService(
    client: client,
    locationPublisher:
        ({
          required driverProfileId,
          required lat,
          required lng,
          heading,
          speed,
        }) async {},
    presenceInvoker: (_) async {},
    rpcInvoker: (name, _) async {
      if (name == 'get_driver_online_pin_status') {
        return {'is_configured': true};
      }
      harness.onlineCommands++;
      harness.isOnline = true;
      return {'status': 'online', 'offered_order_id': 'skip-wallet-dialog'};
    },
  );

  final activeOrder = OrderModel(
    id: 'active-order-1',
    customerId: 'customer-1',
    driverId: 'driver-user',
    status: 'delivering',
    pickupAddress: 'Điểm lấy',
    pickupLat: _driverPos.latitude,
    pickupLng: _driverPos.longitude,
    deliveryAddress: 'Điểm giao',
    deliveryLat: _driverPos.latitude + 0.01,
    deliveryLng: _driverPos.longitude + 0.01,
    createdAt: now,
    trackingCode: 'GH-ACT-1',
    deliveryFee: 20000,
    serviceType: 'standard',
    paymentMethod: 'cash',
    updatedAt: now,
  );

  final container = ProviderContainer(
    overrides: [
      businessSettingsProvider.overrideWith((ref) => const Stream.empty()),
      driverServiceProvider.overrideWithValue(driverService),
      locationServiceProvider.overrideWithValue(gps),
      freePickServiceProvider.overrideWithValue(fakeFreePick),
      driverByUserIdProvider('driver-user').overrideWith(
        (ref) async => DriverModel(
          id: 'driver-profile',
          userId: 'driver-user',
          isAvailable: harness.isOnline,
          updatedAt: now,
          totalDeliveries: 0,
          currentLat: _driverPos.latitude,
          currentLng: _driverPos.longitude,
        ),
      ),
      driverOrdersProvider('driver-user').overrideWith(
        (ref) => Stream.value(hasActiveOrder ? [activeOrder] : const []),
      ),
      availableOrdersProvider(
        'driver-user',
      ).overrideWith((ref) => Stream.value(const [])),
      driverAcceptanceStateProvider('driver-user').overrideWith(
        (ref) => Stream.value(
          DriverAcceptanceState(
            serverNow: now,
            lockedUntil: locked ? now.add(const Duration(minutes: 30)) : null,
          ),
        ),
      ),
      driverWalletChangesProvider.overrideWith((ref) => const Stream.empty()),
      currentPositionProvider.overrideWith((ref) async => position),
    ],
  );
  addTearDown(() async {
    await tester.pumpWidget(const SizedBox.shrink());
    container.dispose();
  });

  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = size;
  addTearDown(tester.view.resetDevicePixelRatio);
  addTearDown(tester.view.resetPhysicalSize);

  container.read(driverLocationModeProvider.notifier).state =
      DriverLocationMode.deviceGps;
  await container.read(driverByUserIdProvider('driver-user').future);
  await container.read(currentPositionProvider.future);

  await tester.pumpWidget(
    UncontrolledProviderScope(
      container: container,
      child: MaterialApp(
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(
            context,
          ).copyWith(textScaler: TextScaler.linear(textScale)),
          child: child!,
        ),
        home: const Scaffold(body: DriverFreePickScreen()),
      ),
    ),
  );
  await tester.pumpAndSettle();
  return harness;
}

class _FakeFreePickService extends FreePickService {
  int viewportCalls = 0;

  @override
  Future<List<OrderModel>> getOrdersInViewport(
    FreePickViewport viewport, {
    int limit = 25,
  }) async {
    viewportCalls++;
    return const [];
  }
}
