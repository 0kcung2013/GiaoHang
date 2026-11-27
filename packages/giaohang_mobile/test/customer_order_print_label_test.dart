import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:giaohang_mobile/core/models/order_model.dart';
import 'package:giaohang_mobile/features/customer/screens/order/dialogs/widgets/order_print_label_action.dart';
import 'package:giaohang_mobile/features/customer/screens/order/print_label/order_label_print_document.dart';
import 'package:giaohang_mobile/features/customer/screens/order/print_label/order_label_qr.dart';
import 'package:giaohang_mobile/features/customer/screens/order/print_label/order_label_summary.dart';
import 'package:giaohang_mobile/features/customer/screens/order/print_label/order_print_label_sheet.dart';
import 'package:giaohang_mobile/features/customer/screens/order/print_label/order_print_label_strings.dart';
import 'package:giaohang_mobile/features/customer/screens/order/print_label/order_shipping_label.dart';

void main() {
  testWidgets('customer opens the A6 preview from order details', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Padding(
            padding: const EdgeInsets.all(20),
            child: OrderPrintLabelAction(order: _order()),
          ),
        ),
      ),
    );

    await tester.tap(find.byKey(orderPrintLabelActionKey));
    await tester.pumpAndSettle();

    expect(find.byKey(orderPrintLabelSheetKey), findsOneWidget);
    expect(find.byKey(orderShippingLabelKey), findsOneWidget);
    expect(find.byKey(orderShippingLabelQrKey), findsNothing);
    expect(
      find.text(
        kIsWeb
            ? OrderPrintLabelStrings.lanNotice
            : OrderPrintLabelStrings.nativeNotice,
      ),
      findsOneWidget,
    );
    expect(find.text('GH-2026-001'), findsOneWidget);
    expect(find.text('Nguyễn Minh Anh'), findsOneWidget);
    expect(find.textContaining('58 Lê Lợi'), findsOneWidget);
    expect(find.text('THU HỘ · 150.000 ₫'), findsOneWidget);

    expect(
      find.byKey(orderPrintLabelButtonKey),
      kIsWeb ? findsOneWidget : findsNothing,
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('shipping label preserves the A6 aspect ratio with a real QR', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Center(
            child: SizedBox(
              width: 300,
              child: OrderShippingLabel(
                order: _order(),
                qrSvg: orderLabelQrSvg(_scanLink()),
              ),
            ),
          ),
        ),
      ),
    );

    final size = tester.getSize(find.byKey(orderShippingLabelKey));
    expect(size.width / size.height, closeTo(105 / 148, 0.001));
    expect(find.byKey(orderShippingLabelQrKey), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  test('QR link carries only the order summary, including legacy IDs', () {
    final link = _scanLink();
    expect(link.origin, 'http://192.168.1.10:8080');
    expect(link.path, '/tra-cuu.html');
    expect(link.query, isEmpty);
    expect(Uri.splitQueryString(link.fragment), {
      'm': 'GH-2026-001',
      's': 'Đã xác nhận',
      'c': '150000',
    });
    final olderOrder = _order().copyWith(trackingCode: '');
    final olderLink = OrderLabelSummary.fromOrder(
      olderOrder,
    ).scanLink(link, statusLabel: 'Đã xác nhận');
    expect(Uri.splitQueryString(olderLink.fragment)['m'], '#order-12');
  });

  test('print document repeats the label and escapes order text', () {
    final order = _order().copyWith(note: '<script>bad</script>');
    final document = orderLabelPrintDocument(
      order: order,
      summary: OrderLabelSummary.fromOrder(order),
      copies: 2,
      qrSvg: orderLabelQrSvg(_scanLink()),
    );
    expect('<article>'.allMatches(document), hasLength(2));
    expect('<svg'.allMatches(document), hasLength(2));
    expect(document, contains('size: 105mm 148mm'));
    expect(document, contains('&lt;script&gt;'));
    expect(document, isNot(contains('<script>')));
  });
}

Uri _scanLink() => OrderLabelSummary.fromOrder(
  _order(),
).scanLink(Uri.parse('http://192.168.1.10:8080/'), statusLabel: 'Đã xác nhận');

OrderModel _order() {
  final now = DateTime(2026, 9, 17, 10, 30);
  return OrderModel(
    id: 'order-12345678',
    customerId: 'customer-1',
    status: 'confirmed',
    pickupAddress: '12 Nguyễn Trãi, Quận 1',
    pickupLat: 10.76,
    pickupLng: 106.66,
    deliveryAddress: '58 Lê Lợi, Quận 3, Thành phố Hồ Chí Minh',
    deliveryLat: 10.78,
    deliveryLng: 106.68,
    totalPrice: 185000,
    note: 'Gọi người nhận trước khi giao.',
    createdAt: now,
    trackingCode: 'GH-2026-001',
    recipientName: 'Nguyễn Minh Anh',
    recipientPhone: '0901 234 567',
    itemName: 'Bánh kem sinh nhật',
    itemCategory: 'food',
    itemDescription: 'Giữ hộp thẳng và giao nhẹ tay',
    deliveryFee: 35000,
    serviceType: 'fragile',
    paymentMethod: 'cash',
    codCollectionAmount: 150000,
    receiverCollectionAmount: 150000,
    updatedAt: now,
  );
}
