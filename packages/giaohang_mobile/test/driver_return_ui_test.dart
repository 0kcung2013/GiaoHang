import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:giaohang_domain/giaohang_domain.dart';
import 'package:giaohang_mobile/core/models/order_model.dart';
import 'package:giaohang_mobile/core/services/osrm_service.dart';
import 'package:giaohang_mobile/features/driver/screens/widgets/driver_stitch_theme.dart';
import 'package:giaohang_mobile/features/driver/screens/widgets/driver_ui_tokens.dart';
import 'package:giaohang_mobile/features/driver/widgets/driver_swipe_action.dart';
import 'package:giaohang_mobile/features/returns/models/return_map_snapshot.dart';
import 'package:giaohang_mobile/features/returns/sheets/cancel_return_sheet.dart';
import 'package:giaohang_mobile/features/returns/sheets/driver_return_confirmation_sheet.dart';
import 'package:giaohang_mobile/features/returns/sheets/return_success_dialog.dart';
import 'package:giaohang_mobile/features/returns/utils/return_navigation_strings.dart';
import 'package:giaohang_mobile/features/returns/widgets/driver_return_mission_card.dart';
import 'package:giaohang_mobile/features/returns/widgets/return_bottom_panel.dart';
import 'package:giaohang_mobile/features/returns/widgets/return_map_overlay.dart';
import 'package:giaohang_mobile/features/returns/widgets/return_order_details.dart';
import 'package:latlong2/latlong.dart';

import 'helpers/utraffic_capture_fonts.dart';

void main() {
  setUpAll(() async {
    await prepareUtrafficCaptureFonts();
  });

  final captureDir = Platform.environment['CAPTURE_RETURN_UI_DIR'];

  for (final (size, scale) in const [
    (Size(390, 844), 1.0),
    (Size(320, 568), 1.6),
    (Size(844, 390), 1.6),
  ]) {
    testWidgets(
      'driver return screens render cleanly without overflow at $size x$scale',
      (tester) async {
        tester.view.devicePixelRatio = 1;
        tester.view.physicalSize = size;
        addTearDown(tester.view.resetDevicePixelRatio);
        addTearDown(tester.view.resetPhysicalSize);

        final captureKey = GlobalKey();
        final order = _order();
        final returningMission = _mission(status: 'returning');
        final approvedMission = _mission(status: 'approved');

        final screens = <(String, Widget)>[
          (
            'return_mission_pickup',
            _returnScaffold(
              order: order,
              mission: returningMission,
              showPickup: true,
              handoffDistance: 786,
              onCancelReturn: () {},
            ),
          ),
          (
            'return_mission_delivery_tab',
            _returnScaffold(
              order: order,
              mission: approvedMission,
              showPickup: false,
              handoffDistance: 120,
            ),
          ),
          (
            'return_map_overlay',
            Scaffold(
              backgroundColor: const Color(0xFFE9EEF5),
              body: ReturnMapOverlay(
                state: const ReturnMapSnapshot(
                  distance: 1450,
                  duration: 240,
                  loading: false,
                  canStart: true,
                  running: false,
                  arrived: false,
                  step: OsrmNavigationStep(
                    location: LatLng(10.77, 106.70),
                    distanceMeters: 240,
                    durationSeconds: 35,
                    maneuverType: 'turn',
                    modifier: 'right',
                    roadName: 'Đường Nguyễn Huệ',
                  ),
                ),
                isReturnRoute: true,
                previewFailed: false,
                loading: false,
                distance: 1450,
                duration: 240,
                instruction: 'Rẽ phải vào Đường Nguyễn Huệ',
                onBack: () {},
                onStart: () {},
                onFollow: () {},
                onRetry: () {},
              ),
            ),
          ),
          (
            'return_mission_card',
            Scaffold(
              body: SafeArea(
                child: Padding(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      DriverReturnMissionCard(
                        mission: approvedMission,
                        onOpen: () {},
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ];

        for (final (name, screen) in screens) {
          await tester.pumpWidget(
            _driverApp(
              scale: scale,
              child: RepaintBoundary(key: captureKey, child: screen),
            ),
          );
          await tester.pumpAndSettle();
          expect(tester.takeException(), isNull, reason: name);

          if (name == 'return_mission_pickup' ||
              name == 'return_mission_delivery_tab') {
            expect(find.byType(DriverSwipeAction), findsOneWidget);
            final action = tester.widget<DriverSwipeAction>(
              find.byKey(const Key('return-primary-action')),
            );
            expect(action.label, ReturnNavigationStrings.swipeConfirmHandoff);
            expect(
              action.onCompleted,
              name == 'return_mission_pickup' ? isNotNull : isNull,
            );
          }

          if (name == 'return_mission_pickup') {
            final swipe = tester.widget<DriverSwipeAction>(
              find.byKey(const Key('return-primary-action')),
            );
            expect(
              swipe.accent,
              DriverColors.accent,
              reason: 'Swipe thumb must keep contrast on DriverStitchTheme',
            );
          }
          if (name == 'return_mission_card') {
            final button = tester.widget<FilledButton>(
              find.byKey(const Key('open-return-mission-button')),
            );
            expect(
              button.style?.foregroundColor?.resolve({}),
              DriverColors.textOnAccent,
            );
          }

          if (captureDir != null && size.width == 390 && scale == 1.0) {
            await _capture(tester, captureKey, '$captureDir/$name.png');
          }
        }

        // Verify confirmation sheet, cancel sheet, and success dialog.
        await tester.pumpWidget(
          RepaintBoundary(
            key: captureKey,
            child: _driverApp(
              scale: scale,
              child: Builder(
                builder: (context) => Scaffold(
                  body: Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        FilledButton(
                          key: const Key('open-confirm'),
                          onPressed: () => showDriverReturnConfirmationSheet(
                            context,
                            locationProvider: () => null,
                            onConfirm: (_) async {},
                          ),
                          child: const Text('Confirm'),
                        ),
                        FilledButton(
                          key: const Key('open-cancel'),
                          onPressed: () => showCancelReturnSheet(context),
                          child: const Text('Cancel'),
                        ),
                        FilledButton(
                          key: const Key('open-success'),
                          onPressed: () => showReturnSuccessDialog(
                            context,
                            returnFee: 18000,
                          ),
                          child: const Text('Success'),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        await tester.tap(find.byKey(const Key('open-confirm')));
        await tester.pumpAndSettle();
        expect(find.byKey(const Key('return-proof-next')), findsOneWidget);
        final confirmButton = tester.widget<FilledButton>(
          find.byKey(const Key('return-proof-next')),
        );
        expect(
          confirmButton.style?.backgroundColor?.resolve({}),
          DriverColors.accent,
        );
        expect(
          confirmButton.style?.foregroundColor?.resolve({}),
          DriverColors.textOnAccent,
        );
        await tester.tap(find.byKey(const Key('return-proof-next')));
        await tester.pumpAndSettle();
        expect(
          find.text('Chụp từ 1 đến 5 ảnh kiện hàng tại điểm hoàn.'),
          findsOneWidget,
        );
        expect(tester.takeException(), isNull, reason: 'confirm sheet');
        if (captureDir != null && size.width == 390 && scale == 1.0) {
          await _capture(
            tester,
            captureKey,
            '$captureDir/return_confirm_sheet.png',
          );
        }
        Navigator.of(
          tester.element(find.byKey(const Key('return-proof-next'))),
        ).pop();
        await tester.pumpAndSettle();

        await tester.tap(find.byKey(const Key('open-cancel')));
        await tester.pumpAndSettle();
        expect(
          find.byKey(const Key('return-confirm-redelivery')),
          findsOneWidget,
        );
        expect(tester.takeException(), isNull, reason: 'cancel sheet');
        if (captureDir != null && size.width == 390 && scale == 1.0) {
          await _capture(
            tester,
            captureKey,
            '$captureDir/return_cancel_sheet.png',
          );
        }
        await tester.tap(find.text(ReturnNavigationStrings.continueReturn));
        await tester.pumpAndSettle();

        await tester.tap(find.byKey(const Key('open-success')));
        await tester.pumpAndSettle();
        expect(find.text('Hoàn đơn thành công'), findsOneWidget);
        expect(find.text('Xong'), findsOneWidget);
        expect(tester.takeException(), isNull, reason: 'success dialog');
        if (captureDir != null && size.width == 390 && scale == 1.0) {
          await _capture(
            tester,
            captureKey,
            '$captureDir/return_success_dialog.png',
          );
        }
        await tester.tap(find.text('Xong'));
        await tester.pumpAndSettle();
      },
    );
  }
}

Widget _driverApp({required double scale, required Widget child}) =>
    MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: DriverStitchTheme.build(),
      builder: (context, inner) => MediaQuery(
        data: MediaQuery.of(context).copyWith(
          textScaler: TextScaler.linear(scale),
          disableAnimations: true,
        ),
        child: inner!,
      ),
      home: child,
    );

Widget _returnScaffold({
  required OrderModel order,
  required OrderReturn mission,
  required bool showPickup,
  required double handoffDistance,
  VoidCallback? onCancelReturn,
}) => Scaffold(
  backgroundColor: DriverColors.bgLight,
  body: SafeArea(
    bottom: false,
    child: SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
      child: ReturnOrderDetails(
        order: order,
        mission: mission,
        showPickup: showPickup,
        onSelectPickup: (_) {},
        onOpenMap: () {},
      ),
    ),
  ),
  bottomNavigationBar: ReturnBottomPanel(
    mission: mission,
    loading: false,
    submitting: false,
    distance: 1450,
    duration: 240,
    handoffDistance: handoffDistance,
    error: null,
    onRefresh: () {},
    onAction: () {},
    onCancelReturn: onCancelReturn,
  ),
);

OrderModel _order() => OrderModel(
  id: 'order-return-ui',
  customerId: 'customer-1',
  driverId: 'driver-1',
  status: 'returning',
  trackingCode: 'GH-2311-0821',
  pickupAddress: '12 Nguyễn Huệ, Phường Bến Nghé, Quận 1, TP.HCM',
  pickupLat: 10.77,
  pickupLng: 106.70,
  deliveryAddress: '45 Điện Biên Phủ, Phường 15, Bình Thạnh, TP.HCM',
  deliveryLat: 10.78,
  deliveryLng: 106.71,
  recipientName: 'Trần Minh Khang',
  recipientPhone: '0909 123 456',
  createdAt: DateTime.utc(2026, 11, 23, 3),
  updatedAt: DateTime.utc(2026, 11, 23, 3),
  deliveryFee: 50000,
  driverNetEarning: 40000,
  receiverCollectionAmount: 250000,
  itemName: 'Hộp linh kiện điện tử',
  itemDescription: 'Hàng dễ vỡ, đóng thùng carton có tem niêm phong.',
  note: 'Gọi điện trước khi quay lại kho gửi hàng.',
  serviceType: 'standard',
  paymentMethod: 'cash',
);

OrderReturn _mission({required String status}) => OrderReturn.fromJson({
  'id': 'ret-ui-1',
  'order_id': 'order-return-ui',
  'risk_report_id': 'risk-1',
  'driver_id': 'driver-1',
  'status': status,
  'destination_type': 'sender',
  'destination_address': '12 Nguyễn Huệ, Phường Bến Nghé, Quận 1, TP.HCM',
  'destination_lat': 10.77,
  'destination_lng': 106.70,
  'route_origin_lat': 10.78,
  'route_origin_lng': 106.71,
  'route_distance_m': 1450,
  'route_duration_s': 240,
  'driver_return_earning': 18000,
  'instruction': 'Bàn giao lại cho nhân viên quầy lễ tân tầng trệt.',
  'approved_at': '2026-11-30T10:30:00Z',
  'started_at': '2026-11-30T10:35:00Z',
  'created_at': '2026-11-30T10:30:00Z',
  'updated_at': '2026-11-30T10:35:00Z',
});

Future<void> _capture(WidgetTester tester, GlobalKey key, String path) async {
  await tester.runAsync(() async {
    final boundary =
        key.currentContext!.findRenderObject() as RenderRepaintBoundary;
    final image = await boundary.toImage(pixelRatio: 2);
    final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
    image.dispose();
    final file = File(path);
    await file.parent.create(recursive: true);
    await file.writeAsBytes(bytes!.buffer.asUint8List());
  });
}
