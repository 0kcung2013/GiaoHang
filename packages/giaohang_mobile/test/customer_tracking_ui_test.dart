import 'dart:async';

import 'package:giaohang_mobile/core/models/order_model.dart';
import 'package:giaohang_mobile/core/models/order_status_log_model.dart';
import 'package:giaohang_mobile/core/providers/customer_providers.dart';
import 'package:giaohang_mobile/core/services/realtime_service.dart';
import 'package:giaohang_mobile/features/customer/screens/tracking/tracking_screen.dart';
import 'package:giaohang_mobile/features/delivery_eta/order_eta_providers.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

void main() {
  testWidgets('tracking stays in place during realtime order updates', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(390, 844);
    addTearDown(tester.view.reset);

    final client = _TrackingRealtimeClient();
    var order = _cancelledOrder.copyWith(
      status: 'delivering',
      pickupLat: 0,
      pickupLng: 0,
    );
    var orderLoads = 0;
    var logLoads = 0;
    var photoLoads = 0;
    Completer<OrderModel?>? pendingOrder;
    Completer<List<OrderStatusLogModel>>? pendingLogs;
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          realtimeServiceProvider.overrideWithValue(
            RealtimeService(client: client),
          ),
          orderByTrackingCodeProvider.overrideWith((ref, _) async {
            orderLoads++;
            return await pendingOrder?.future ?? order;
          }),
          orderStatusLogsProvider.overrideWith((ref, _) async {
            logLoads++;
            return await pendingLogs?.future ?? [];
          }),
          orderDeliveryProofsProvider.overrideWith((ref, _) async {
            photoLoads++;
            return [];
          }),
          assignedDriverProvider.overrideWith((ref, _) async => null),
          orderEtaProvider.overrideWith((ref, _) => const Stream.empty()),
        ],
        child: const MaterialApp(
          home: Scaffold(
            body: TrackingScreen(initialTrackingCode: 'GH-2026-001'),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    final photos = find.text('Ảnh bàn giao');
    await tester.ensureVisible(photos);
    await tester.pumpAndSettle();
    final photoPosition = tester.getTopLeft(photos);

    void publishOrder(int sample) => client.emit('orders', {
      'id': order.id,
      'status': order.status,
      'driver_id': order.driverId,
      'cargo_details': {'weight_kg': 2},
      'driver_monitoring': {'last_lat': sample / 1000},
      'updated_at': '2026-12-11T06:19:0${sample}Z',
    });

    pendingOrder = Completer<OrderModel?>();
    pendingLogs = Completer<List<OrderStatusLogModel>>();
    publishOrder(1);
    await tester.pump();
    await tester.pump();
    expect(logLoads, 2);
    expect(find.text('Đang cập nhật trạng thái...'), findsNothing);
    expect(
      find.widgetWithIcon(IconButton, Icons.refresh_rounded),
      findsOneWidget,
    );
    expect(tester.getTopLeft(photos), photoPosition);
    pendingOrder.complete(order);
    pendingOrder = null;
    pendingLogs.complete([]);
    pendingLogs = null;
    await tester.pumpAndSettle();

    final loads = (orderLoads, logLoads, photoLoads);
    for (final sample in [2, 3, 4]) {
      publishOrder(sample);
      await tester.pumpAndSettle();
    }
    expect((orderLoads, logLoads, photoLoads), loads);
    expect(tester.getTopLeft(photos), photoPosition);

    pendingLogs = Completer<List<OrderStatusLogModel>>();
    client.emit('order_status_logs', {'order_id': order.id});
    await tester.pump();
    await tester.pump();
    expect(logLoads, loads.$2 + 1);
    expect(tester.getTopLeft(photos), photoPosition);
    pendingLogs.complete([]);
    pendingLogs = null;
    await tester.pumpAndSettle();

    final refresh = find.byTooltip('Làm mới trạng thái đơn hàng');
    await tester.ensureVisible(refresh);
    await tester.pumpAndSettle();
    pendingOrder = Completer<OrderModel?>();
    await tester.tap(refresh);
    await tester.pump();
    expect(
      find.descendant(
        of: refresh,
        matching: find.byType(CircularProgressIndicator),
      ),
      findsOneWidget,
    );
    pendingOrder.complete(order);
    pendingOrder = null;
    await tester.pumpAndSettle();
    expect(
      find.widgetWithIcon(IconButton, Icons.refresh_rounded),
      findsOneWidget,
    );

    order = order.copyWith(status: 'cancelled');
    publishOrder(5);
    await tester.pumpAndSettle();
    expect(find.text('Đã huỷ'), findsWidgets);
    expect(photos, findsNothing);
  });

  testWidgets('tracking empty state fits a narrow customer screen', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(375, 812);
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      const ProviderScope(
        child: MaterialApp(home: Scaffold(body: TrackingScreen())),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Theo dõi đơn'), findsOneWidget);
    expect(find.text('Nhập mã vận đơn'), findsOneWidget);
    expect(find.text('Nhập mã đơn hàng'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('tracked order prioritizes status and expandable details', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(375, 812);
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          orderByTrackingCodeProvider.overrideWith(
            (ref, trackingCode) async => _cancelledOrder,
          ),
          trackedOrderRealtimeProvider.overrideWith((ref, request) async {}),
          orderStatusLogsProvider.overrideWith(
            (ref, orderId) async => [
              OrderStatusLogModel(
                id: 'confirmed-log',
                orderId: orderId,
                status: 'confirmed',
                title: 'Đã xác nhận',
                createdAt: DateTime.utc(2026, 9, 3, 2, 15),
              ),
            ],
          ),
        ],
        child: MaterialApp(
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(context).copyWith(disableAnimations: true),
            child: child!,
          ),
          home: const Scaffold(
            body: TrackingScreen(initialTrackingCode: 'GH-2026-001'),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('GH-2026-001'), findsWidgets);
    expect(find.byTooltip('Làm mới trạng thái đơn hàng'), findsOneWidget);
    expect(find.text('Đã huỷ'), findsWidgets);
    expect(find.text('Đơn đã kết thúc'), findsOneWidget);
    final timeline = find.text('Hành trình đơn hàng');
    expect(timeline, findsOneWidget);
    expect(find.text('Đã xác nhận'), findsOneWidget);
    expect(find.text('Tài xế đã nhận đơn'), findsNothing);
    expect(find.text('Đơn hàng đã bị huỷ.'), findsOneWidget);
    await tester.ensureVisible(timeline);
    await tester.tap(timeline);
    await tester.pumpAndSettle();
    expect(find.text('Đơn hàng đã bị huỷ.'), findsNothing);
    expect(find.text('Thông tin gói hàng'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('journey reveals each stage as the tracked order advances', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(320, 568);
    addTearDown(tester.view.reset);
    final statusProvider = StateProvider((ref) => 'pending');
    final order = _cancelledOrder.copyWith(
      pickupLat: 0,
      pickupLng: 0,
      assignmentExpiresAt: DateTime.now().add(const Duration(minutes: 15)),
    );
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          orderByTrackingCodeProvider.overrideWith(
            (ref, _) async => order.copyWith(status: ref.watch(statusProvider)),
          ),
          trackedOrderRealtimeProvider.overrideWith((ref, request) async {}),
          orderStatusLogsProvider.overrideWith(
            (ref, _) async => throw StateError('Status logs unavailable'),
          ),
          assignedDriverProvider.overrideWith((ref, _) async => null),
          orderDeliveryProofsProvider.overrideWith((ref, _) async => const []),
          orderEtaProvider.overrideWith((ref, _) => const Stream.empty()),
        ],
        child: MaterialApp(
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(context).copyWith(
              textScaler: const TextScaler.linear(1.6),
              disableAnimations: true,
            ),
            child: child!,
          ),
          home: const Scaffold(
            body: TrackingScreen(initialTrackingCode: 'GH-2026-001'),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    final container = ProviderScope.containerOf(
      tester.element(find.byType(TrackingScreen)),
    );
    Future<void> showStatus(String status) async {
      container.read(statusProvider.notifier).state = status;
      await tester.pumpAndSettle();
    }

    expect(
      find.text('Đơn hàng đã được tạo và đang chờ xử lý.'),
      findsOneWidget,
    );
    expect(find.text('Đã xác nhận'), findsNothing);
    expect(find.text('Hiện tại'), findsOneWidget);

    await showStatus('delivering');
    expect(find.text('Đã xác nhận'), findsOneWidget);
    expect(find.text('Tài xế đã nhận đơn'), findsOneWidget);
    expect(find.text('Tài xế đang lấy hàng'), findsOneWidget);
    expect(find.text('Đang giao đến'), findsNWidgets(2));
    expect(find.text('Giao hàng thành công'), findsNothing);
    expect(find.text('Đã duyệt hoàn hàng'), findsNothing);
    expect(find.text('Chưa cập nhật'), findsNothing);
    final current = find.text('Hiện tại');
    await tester.ensureVisible(current);
    await tester.pumpAndSettle();
    expect(current.hitTestable(), findsOneWidget);
    expect(tester.takeException(), isNull);

    tester.view.physicalSize = const Size(812, 375);
    await showStatus('returning');
    expect(find.text('Đã duyệt hoàn hàng'), findsOneWidget);
    expect(find.text('Tài xế đang hoàn hàng'), findsNWidgets(2));
    expect(find.text('Đã hoàn hàng'), findsNothing);
    expect(find.text('Giao hàng thành công'), findsNothing);

    await showStatus('delivered');
    expect(find.text('Giao hàng thành công'), findsNWidgets(2));
    expect(find.text('Đã duyệt hoàn hàng'), findsNothing);
    expect(find.text('Tài xế đang hoàn hàng'), findsNothing);
    expect(find.text('Đã hoàn hàng'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('tracking search remains usable at large text sizes', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(320, 568);
    addTearDown(tester.view.reset);
    String? searchedCode;

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          orderByTrackingCodeProvider.overrideWith((ref, code) async {
            searchedCode = code;
            return null;
          }),
        ],
        child: MaterialApp(
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(context).copyWith(
              textScaler: const TextScaler.linear(1.8),
              disableAnimations: true,
              viewInsets: const EdgeInsets.only(bottom: 170),
            ),
            child: child!,
          ),
          home: const Scaffold(body: TrackingScreen()),
        ),
      ),
    );
    await tester.enterText(find.byType(TextField), ' GH-2026-404 ');
    await tester.tap(find.widgetWithText(FilledButton, 'Tra cứu'));
    await tester.pumpAndSettle();

    expect(searchedCode, 'GH-2026-404');
    expect(find.text('Không tìm thấy đơn hàng'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}

class _TrackingRealtimeClient implements SupabaseClient {
  final _channels = <String, _TrackingRealtimeChannel>{};

  @override
  RealtimeChannel channel(
    String name, {
    RealtimeChannelConfig opts = const RealtimeChannelConfig(),
  }) => _channels.putIfAbsent(name, _TrackingRealtimeChannel.new);

  @override
  Future<String> removeChannel(RealtimeChannel channel) async => 'ok';

  void emit(String table, Map<String, dynamic> record) {
    final channel = _channels.values.singleWhere(
      (channel) => channel.table == table,
    );
    channel.onChange(
      PostgresChangePayload(
        schema: 'public',
        table: table,
        commitTimestamp: DateTime.utc(2026, 12, 11),
        eventType: PostgresChangeEvent.update,
        newRecord: record,
        oldRecord: {'id': record['id']},
        errors: null,
      ),
    );
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _TrackingRealtimeChannel implements RealtimeChannel {
  String? table;
  late void Function(PostgresChangePayload) onChange;

  @override
  RealtimeChannel onPostgresChanges({
    required PostgresChangeEvent event,
    String? schema,
    String? table,
    PostgresChangeFilter? filter,
    required void Function(PostgresChangePayload payload) callback,
  }) {
    this.table = table;
    onChange = callback;
    return this;
  }

  @override
  RealtimeChannel subscribe([
    void Function(RealtimeSubscribeStatus status, Object? error)? callback,
    Duration? timeout,
  ]) => this;

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

final _cancelledOrder = OrderModel(
  id: 'order-2026-001',
  customerId: 'customer-1',
  status: 'cancelled',
  pickupAddress: '12 Nguyễn Huệ, Quận 1',
  pickupLat: 10.773,
  pickupLng: 106.704,
  deliveryAddress: '45 Lê Lợi, Quận 1',
  deliveryLat: 10.775,
  deliveryLng: 106.7,
  createdAt: DateTime.utc(2026, 9, 3, 2),
  trackingCode: 'GH-2026-001',
  cancelledAt: DateTime.utc(2026, 9, 3, 3),
  deliveryFee: 32000,
  serviceType: 'standard',
  paymentMethod: 'cash',
  updatedAt: DateTime.utc(2026, 9, 3, 3),
);
