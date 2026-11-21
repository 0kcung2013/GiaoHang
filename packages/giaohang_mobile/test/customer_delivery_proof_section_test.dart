import 'package:giaohang_mobile/core/models/delivery_proof_model.dart';
import 'package:giaohang_mobile/core/providers/customer_providers.dart';
import 'package:giaohang_mobile/features/customer/widgets/delivery_proof/customer_delivery_proof_section.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('customer can open pickup and delivery proof photos', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(375, 812);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final images = [
      _image(DeliveryProofStage.pickup),
      _image(DeliveryProofStage.delivery),
      _image(DeliveryProofStage.pickup, number: 2),
      _image(DeliveryProofStage.delivery, number: 2),
    ];

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          orderDeliveryProofsProvider.overrideWith(
            (ref, orderId) async => images,
          ),
        ],
        child: MaterialApp(
          home: Scaffold(
            body: MediaQuery(
              data: const MediaQueryData(
                size: Size(375, 812),
                textScaler: TextScaler.linear(1.6),
              ),
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(20),
                child: CustomerDeliveryProofSection(
                  orderId: 'order-1',
                  orderStatus: 'delivered',
                  imageBuilder: (context, url, semanticLabel, fit) {
                    return ColoredBox(
                      key: Key('$url-${fit.name}'),
                      color: Colors.orange,
                    );
                  },
                ),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Ảnh bàn giao'), findsOneWidget);
    expect(find.text('Ảnh nhận hàng'), findsOneWidget);
    expect(find.text('Ảnh giao hàng'), findsOneWidget);
    expect(find.text('Ảnh nhận hàng 2'), findsOneWidget);
    expect(find.text('Ảnh giao hàng 2'), findsOneWidget);
    expect(find.byKey(const Key('https://proof/pickup-cover')), findsOneWidget);
    expect(
      find.byKey(const Key('https://proof/delivery-cover')),
      findsOneWidget,
    );
    expect(tester.takeException(), isNull);

    await tester.tap(find.text('Ảnh nhận hàng'));
    await tester.pumpAndSettle();

    expect(find.byIcon(Icons.close_rounded), findsOneWidget);
    expect(
      find.byKey(const Key('https://proof/pickup-contain')),
      findsOneWidget,
    );
    expect(tester.takeException(), isNull);

    await tester.tap(find.byTooltip('Đóng'));
    await tester.pumpAndSettle();
    final extra = find.text('Ảnh nhận hàng 2');
    await tester.ensureVisible(extra);
    await tester.tap(extra);
    await tester.pumpAndSettle();
    expect(
      find.byKey(const Key('https://proof/pickup_2-contain')),
      findsOneWidget,
    );
    await tester.tap(find.byTooltip('Đóng'));
    await tester.pumpAndSettle();
    final extraDelivery = find.text('Ảnh giao hàng 2');
    await tester.ensureVisible(extraDelivery);
    await tester.tap(extraDelivery);
    await tester.pumpAndSettle();
    expect(
      find.byKey(const Key('https://proof/delivery_2-contain')),
      findsOneWidget,
    );
  });
}

DeliveryProofImageModel _image(DeliveryProofStage stage, {int? number}) {
  final stageValue = number == null ? stage.value : '${stage.value}_$number';
  return DeliveryProofImageModel(
    proof: DeliveryProofModel.fromJson({
      'id': '$stageValue-proof',
      'order_id': 'order-1',
      'driver_id': 'driver-1',
      'stage': stageValue,
      'storage_path': 'driver-1/order-1/$stageValue',
      'captured_at': '2026-07-30T12:00:00Z',
    }),
    imageUrl: 'https://proof/$stageValue',
  );
}
