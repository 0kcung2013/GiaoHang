import 'dart:io';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:giaohang_domain/giaohang_domain.dart';
import 'package:giaohang_mobile/features/driver/screens/account/models/driver_account_view_data.dart';
import 'package:giaohang_mobile/features/driver/screens/account/utils/driver_account_style.dart';
import 'package:giaohang_mobile/features/driver/screens/account/widgets/driver_account_content.dart';
import 'package:giaohang_mobile/features/driver/screens/account/widgets/driver_account_fee_panel.dart';
import 'package:giaohang_mobile/features/driver/screens/account/widgets/driver_account_header_title.dart';
import 'helpers/utraffic_capture_fonts.dart';

const _data = DriverAccountViewData(
  driverId: 'a8f2c6d1-1234',
  name: 'Nguyễn Minh An',
  email: 'minhan@example.com',
  phone: '0900 123 456',
  avatarUrl: null,
  isAvailable: false,
  approvalStatus: 'approved',
  totalDeliveries: 1286,
  vehicleType: 'motorbike',
  vehicleBrandModel: 'Honda Wave Alpha',
  vehicleColor: 'Đen',
  licensePlate: '59-B1 482.19',
  hasIdentityCard: true,
  hasDriverLicense: true,
  hasVehiclePhoto: true,
  idCardNumber: '012345671234',
  driverLicenseNumber: '1234565678',
);
final _settings = BusinessSettings(
  revision: 1,
  values: Map.of(BusinessSettings.defaults),
);

void main() {
  setUpAll(prepareUtrafficCaptureFonts);

  for (final (size, scale) in [
    (const Size(390, 844), 1.0),
    (const Size(320, 568), 1.6),
    (const Size(844, 390), 1.6),
    (const Size(1024, 768), 1.0),
  ]) {
    testWidgets(
      'Stitch account keeps all real details usable at $size x$scale',
      (tester) async {
        tester.view.devicePixelRatio = 1;
        tester.view.physicalSize = size;
        addTearDown(tester.view.resetDevicePixelRatio);
        addTearDown(tester.view.resetPhysicalSize);
        final called = <String>[];
        final captureKey = GlobalKey();
        await tester.pumpWidget(
          MaterialApp(
            builder: (context, child) => MediaQuery(
              data: MediaQuery.of(
                context,
              ).copyWith(textScaler: TextScaler.linear(scale)),
              child: child!,
            ),
            home: Scaffold(
              backgroundColor: DriverAccountStyle.background,
              appBar: AppBar(
                toolbarHeight: scale > 1.3 ? 72 : 64,
                backgroundColor: Colors.white,
                leading: IconButton(
                  onPressed: () {},
                  icon: const Icon(Icons.menu_rounded),
                ),
                titleSpacing: 4,
                title: const DriverAccountHeaderTitle(),
                actions: [
                  IconButton(
                    onPressed: () {},
                    icon: const Icon(Icons.help_outline_rounded),
                  ),
                  IconButton(
                    onPressed: () {},
                    icon: const Icon(Icons.notifications_none_rounded),
                  ),
                ],
              ),
              body: SingleChildScrollView(
                child: Align(
                  alignment: Alignment.topCenter,
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 544),
                    child: RepaintBoundary(
                      key: captureKey,
                      child: ColoredBox(
                        color: DriverAccountStyle.background,
                        child: Padding(
                          padding: const EdgeInsets.fromLTRB(16, 0, 16, 40),
                          child: DriverAccountContent(
                            data: _data,
                            hasProfile: true,
                            isLoading: false,
                            hasError: false,
                            request: null,
                            isSigningOut: false,
                            onRetry: () => called.add('retry'),
                            onCreateRequest: () => called.add('edit'),
                            onViewRequest: (_) => called.add('view'),
                            onViolations: () => called.add('violations'),
                            onSupport: () => called.add('help'),
                            onMenu: () => called.add('menu'),
                            onNotifications: () => called.add('notifications'),
                            onSignOut: () => called.add('logout'),
                            feePanel: DriverAccountFeeSummary(
                              settings: AsyncData(_settings),
                              onRetry: () {},
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(find.text('1.286'), findsOneWidget);
        expect(find.text('••••••••1234'), findsOneWidget);
        expect(find.text('••••••5678'), findsOneWidget);
        expect(find.text('012345671234'), findsNothing);
        expect(find.text('Hoàn thành tốt'), findsNothing);
        expect(find.text('Hạng A1'), findsNothing);
        expect(find.text('0%'), findsOneWidget);
        expect(tester.takeException(), isNull);

        if (scale == 1 && size.width == 390) {
          await tester.runAsync(() async {
            final boundary =
                captureKey.currentContext!.findRenderObject()
                    as RenderRepaintBoundary;
            final image = await boundary.toImage(pixelRatio: 2);
            final bytes = await image.toByteData(
              format: ui.ImageByteFormat.png,
            );
            image.dispose();
            final file = File(
              '../../.tmp/driver_account_stitch/flutter_account_390.png',
            );
            await file.parent.create(recursive: true);
            await file.writeAsBytes(bytes!.buffer.asUint8List());
          });
        }

        for (final (label, result) in [
          ('Yêu cầu chỉnh sửa hồ sơ', 'edit'),
          ('Điểm vi phạm', 'violations'),
          ('Hỗ trợ & Trợ giúp', 'help'),
          ('Menu ứng dụng', 'menu'),
          ('Thông báo hệ thống', 'notifications'),
          ('Đăng xuất', 'logout'),
        ]) {
          await tester.ensureVisible(find.text(label));
          await tester.pumpAndSettle();
          await tester.tap(find.text(label));
          await tester.pump();
          expect(called.last, result);
          expect(tester.takeException(), isNull);
        }
      },
    );
  }

  testWidgets('fee error exposes retry and never displays a fabricated 0%', (
    tester,
  ) async {
    var retries = 0;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: DriverAccountFeeSummary(
            settings: AsyncError(StateError('offline'), StackTrace.empty),
            onRetry: () => retries++,
          ),
        ),
      ),
    );
    expect(find.text('0%'), findsNothing);
    await tester.tap(find.text('Thử lại'));
    expect(retries, 1);
  });
}
