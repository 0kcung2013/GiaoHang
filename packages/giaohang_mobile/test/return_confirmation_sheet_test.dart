import 'dart:convert';
import 'dart:async';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:giaohang_mobile/core/services/delivery_proof_watermark_service.dart';
import 'package:giaohang_mobile/features/returns/sheets/driver_return_confirmation_sheet.dart';
import 'package:giaohang_mobile/features/returns/widgets/return_signature_pad.dart';
import 'package:giaohang_mobile/features/driver/screens/widgets/driver_stitch_theme.dart';
import 'package:image_picker/image_picker.dart';
import 'helpers/utraffic_capture_fonts.dart';

void main() {
  setUpAll(prepareUtrafficCaptureFonts);
  for (final size in [const Size(390, 844), const Size(320, 568)]) {
    testWidgets(
      'five photos, step back and failed submit retain evidence at $size',
      (tester) async {
        tester.view.physicalSize = size;
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);
        var submissions = 0;
        var submitted = Completer<void>();
        final results = <DriverReturnConfirmationResult>[];
        final bytes = base64Decode(
          'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAQAAAC1HAwCAAAAC0lEQVR42mNk+A8AAQUBAScY42YAAAAASUVORK5CYII=',
        );
        await tester.pumpWidget(
          RepaintBoundary(
            key: const Key('return-confirmation-capture'),
            child: MaterialApp(
              theme: DriverStitchTheme.build(),
              debugShowCheckedModeBanner: false,
              builder: (context, child) => MediaQuery(
                data: MediaQuery.of(context).copyWith(
                  textScaler: TextScaler.linear(size.width == 320 ? 1.6 : 1),
                ),
                child: child!,
              ),
              home: Builder(
                builder: (context) => Scaffold(
                  body: TextButton(
                    onPressed: () => showDriverReturnConfirmationSheet(
                      context,
                      locationProvider: () => const DeliveryProofLocation(
                        latitude: 10.77,
                        longitude: 106.7,
                      ),
                      capturePhoto: () async => XFile.fromData(
                        bytes,
                        name: 'proof.png',
                        mimeType: 'image/png',
                      ),
                      resolveAddress: (_) async => 'Điểm hoàn',
                      watermarkPhoto:
                          ({
                            required source,
                            required capturedAt,
                            required location,
                            required address,
                          }) async => source,
                      onConfirm: (result) async {
                        submissions++;
                        results.add(result);
                        submitted.complete();
                        if (submissions == 1) throw StateError('offline');
                      },
                    ),
                    child: const Text('Mở xác nhận'),
                  ),
                ),
              ),
            ),
          ),
        );
        await tester.tap(find.text('Mở xác nhận'));
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const Key('return-proof-next')));
        await tester.pumpAndSettle();
        expect(find.textContaining('Chụp từ 1 đến 5 ảnh'), findsOneWidget);
        for (var i = 0; i < 5; i++) {
          final add = find.text(i == 0 ? 'Chụp ảnh' : 'Thêm ảnh');
          await tester.ensureVisible(add);
          await tester.tap(add);
          await tester.pumpAndSettle();
        }
        expect(find.text('5/5'), findsOneWidget);
        expect(find.text('Thêm ảnh'), findsNothing);
        await tester.ensureVisible(find.byKey(const Key('return-proof-next')));
        await tester.tap(find.byKey(const Key('return-proof-next')));
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const Key('confirm-order-return')));
        await tester.pumpAndSettle();
        expect(submissions, 0);
        await tester.enterText(
          find.byKey(const Key('return-receiver-name')),
          'Nguyễn Văn An',
        );
        final pad = find.byKey(const Key('return-signature-pad'));
        await tester.ensureVisible(pad);
        final gesture = await tester.startGesture(tester.getCenter(pad));
        for (var point = 0; point < 10; point++) {
          await gesture.moveBy(const Offset(15, 2));
          await tester.pump();
        }
        await gesture.up();
        await tester.pumpAndSettle();
        await tester.tap(find.text('Quay lại'));
        await tester.pumpAndSettle();
        expect(find.text('5/5'), findsOneWidget);
        await tester.ensureVisible(find.byKey(const Key('return-proof-next')));
        await tester.tap(find.byKey(const Key('return-proof-next')));
        await tester.pumpAndSettle();
        expect(find.text('Nguyễn Văn An'), findsOneWidget);
        if (size.width == 390 &&
            Platform.environment['CAPTURE_RETURNS_UI_DIR'] != null) {
          await tester.runAsync(() async {
            final boundary = tester.renderObject<RenderRepaintBoundary>(
              find.byKey(const Key('return-confirmation-capture')),
            );
            final image = await boundary.toImage();
            final data = await image.toByteData(format: ui.ImageByteFormat.png);
            final dir = Platform.environment['CAPTURE_RETURNS_UI_DIR']!;
            Directory(dir).createSync(recursive: true);
            File(
              '$dir/return_signature_mobile.png',
            ).writeAsBytesSync(data!.buffer.asUint8List());
            image.dispose();
          });
        }
        for (var attempt = 0; attempt < 2; attempt++) {
          await tester.ensureVisible(
            find.byKey(const Key('confirm-order-return')),
          );
          submitted = Completer<void>();
          await tester.tap(find.byKey(const Key('confirm-order-return')));
          for (var frame = 0; frame < 40 && !submitted.isCompleted; frame++) {
            await tester.runAsync(
              () => Future<void>.delayed(const Duration(milliseconds: 10)),
            );
            await tester.pump();
          }
          expect(
            submitted.isCompleted,
            isTrue,
            reason: tester
                .widgetList<Text>(find.byType(Text))
                .map((text) => text.data)
                .join(' | '),
          );
          await tester.pumpAndSettle();
          if (attempt == 0) {
            expect(
              find.textContaining('Chưa thể hoàn tất đơn'),
              findsOneWidget,
            );
            expect(find.text('Nguyễn Văn An'), findsOneWidget);
          }
        }
        expect(submissions, 2);
        expect(results.last.photos, hasLength(5));
        expect(
          identical(results.first.signature, results.last.signature),
          isTrue,
        );
        expect(await results.last.signature.readAsBytes(), isNotEmpty);
        expect(find.text('Xác nhận đã hoàn hàng'), findsNothing);
        expect(tester.takeException(), isNull);
      },
    );
  }
  test('signature rejects a tap or short stroke', () {
    expect(
      const ReturnSignature([
        [Offset(.5, .5)],
      ]).isValid,
      isFalse,
    );
    expect(
      const ReturnSignature([
        [Offset(.5, .5), Offset(.51, .5)],
      ]).isValid,
      isFalse,
    );
  });
}
