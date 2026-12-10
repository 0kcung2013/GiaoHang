import 'dart:async';

import 'package:giaohang_mobile/core/models/order_model.dart';
import 'package:giaohang_mobile/features/customer/screens/tracking/utils/tracking_map_phase.dart';
import 'package:giaohang_mobile/features/driver/monitoring/widgets/driver_monitoring_panel.dart';
import 'package:giaohang_mobile/features/driver/screens/home/utils/driver_home_formatters.dart';
import 'package:giaohang_mobile/features/driver/screens/home/widgets/driver_order_card.dart';
import 'package:giaohang_mobile/features/returns/data/order_return_repository.dart';
import 'package:giaohang_mobile/features/returns/driver_return_navigation_screen.dart';
import 'package:giaohang_mobile/features/returns/widgets/driver_return_mission_card.dart';
import 'package:giaohang_mobile/features/risk_reports/widgets/driver_risk_instruction_card.dart';
import 'package:giaohang_mobile/features/risk_reports/data/risk_intervention_repository.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:giaohang_domain/giaohang_domain.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  for (final width in [320.0, 390.0]) {
    testWidgets('awaiting report uses one compact row at $width', (
      tester,
    ) async {
      await tester.binding.setSurfaceSize(Size(width, 600));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      await tester.pumpWidget(
        MaterialApp(
          home: MediaQuery(
            data: MediaQueryData(
              size: Size(width, 600),
              textScaler: const TextScaler.linear(1.6),
            ),
            child: Scaffold(
              body: DriverRiskInstructionCard(
                intervention: _intervention(
                  RiskInterventionState.awaitingTriage,
                ),
                onConfirmCustody: () async {},
              ),
            ),
          ),
        ),
      );
      expect(find.text('Đã gửi báo cáo · Chờ CSKH'), findsOneWidget);
      expect(find.text('CSKH đang kiểm tra báo cáo'), findsNothing);
      expect(
        tester.getSize(find.byType(DriverRiskInstructionCard)).height,
        lessThan(100),
      );
      await tester.tap(find.text('Xem'));
      await tester.pumpAndSettle();
      expect(find.text('CSKH đang kiểm tra báo cáo'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }
  testWidgets('return instruction cannot use legacy custody confirmation', (
    tester,
  ) async {
    var confirmed = false;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: DriverRiskInstructionCard(
            intervention: _intervention(RiskInterventionState.returnRequired),
            onConfirmCustody: () async => confirmed = true,
          ),
        ),
      ),
    );

    expect(find.text('CSKH yêu cầu hoàn trả hàng'), findsOneWidget);
    expect(find.text('Hoàn hàng tại kho trung tâm.'), findsOneWidget);
    expect(find.text('Đã hoàn tất hoàn trả'), findsNothing);
    expect(find.byKey(const Key('confirm-driver-custody')), findsNothing);
    expect(confirmed, isFalse);
  });

  testWidgets('released intervention blocks stale delivery controls', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: DriverRiskInstructionCard(
          intervention: _intervention(RiskInterventionState.released),
          onConfirmCustody: () async {},
        ),
      ),
    );
    expect(
      riskInterventionBlocksDelivery(
        _intervention(RiskInterventionState.released),
      ),
      isTrue,
    );
    expect(find.textContaining('CSKH yêu cầu'), findsNothing);
    expect(find.text('Chuyến giao đã kết thúc với bạn'), findsOneWidget);
  });

  test('pre-pickup hold blocks stale navigation actions', () {
    expect(
      riskInterventionBlocksDelivery(
        _intervention(RiskInterventionState.heldBeforePickup),
      ),
      isTrue,
    );
  });

  test('blocking intervention wins when an order has multiple reports', () {
    final selected = selectCurrentRiskInterventionForDriver([
      _intervention(RiskInterventionState.awaitingTriage),
      _intervention(RiskInterventionState.heldBeforePickup),
    ]);
    expect(selected?.state, RiskInterventionState.heldBeforePickup);

    final released = selectCurrentRiskInterventionForDriver([
      _intervention(RiskInterventionState.awaitingTriage),
      _intervention(RiskInterventionState.released),
    ]);
    expect(released?.state, RiskInterventionState.released);
  });

  testWidgets('driver actions stay available while realtime state is loading', (
    tester,
  ) async {
    final repository = _FakeInterventionRepository();
    addTearDown(repository.dispose);
    bool? blocked;

    await tester.pumpWidget(
      MaterialApp(
        home: DriverRiskInstructionRegion(
          orderId: 'order-1',
          repository: repository,
          builder: (_, value) {
            blocked = value;
            return const SizedBox.shrink();
          },
        ),
      ),
    );
    expect(blocked, isFalse);
    expect(find.textContaining('Đang đồng bộ chỉ dẫn'), findsNothing);

    repository.emit(null);
    await tester.pump();
    expect(blocked, isFalse);
  });

  test('risk_hold is explicit across order, tracking and driver labels', () {
    final order = OrderModel.fromJson({
      'id': 'order-1',
      'customer_id': 'customer-1',
      'status': 'risk_hold',
    });
    expect(order.isRiskHeld, isTrue);
    expect(statusLabel('risk_hold'), 'Tạm giữ xử lý sự cố');
    expect(TrackingMapPhase.fromStatus('risk_hold'), TrackingMapPhase.toPickup);
  });

  testWidgets(
    'returnRequired replaces disabled delivery footer with single clean return card',
    (tester) async {
      final repository = _FakeInterventionRepository();
      addTearDown(repository.dispose);
      final order = OrderModel.fromJson({
        'id': 'order-1',
        'customer_id': 'customer-1',
        'driver_id': 'driver-1',
        'status': 'return_approved',
        'pickup_address': '1 Đường ĐX 124',
        'delivery_address': 'Điểm giao',
        'pickup_lat': 10.77,
        'pickup_lng': 106.68,
        'delivery_lat': 10.78,
        'delivery_lng': 106.69,
        'tracking_code': 'GH-10614',
      });

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: DriverRiskInstructionRegion(
              order: order,
              repository: repository,
              orderReturnRepository: _FakeOrderReturnRepository(),
              builder: (_, _) => const Text('Chưa thể thao tác'),
            ),
          ),
        ),
      );
      repository.emit(_intervention(RiskInterventionState.returnRequired));
      await tester.pumpAndSettle();

      expect(find.byType(DriverReturnMissionCard), findsOneWidget);
      expect(find.text('Mở lộ trình hoàn hàng'), findsOneWidget);
      expect(find.text('Chưa thể thao tác'), findsNothing);
    },
  );

  testWidgets(
    'dashboard return card hides GPS monitoring box and opens DriverReturnNavigationScreen directly',
    (tester) async {
      SharedPreferences.setMockInitialValues({});
      final order = OrderModel.fromJson({
        'id': 'order-1',
        'customer_id': 'customer-1',
        'driver_id': 'driver-1',
        'status': 'return_approved',
        'pickup_address': '1 Đường ĐX 124, Khu phố Tân An 3',
        'delivery_address': 'Điểm giao',
        'pickup_lat': 10.77,
        'pickup_lng': 106.68,
        'delivery_lat': 10.78,
        'delivery_lng': 106.69,
        'tracking_code': 'GH-10614',
        'driver_monitoring': {
          'assignment_id': 'a1',
          'driver_id': 'driver-1',
          'accepted_at': '2026-11-30T10:00:00Z',
          'last_received_at': '2026-11-30T10:00:00Z',
        },
      });

      await tester.pumpWidget(
        ProviderScope(
          child: MaterialApp(
            home: Scaffold(
              body: DriverOrderCard(
                order: order,
                showDashboardSummary: true,
                returnRepository: _FakeOrderReturnRepository(),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byType(DriverMonitoringPanel), findsNothing);
      expect(find.text('Điểm hoàn trả'), findsOneWidget);
      expect(find.text('Mở nhiệm vụ hoàn hàng'), findsOneWidget);

      await tester.tap(find.text('Mở nhiệm vụ hoàn hàng'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 350));

      expect(find.byType(DriverReturnNavigationScreen), findsOneWidget);
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump(const Duration(milliseconds: 1));
    },
  );
}

RiskIntervention _intervention(RiskInterventionState state) => RiskIntervention(
  riskReportId: 'risk-1',
  orderId: 'order-1',
  state: state,
  driverId: 'driver-1',
  decisionDueAt: DateTime(2026),
  instruction: 'Hoàn hàng tại kho trung tâm.',
  driverReleasedAt: state == RiskInterventionState.released
      ? DateTime(2026)
      : null,
);

class _FakeInterventionRepository implements RiskInterventionRepository {
  final _controller = StreamController<List<RiskIntervention>>();

  void emit(RiskIntervention? intervention) => _controller.add([?intervention]);
  Future<void> dispose() => _controller.close();

  @override
  Future<void> confirmCustodyResolved(String reportId, {String? note}) async {}

  @override
  Future<List<RiskIntervention>> fetchForOrder(String orderId) async => [];

  @override
  Stream<List<RiskIntervention>> watchForOrder(String orderId) =>
      _controller.stream;
}

class _FakeOrderReturnRepository implements OrderReturnRepository {
  static final _mission = OrderReturn.fromJson({
    'id': 'ret-1',
    'order_id': 'order-1',
    'risk_report_id': 'risk-1',
    'driver_id': 'driver-1',
    'status': 'approved',
    'destination_type': 'sender',
    'destination_address': '1 Đường ĐX 124, Khu phố Tân An 3',
    'destination_lat': 10.77,
    'destination_lng': 106.68,
    'route_origin_lat': 10.78,
    'route_origin_lng': 106.69,
    'route_distance_m': 265,
    'route_duration_s': 39,
    'driver_return_earning': 7500,
    'approved_at': '2026-11-30T10:30:00Z',
    'created_at': '2026-11-30T10:30:00Z',
    'updated_at': '2026-11-30T10:30:00Z',
  });

  @override
  Future<OrderReturn?> fetchForOrder(String orderId) async => _mission;

  @override
  Stream<OrderReturn?> watchForOrder(String orderId) => Stream.value(_mission);

  @override
  Future<(double, double)?> fetchIncidentOrigin(String riskReportId) async =>
      (10.78, 106.69);

  @override
  Future<OrderReturn> startReturn(String orderId) async => _mission;

  @override
  Future<OrderReturn> confirmReturn({
    required String orderId,
    required String receiverName,
    String? note,
  }) async => _mission;
}
