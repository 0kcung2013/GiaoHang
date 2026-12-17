import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:giaohang_domain/giaohang_domain.dart';
import 'package:latlong2/latlong.dart';
import 'package:operations_web/features/risk_reports/constants/risk_journey_strings.dart';
import 'package:operations_web/features/risk_reports/models/risk_journey.dart';
import 'package:operations_web/features/risk_reports/widgets/risk_journey_map.dart';
import 'package:operations_web/features/support/data/support_order_context_repository.dart';
import 'package:operations_web/features/support/widgets/support_case_order_journey.dart';
import 'package:operations_web/features/support/widgets/support_order_context.dart';
import 'package:operations_web/features/support_orders/data/support_order_repository.dart';
import 'package:operations_web/features/support_orders/models/support_order.dart';
import 'package:operations_web/features/support_orders/utils/support_order_information_strings.dart';
import 'package:operations_web/features/support_orders/widgets/support_order_information.dart';

import 'support_monitoring_journey_test.dart' show JourneyTiles;

void main() {
  for (final size in [const Size(320, 568), const Size(1100, 800)]) {
    testWidgets('journey compares order status with GPS at $size', (
      tester,
    ) async {
      await tester.binding.setSurfaceSize(size);
      addTearDown(() => tester.binding.setSurfaceSize(null));
      final arrival = DateTime.utc(2026, 12, 4, 4, 5);
      final end = arrival.add(const Duration(seconds: 10));
      final loaded = <String>[];
      final order = _order();
      final repository = _JourneyOrderRepository(arrival);
      await tester.pumpWidget(
        MaterialApp(
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(context).copyWith(
              textScaler: TextScaler.linear(size.width < 400 ? 1.6 : 1),
            ),
            child: child!,
          ),
          home: Scaffold(
            body: SingleChildScrollView(
              child: SupportCaseOrderJourney(
                order: order,
                repository: repository,
                tileProvider: JourneyTiles(),
                loadJourney: (orderId) async {
                  loaded.add(orderId);
                  return RiskJourney([
                    RiskJourneyPoint(
                      const LatLng(10.799, 106.71),
                      arrival,
                      'driver',
                    ),
                    RiskJourneyPoint(
                      const LatLng(10.80, 106.71),
                      end,
                      'driver',
                    ),
                  ]);
                },
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(loaded, [order.id]);
      expect(repository.loaded, [order.id]);
      final map = find.byType(RiskJourneyMap);
      LatLng activePoint() => tester
          .widget<MarkerLayer>(find.byType(MarkerLayer))
          .markers
          .last
          .point;
      expect(activePoint(), const LatLng(10.80, 106.71));
      final heading = find.text('Mốc trạng thái');
      if (size.width >= 840) {
        expect(
          tester.getTopLeft(heading).dx,
          greaterThan(tester.getTopRight(map).dx),
        );
      } else {
        expect(
          tester.getTopLeft(heading).dy,
          greaterThan(tester.getBottomLeft(map).dy),
        );
      }
      final event = find.text('Đã đến điểm giao để xác minh');
      await tester.ensureVisible(event);
      await tester.tap(event);
      await tester.pumpAndSettle();
      expect(tester.widget<RiskJourneyMap>(map).eventTime, arrival);
      expect(activePoint(), const LatLng(10.799, 106.71));

      final latest = find.byTooltip(RiskJourneyStrings.selectLastSample);
      await tester.ensureVisible(latest);
      await tester.tap(latest);
      await tester.pumpAndSettle();
      expect(tester.widget<RiskJourneyMap>(map).eventTime, isNull);
      expect(activePoint(), const LatLng(10.80, 106.71));

      await tester.ensureVisible(event);
      await tester.tap(event);
      await tester.pumpAndSettle();
      expect(activePoint(), const LatLng(10.799, 106.71));
      expect(tester.takeException(), isNull);
    });
  }

  test(
    'shared snapshot keeps cargo, contacts, payments and current-driver ETA',
    () {
      final order = _order();
      expect(order.itemWeightKg, 2.75);
      expect(order.goodsValue, 200000);
      expect(order.customer?.phone, '0901234567');
      expect(order.driver?.email, 'driver@example.invalid');
      expect(order.predictedDeliveryAt, DateTime.parse('2026-10-11T01:35:00Z'));
      expect(RiskOrderSummary.fromJson(order.toJson()).itemWeightKg, 2.75);
      expect(
        RiskOrderSummary.fromJson(order.toJson()).cargoDetails!.surcharge,
        15000,
      );
      final stale = RiskOrderSummary.fromJson({
        ...order.toJson(),
        'driver_id': 'new-driver',
      });
      expect(stale.predictedDeliveryAt, isNull);
      expect(order.isArrivalEta, isFalse);
      final arrival = RiskOrderSummary.fromJson({
        ...order.toJson(),
        'delivery_eta': {
          'driver_id': 'driver',
          'eta_target': 'delivery_arrival',
          'predicted_at': '2026-10-11T01:30:00Z',
        },
      });
      expect(arrival.isArrivalEta, isTrue);
    },
  );

  testWidgets('arrival ETA v11 displays arrival label and completion deadline label', (
    tester,
  ) async {
    final arrivalOrder = RiskOrderSummary.fromJson({
      ..._order().toJson(),
      'delivery_eta': {
        'version': 11,
        'eta_target': 'delivery_arrival',
        'driver_id': 'driver',
        'predicted_at': '2026-10-11T01:30:00Z',
      },
    });
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SingleChildScrollView(
            child: SupportOrderInformation(order: arrivalOrder),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(
      find.text(SupportOrderInformationStrings.predictedArrival),
      findsOneWidget,
    );
    expect(
      find.text(SupportOrderInformationStrings.deadline),
      findsOneWidget,
    );
  });

  for (final viewport in [
    (size: const Size(320, 568), scale: 1.6),
    (size: const Size(882, 849), scale: 1.0),
    (size: const Size(1280, 850), scale: 1.0),
  ]) {
    testWidgets(
      'complete order information fits ${viewport.size} text ${viewport.scale}',
      (tester) async {
        tester.view.devicePixelRatio = 1;
        tester.view.physicalSize = viewport.size;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);
        await tester.pumpWidget(
          MaterialApp(
            builder: (context, child) => MediaQuery(
              data: MediaQuery.of(
                context,
              ).copyWith(textScaler: TextScaler.linear(viewport.scale)),
              child: child!,
            ),
            home: Scaffold(
              body: SingleChildScrollView(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: SupportOrderInformation(order: _order()),
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        for (final text in [
          '2,75 kg',
          'Hộp bánh sinh nhật',
          'Nguyễn Người Gửi',
          'Trần Người Nhận',
          'Lê Tài Xế',
          '0901234567',
          '0907654321',
          '0988888888',
          'sender@example.invalid',
          'driver@example.invalid',
          SupportOrderInformationStrings.receiverCollection,
          SupportOrderInformationStrings.driverAdvance,
          SupportOrderInformationStrings.predicted,
          SupportOrderInformationStrings.deadline,
        ]) {
          expect(find.text(text), findsOneWidget, reason: text);
        }
        expect(
          find.text('Không xếp nghiêng; gọi trước khi đến.'),
          findsOneWidget,
        );
        expect(tester.takeException(), isNull);
      },
    );
  }

  testWidgets('legacy weight is unknown and missing driver stays explicit', (
    tester,
  ) async {
    final legacy = RiskOrderSummary.fromJson({
      ..._order().toJson(),
      'item_weight_kg': null,
      'item_category': null,
      'driver': null,
      'driver_id': null,
    });
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SingleChildScrollView(
            child: SupportOrderInformation(order: legacy),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Chưa khai báo'), findsNWidgets(2));
    expect(find.text('0 kg'), findsNothing);
    expect(find.text(SupportOrderInformationStrings.noDriver), findsOneWidget);
    expect(
      find.text(SupportOrderInformationStrings.awaitingDriver),
      findsOneWidget,
    );
  });

  testWidgets(
    'ticket failure leaves full order visible and blocks creating a duplicate conversation',
    (tester) async {
      final repository = _ContextRepository(
        data: SupportOrderContextData(order: _order(), ticketLoadFailed: true),
      );
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SingleChildScrollView(
              child: SupportOrderContext(
                orderId: 'order',
                repository: repository,
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('2,75 kg'), findsOneWidget);
      expect(find.text('Nguyễn Người Gửi'), findsOneWidget);
      expect(
        find.text(SupportOrderInformationStrings.ticketLoadError),
        findsOneWidget,
      );
      expect(
        find.text(SupportOrderInformationStrings.contactCustomer),
        findsNothing,
      );
      expect(
        find.text(SupportOrderInformationStrings.contactDriver),
        findsNothing,
      );
    },
  );

  testWidgets('context reload recovers order load error', (tester) async {
    final repository = _ContextRepository(
      data: SupportOrderContextData(order: _order()),
      failFirst: true,
    );
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SingleChildScrollView(
            child: SupportOrderContext(
              orderId: 'order',
              repository: repository,
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text(SupportOrderInformationStrings.loadError), findsOneWidget);
    await tester.tap(find.text(SupportOrderInformationStrings.reload));
    await tester.pumpAndSettle();
    expect(repository.calls, 2);
    expect(find.text('2,75 kg'), findsOneWidget);
    expect(
      find.text(SupportOrderInformationStrings.contactCustomer),
      findsOneWidget,
    );
    expect(
      find.text(SupportOrderInformationStrings.contactDriver),
      findsOneWidget,
    );
  });
}

class _JourneyOrderRepository extends Fake implements SupportOrderRepository {
  _JourneyOrderRepository(this.arrival);
  final DateTime arrival;
  final loaded = <String>[];

  @override
  Future<List<SupportOrderStatusLog>> fetchStatusLogs(String orderId) async {
    loaded.add(orderId);
    return [
      SupportOrderStatusLog.fromJson({
        'status': 'delivering',
        'title': 'Đã đến điểm giao để xác minh',
        'created_at': arrival.toIso8601String(),
      }),
    ];
  }
}

RiskOrderSummary _order() => RiskOrderSummary.fromJson({
  'id': 'order',
  'tracking_code': 'GH-10205',
  'status': 'picking_up',
  'customer_id': 'sender',
  'driver_id': 'driver',
  'pickup_address': '23 Đường ĐX124, Khu phố Tân An 3, Thành phố Hồ Chí Minh',
  'pickup_lat': 10.78,
  'pickup_lng': 106.68,
  'delivery_address':
      '12 Đại lộ Bình Dương, Khu phố Định Hòa 1, Thành phố Hồ Chí Minh',
  'delivery_lat': 10.80,
  'delivery_lng': 106.71,
  'customer': {
    'full_name': 'Nguyễn Người Gửi',
    'phone': '0901234567',
    'email': 'sender@example.invalid',
  },
  'driver': {
    'full_name': 'Lê Tài Xế',
    'phone': '0988888888',
    'email': 'driver@example.invalid',
  },
  'recipient_name': 'Trần Người Nhận',
  'recipient_phone': '0907654321',
  'item_name': 'Hộp bánh sinh nhật',
  'item_category': 'food',
  'item_weight_kg': '2.750',
  'cargo_details': {
    'size_group': 'large',
    'package_count': 2,
    'tier': 'large',
    'surcharge': 15000,
  },
  'item_description': 'Hộp bánh lớn, giữ thẳng khi di chuyển.',
  'note': 'Không xếp nghiêng; gọi trước khi đến.',
  'goods_value': '200000',
  'cod_collection_amount': 150000,
  'delivery_fee': 25000,
  'total_price': 175000,
  'driver_advance_amount': 150000,
  'receiver_collection_amount': 175000,
  'driver_net_earning': 25000,
  'delivery_fee_payer': 'recipient',
  'payment_method': 'cash',
  'payment_status': 'not_required',
  'service_type': 'standard',
  'created_at': '2026-10-11T01:00:00Z',
  'updated_at': '2026-10-11T01:10:00Z',
  'estimated_delivery_at': '2026-10-11T02:00:00Z',
  'delivery_eta': {
    'driver_id': 'driver',
    'predicted_at': '2026-10-11T01:35:00Z',
  },
});

class _ContextRepository implements SupportOrderContextRepository {
  _ContextRepository({required this.data, this.failFirst = false});
  final SupportOrderContextData data;
  final bool failFirst;
  int calls = 0;
  @override
  Future<SupportOrderContextData> fetch(String orderId) async {
    calls++;
    if (failFirst && calls == 1) throw StateError('Fixture load error');
    return data;
  }
}
