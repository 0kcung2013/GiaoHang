import 'dart:convert';

import 'package:giaohang_mobile/core/models/order_model.dart';
import 'package:giaohang_mobile/features/driver/screens/navigation/models/driver_delivery_workflow.dart';
import 'package:giaohang_mobile/features/driver/screens/navigation/widgets/driver_delivery_confirmation_sheet.dart';
import 'package:giaohang_mobile/core/services/delivery_proof_watermark_service.dart';
import 'package:giaohang_mobile/features/order_handoff/data/pickup_handoff_service.dart';
import 'package:giaohang_mobile/features/order_handoff/pickup_handoff_strings.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image_picker/image_picker.dart';

void main() {
  for (final amount in [0, 150000]) {
    testWidgets(
      'delivery displays the amount due without a checklist, collection=$amount',
      (tester) async {
        await tester.pumpWidget(
          MaterialApp(
            home: Builder(
              builder: (context) => Scaffold(
                body: TextButton(
                  onPressed: () => showDriverDeliveryConfirmationSheet(
                    context: context,
                    action: DriverDeliveryAction.confirmDelivery,
                    order: _pickupOrder().copyWith(
                      status: 'delivering',
                      receiverCollectionAmount: amount,
                    ),
                    locationProvider: () => const DeliveryProofLocation(
                      latitude: 10.776,
                      longitude: 106.701,
                    ),
                  ),
                  child: const Text('Mở xác nhận'),
                ),
              ),
            ),
          ),
        );
        await tester.tap(find.text('Mở xác nhận'));
        await tester.pumpAndSettle();

        expect(
          find.textContaining('Cần thu từ người nhận'),
          amount == 0 ? findsNothing : findsOneWidget,
        );
        expect(
          find.text('Đã giao đúng người nhận hoặc người được ủy quyền'),
          findsNothing,
        );
        expect(_confirmButton(tester).onPressed, isNull);
        expect(tester.takeException(), isNull);
      },
    );
  }

  for (final size in [
    const Size(320, 568),
    const Size(390, 844),
    const Size(640, 360),
  ]) {
    testWidgets(
      'delivery can confirm as soon as it has a photo and keeps photos for retry at $size',
      (tester) async {
        tester.view.devicePixelRatio = 1;
        tester.view.physicalSize = size;
        addTearDown(tester.view.reset);
        final captures = <XFile>[];
        final attempts = <List<DeliveryProofCapture>>[];
        final png = base64Decode(
          'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAQAAAC1HAwCAAAAC0lEQVR42mNk+A8AAQUBAScY42YAAAAASUVORK5CYII=',
        );

        await tester.pumpWidget(
          MaterialApp(
            builder: (context, child) => MediaQuery(
              data: MediaQuery.of(context).copyWith(
                textScaler: TextScaler.linear(size.width == 320 ? 1.6 : 1),
              ),
              child: child!,
            ),
            home: Builder(
              builder: (context) => Scaffold(
                body: TextButton(
                  onPressed: () => showDriverDeliveryConfirmationSheet(
                    context: context,
                    action: DriverDeliveryAction.confirmDelivery,
                    order: _pickupOrder().copyWith(status: 'delivering'),
                    locationProvider: () => const DeliveryProofLocation(
                      latitude: 10.776,
                      longitude: 106.701,
                    ),
                    resolveAddress: (_) async => '25 Lê Lợi',
                    capturePhoto: () async {
                      final photo = XFile.fromData(png, mimeType: 'image/png');
                      captures.add(photo);
                      return photo;
                    },
                    watermarkPhoto:
                        ({
                          required source,
                          required capturedAt,
                          required location,
                          required address,
                        }) async => source,
                    onConfirm: (result) async {
                      attempts.add(result.deliveryProofs);
                      if (attempts.length == 1) {
                        throw StateError('Lỗi tải ảnh kiểm thử');
                      }
                    },
                  ),
                  child: const Text('Mở xác nhận'),
                ),
              ),
            ),
          ),
        );
        await tester.tap(find.text('Mở xác nhận'));
        await tester.pumpAndSettle();

        final confirm = find.text('Hoàn tất giao hàng');
        expect(confirm.hitTestable(), findsOneWidget);
        expect(
          find.textContaining('Cần thu từ người nhận').hitTestable(),
          findsOneWidget,
        );
        expect(find.text('Ảnh giao hàng'), findsOneWidget);
        expect(find.text('0/5'), findsOneWidget);
        expect(_confirmButton(tester).onPressed, isNull);
        for (var count = 1; count <= 5; count++) {
          final add = find.text(count == 1 ? 'Chụp ảnh' : 'Thêm ảnh');
          await tester.ensureVisible(add);
          await tester.tap(add);
          await tester.pumpAndSettle();
          expect(find.text('$count/5'), findsOneWidget);
          expect(_confirmButton(tester).onPressed, isNotNull);
        }
        expect(find.text('Thêm ảnh'), findsNothing);
        await tester.tap(confirm);
        await tester.pumpAndSettle();
        expect(
          find.textContaining('Lỗi tải ảnh kiểm thử').hitTestable(),
          findsOneWidget,
        );
        expect(find.text('5/5'), findsOneWidget);

        final remove = find.byTooltip('Xóa ảnh 1');
        await tester.ensureVisible(remove);
        await tester.tap(remove);
        await tester.pumpAndSettle();
        expect(find.text('4/5'), findsOneWidget);
        expect(find.text('Thêm ảnh'), findsOneWidget);
        await tester.tap(confirm);
        await tester.pumpAndSettle();
        expect(find.text('Hoàn tất đơn hàng?'), findsNothing);
        expect(attempts.first.map((photo) => photo.image), captures);
        expect(attempts.last.map((photo) => photo.image), captures.skip(1));
        expect(attempts.last.first.location.latitude, 10.776);
        expect(tester.takeException(), isNull);
      },
    );
  }

  for (final size in [
    const Size(320, 568),
    const Size(390, 844),
    const Size(1024, 768),
  ]) {
    testWidgets('pickup photo limit, review and code retry at $size', (
      tester,
    ) async {
      DriverDeliveryConfirmationResult? result;
      var attempts = 0;
      final captures = <XFile>[];
      final photoCounts = <int>[];
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = size;
      addTearDown(tester.view.reset);
      final pngBytes = base64Decode(
        'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAQAAAC1HAwCAAAAC0lEQVR42mNk+A8AAQUBAScY42YAAAAASUVORK5CYII=',
      );

      await tester.pumpWidget(
        MaterialApp(
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(context).copyWith(
              textScaler: TextScaler.linear(size.width == 320 ? 1.6 : 1),
            ),
            child: child!,
          ),
          home: Builder(
            builder: (context) {
              return Scaffold(
                body: Center(
                  child: FilledButton(
                    onPressed: () async {
                      result = await showDriverDeliveryConfirmationSheet(
                        context: context,
                        action: DriverDeliveryAction.confirmPickup,
                        order: _pickupOrder(),
                        onConfirm: (confirmation) async {
                          attempts++;
                          photoCounts.add(confirmation.pickupProofs.length);
                          if (attempts == 1) {
                            throw const PickupHandoffException(
                              PickupHandoffStrings.codeInvalid,
                            );
                          }
                        },
                        locationProvider: () => const DeliveryProofLocation(
                          latitude: 10.773,
                          longitude: 106.703,
                        ),
                        capturePhoto: () async {
                          final image = XFile.fromData(
                            pngBytes,
                            mimeType: 'image/png',
                          );
                          captures.add(image);
                          return image;
                        },
                        resolveAddress: (_) async =>
                            '12 Nguyễn Huệ, Quận 1, Hồ Chí Minh',
                        watermarkPhoto:
                            ({
                              required source,
                              required capturedAt,
                              required location,
                              required address,
                            }) async => source,
                      );
                    },
                    child: const Text('Mở xác nhận'),
                  ),
                ),
              );
            },
          ),
        ),
      );

      await tester.tap(find.text('Mở xác nhận'));
      await tester.pumpAndSettle();

      expect(find.text('Ảnh kiện hàng'), findsOneWidget);
      expect(find.byType(CheckboxListTile), findsNothing);
      expect(find.text('0/5'), findsOneWidget);
      expect(_confirmButton(tester).onPressed, isNull);

      for (var count = 1; count <= 5; count++) {
        final add = find.text(count == 1 ? 'Chụp ảnh' : 'Thêm ảnh');
        await tester.ensureVisible(add);
        await tester.tap(add);
        await tester.pumpAndSettle();
        expect(find.text('$count/5'), findsOneWidget);
      }
      expect(find.text('Thêm ảnh'), findsNothing);
      expect(_confirmButton(tester).onPressed, isNull);

      expect(find.textContaining('Đã ứng'), findsNothing);
      expect(_confirmButton(tester).onPressed, isNull);
      await tester.ensureVisible(find.byKey(const Key('pickup-code-input')));
      await tester.enterText(
        find.byKey(const Key('pickup-code-input')),
        '0012',
      );
      await tester.pump();
      expect(_confirmButton(tester).onPressed, isNotNull);
      tester.view.viewInsets = const FakeViewPadding(bottom: 235);
      await tester.pump();
      final confirm = find.text('Xác nhận nhận hàng');
      expect(confirm.hitTestable(), findsOneWidget);
      await tester.tap(confirm);
      tester.view.resetViewInsets();
      await tester.pumpAndSettle();

      expect(result, isNull);
      expect(
        find.text(PickupHandoffStrings.codeInvalid).hitTestable(),
        findsOneWidget,
      );
      expect(find.text('5/5'), findsOneWidget);
      expect(
        tester.widget<TextField>(find.byType(TextField)).controller?.text ??
            tester
                .widget<EditableText>(find.byType(EditableText))
                .controller
                .text,
        '0012',
      );
      expect(tester.takeException(), isNull);
      final removeFirst = find.byTooltip('Xóa ảnh 1');
      await tester.ensureVisible(removeFirst);
      await tester.tap(removeFirst);
      await tester.pumpAndSettle();
      expect(find.text('4/5'), findsOneWidget);
      expect(find.text('Thêm ảnh'), findsOneWidget);
      await tester.ensureVisible(find.text('Xác nhận nhận hàng'));
      await tester.tap(find.text('Xác nhận nhận hàng'));
      await tester.pumpAndSettle();

      expect(result?.proof?.image, isNotNull);
      expect(result?.pickupCode, '0012');
      expect(attempts, 2);
      expect(photoCounts, [5, 4]);
      expect(
        result?.pickupProofs.map((photo) => photo.image),
        captures.skip(1),
      );
      expect(result?.proof?.location.latitude, 10.773);
      expect(result?.proof?.address, '12 Nguyễn Huệ, Quận 1, Hồ Chí Minh');
    });
  }
}

FilledButton _confirmButton(WidgetTester tester) {
  return tester.widget<FilledButton>(
    find.byWidgetPredicate((widget) => widget is FilledButton).last,
  );
}

OrderModel _pickupOrder() {
  final now = DateTime(2026, 7, 29, 10);
  return OrderModel(
    id: 'order-proof',
    customerId: 'customer-1',
    driverId: 'driver-1',
    status: 'picking_up',
    pickupAddress: '12 Nguyễn Huệ, Quận 1',
    pickupLat: 10.773,
    pickupLng: 106.703,
    deliveryAddress: '25 Lê Lợi, Quận 1',
    deliveryLat: 10.776,
    deliveryLng: 106.701,
    recipientName: 'Nguyễn Văn A',
    recipientPhone: '0900000000',
    createdAt: now,
    trackingCode: 'GH-PROOF',
    deliveryFee: 30000,
    serviceType: 'standard',
    paymentMethod: 'cash',
    codCollectionAmount: 120000,
    driverAdvanceAmount: 120000,
    receiverCollectionAmount: 150000,
    updatedAt: now,
  );
}
