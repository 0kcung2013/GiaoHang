import 'dart:io';
import 'dart:ui' as ui;
import 'package:flutter/rendering.dart';
import 'helpers/utraffic_capture_fonts.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:latlong2/latlong.dart';
import 'package:giaohang_mobile/core/models/order_model.dart';
import 'package:giaohang_mobile/core/services/osrm_service.dart';
import 'package:giaohang_mobile/features/customer/screens/create_order/models/address_picker_result.dart';
import 'package:giaohang_mobile/features/customer/screens/order/edit/customer_order_edit_service.dart';
import 'package:giaohang_mobile/features/customer/screens/order/edit/order_edit_draft.dart';
import 'package:giaohang_mobile/features/customer/screens/order/edit/order_edit_sheet.dart';
import 'package:giaohang_mobile/features/customer/screens/order/edit/order_edit_strings.dart';
import 'customer_order_pagination_test.dart' show fixtureOrder;

class FakeEditService extends CustomerOrderEditService {
  FakeEditService() : super(invoke: (_, _) async => {});
  int saves = 0, quotes = 0;
  OrderEditDraft? saved;
  String? failure;
  @override
  Future<OrderEditQuote> quote(OrderModel order, OrderEditDraft draft) async {
    quotes++;
    return const OrderEditQuote(distanceMeters: 4000, deliveryFee: 28000);
  }

  @override
  Future<OrderModel> save(
    OrderModel order,
    OrderEditDraft draft,
    OrderEditQuote? quote,
  ) async {
    saves++;
    saved = draft;
    if (failure != null) throw OrderEditException(failure!);
    return order.copyWith(
      recipientName: draft.recipientName,
      pickupLat: draft.pickup.position.latitude,
    );
  }
}

class LegacyEditRoute extends OsrmService {
  @override
  Future<OsrmRouteResult?> getRoute({
    required double startLat,
    required double startLng,
    required double endLat,
    required double endLng,
  }) async => const OsrmRouteResult(
    points: [LatLng(10.78, 106.7), LatLng(10.79, 106.71)],
    distanceMeters: 12000,
    durationSeconds: 1200,
  );
}

Widget editHarness(
  CustomerOrderEditService service, {
  double scale = 1,
  OrderModel? order,
}) => ProviderScope(
  overrides: [customerOrderEditServiceProvider.overrideWithValue(service)],
  child: MaterialApp(
    builder: (context, child) => MediaQuery(
      data: MediaQuery.of(
        context,
      ).copyWith(textScaler: TextScaler.linear(scale)),
      child: child!,
    ),
    home: Scaffold(
      body: Builder(
        builder: (context) => TextButton(
          child: const Text('Open'),
          onPressed: () => showModalBottomSheet<void>(
            context: context,
            isScrollControlled: true,
            builder: (_) => RepaintBoundary(
              key: const Key('capture-edit'),
              child: OrderEditSheet(
                order: order ?? fixtureOrder(0),
                locationPicker: (context, pickup, current, reference) async =>
                    const MapPickerResult(
                      position: LatLng(10.8, 106.72),
                      formattedAddress: 'Địa chỉ mới từ bản đồ',
                      addressDetail: 'Số 10',
                      deliveryNote: 'Cổng bên trái',
                    ),
              ),
            ),
          ),
        ),
      ),
    ),
  ),
);

void main() {
  setUpAll(prepareUtrafficCaptureFonts);
  test(
    'legacy orders without policy retain the server legacy distance tiers',
    () async {
      final order = fixtureOrder(0);
      final draft = OrderEditDraft(
        pickup: orderEditLocation(order, pickup: true),
        delivery: orderEditLocation(order, pickup: false),
        recipientName: 'Tên',
        recipientPhone: '0901234567',
        itemName: 'Bánh',
        itemDescription: '',
        note: '',
      );
      final service = CustomerOrderEditService(
        invoke: (_, _) async => {},
        osrm: LegacyEditRoute(),
      );
      final quote = await service.quote(order, draft);
      expect(quote.deliveryFee, 66000);
    },
  );
  testWidgets('save error keeps the entered form, capture edit surface', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final service = FakeEditService()..failure = OrderEditStrings.stale;
    await tester.pumpWidget(editHarness(service));
    await tester.tap(find.text('Open'));
    await tester.pumpAndSettle();
    if (Platform.environment['CAPTURE_ORDER_UI'] == '1') {
      final boundary = tester.renderObject<RenderRepaintBoundary>(
        find.byKey(const Key('capture-edit')),
      );
      await tester.runAsync(() async {
        final img = await boundary.toImage(pixelRatio: 2);
        final data = await img.toByteData(format: ui.ImageByteFormat.png);
        await File(
          '../../artifacts/customer_order_edit_390.png',
        ).writeAsBytes(data!.buffer.asUint8List());
        img.dispose();
      });
    }
    await tester.tap(find.text(OrderEditStrings.save));
    await tester.pumpAndSettle();
    expect(service.saves, 1);
    expect(find.text(OrderEditStrings.stale), findsOneWidget);
    expect(find.byType(OrderEditSheet), findsOneWidget);
    expect(find.text('Nguyễn Minh Anh'), findsOneWidget);
  });

  testWidgets('editing cargo saves even when JSON rounded a saved coordinate', (
    tester,
  ) async {
    final stored = fixtureOrder(0).copyWith(pickupLat: 10.781234567890123);
    final displayed = stored.copyWith(pickupLat: 10.7812345678901);
    final service = CustomerOrderEditService(
      invoke: (name, params) async {
        expect(name, 'update_customer_order');
        final changes = params['p_changes'] as Map<String, dynamic>;
        final submittedLatitude = changes['pickup_lat'] ?? stored.pickupLat;
        if (submittedLatitude != stored.pickupLat &&
            changes['quoted_distance_m'] == null) {
          throw Exception('ORDER_EDIT_QUOTE_REQUIRED');
        }
        expect(changes['item_name'], 'Hộp bánh mới');
        return stored
            .copyWith(itemName: changes['item_name'] as String)
            .toJson();
      },
    );
    await tester.pumpWidget(editHarness(service, order: displayed));
    await tester.tap(find.text('Open'));
    await tester.pumpAndSettle();
    final itemName = find.byType(TextFormField).at(2);
    await tester.ensureVisible(itemName);
    await tester.enterText(itemName, 'Hộp bánh mới');
    await tester.tap(find.text(OrderEditStrings.save));
    await tester.pumpAndSettle();

    expect(find.text(OrderEditStrings.routeRequired), findsNothing);
    expect(find.byType(OrderEditSheet), findsNothing);
  });
  test('only unassigned pending/confirmed orders can edit', () {
    final order = fixtureOrder(0);
    expect(canEditCustomerOrder(order), isTrue);
    expect(canEditCustomerOrder(order.copyWith(status: 'confirmed')), isTrue);
    for (final status in [
      'assigned',
      'picking_up',
      'delivering',
      'delivered',
      'cancelled',
      'returned',
    ]) {
      expect(canEditCustomerOrder(order.copyWith(status: status)), isFalse);
    }
    expect(canEditCustomerOrder(order.copyWith(driverId: 'driver')), isFalse);
    expect(
      canEditCustomerOrder(order.copyWith(actualPickedUpAt: DateTime.now())),
      isFalse,
    );
  });
  test('command sends the version and only changed location fields', () async {
    final order = fixtureOrder(0);
    Map<String, dynamic>? params;
    final service = CustomerOrderEditService(
      invoke: (name, p) async {
        expect(name, 'update_customer_order');
        params = p;
        return order.toJson();
      },
    );
    final delivery = orderEditLocation(order, pickup: false);
    OrderEditDraft draftFor(MapPickerResult delivery) => OrderEditDraft(
      pickup: orderEditLocation(order, pickup: true),
      delivery: delivery,
      recipientName: 'Tên mới',
      recipientPhone: '0901234567',
      itemName: 'Bánh',
      itemDescription: 'Giữ thẳng',
      note: 'Gọi trước',
    );
    const quote = OrderEditQuote(distanceMeters: 4000, deliveryFee: 28000);
    await service.save(order, draftFor(delivery), quote);
    final changes = params!['p_changes'] as Map;
    expect(
      params!['p_expected_updated_at'],
      order.updatedAt.toUtc().toIso8601String(),
    );
    expect(changes, {
      'recipient_name': 'Tên mới',
      'recipient_phone': '0901234567',
      'item_name': 'Bánh',
      'item_description': 'Giữ thẳng',
      'note': 'Gọi trước',
    });

    await service.save(
      order,
      draftFor(
        MapPickerResult(
          position: delivery.position,
          formattedAddress: 'Địa chỉ mới',
          addressDetail: '',
          deliveryNote: '',
        ),
      ),
      quote,
    );
    expect(params!['p_changes'], {
      ...changes,
      'delivery_address': 'Địa chỉ mới',
    });

    await service.save(
      order,
      draftFor(
        MapPickerResult(
          position: LatLng(10.8, order.deliveryLng),
          formattedAddress: 'Địa chỉ mới',
          addressDetail: '',
          deliveryNote: '',
        ),
      ),
      quote,
    );
    expect(params!['p_changes'], {
      ...changes,
      'delivery_address': 'Địa chỉ mới',
      'delivery_lat': 10.8,
      'quoted_distance_m': 4000.0,
      'quoted_delivery_fee': 28000,
    });
  });
  test('server conflicts and paid fee errors are actionable', () async {
    final order = fixtureOrder(0);
    final draft = OrderEditDraft(
      pickup: orderEditLocation(order, pickup: true),
      delivery: orderEditLocation(order, pickup: false),
      recipientName: 'Tên',
      recipientPhone: '0901234567',
      itemName: 'Bánh',
      itemDescription: '',
      note: '',
    );
    for (final pair in {
      'ORDER_EDIT_STALE': OrderEditStrings.stale,
      'ORDER_EDIT_LOCKED': OrderEditStrings.locked,
      'ORDER_EDIT_PAID_FEE_LOCKED': OrderEditStrings.paidFeeLocked,
    }.entries) {
      final service = CustomerOrderEditService(
        invoke: (_, _) async => throw Exception(pair.key),
      );
      await expectLater(
        service.save(order, draft, null),
        throwsA(
          isA<OrderEditException>().having(
            (e) => e.message,
            'message',
            pair.value,
          ),
        ),
      );
    }
  });
  testWidgets(
    'position edit requires new quote, preserves notes and saves chosen coordinates',
    (tester) async {
      final service = FakeEditService();
      await tester.pumpWidget(editHarness(service));
      await tester.tap(find.text('Open'));
      await tester.pumpAndSettle();
      await tester.tap(find.text(OrderEditStrings.pickup));
      await tester.pumpAndSettle();
      expect(find.text('Số 10, Địa chỉ mới từ bản đồ'), findsOneWidget);
      final before = tester.widget<FilledButton>(find.byType(FilledButton));
      expect(before.onPressed, isNull);
      await tester.tap(find.text(OrderEditStrings.quote));
      await tester.pumpAndSettle();
      expect(service.quotes, 1);
      expect(find.textContaining('28.000đ'), findsWidgets);
      await tester.tap(find.text(OrderEditStrings.save));
      await tester.pumpAndSettle();
      expect(service.saves, 1);
      expect(service.saved!.pickup.position, const LatLng(10.8, 106.72));
      expect(
        service.saved!.toJson(fixtureOrder(0))['note'],
        contains('Cổng bên trái'),
      );
      expect(find.byType(OrderEditSheet), findsNothing);
    },
  );
  testWidgets('empty recipient and invalid phone prevent saving', (
    tester,
  ) async {
    final service = FakeEditService();
    await tester.pumpWidget(editHarness(service));
    await tester.tap(find.text('Open'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextFormField).at(0), '');
    await tester.enterText(find.byType(TextFormField).at(1), '123');
    await tester.tap(find.text(OrderEditStrings.save));
    await tester.pumpAndSettle();
    expect(service.saves, 0);
    expect(find.text(OrderEditStrings.requiredField), findsOneWidget);
  });
  for (final size in [
    const Size(320, 568),
    const Size(390, 844),
    const Size(844, 390),
  ]) {
    testWidgets('edit sheet fits $size with keyboard and 160% text', (
      tester,
    ) async {
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      await tester.pumpWidget(editHarness(FakeEditService(), scale: 1.6));
      await tester.tap(find.text('Open'));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      await tester.ensureVisible(find.byType(TextFormField).at(0));
      tester.view.viewInsets = const FakeViewPadding(bottom: 240);
      addTearDown(tester.view.resetViewInsets);
      await tester.pump();
      await tester.tap(find.byType(TextFormField).at(0));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    });
  }
}
