import 'dart:io';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:giaohang_design/giaohang_design.dart';
import 'package:giaohang_mobile/core/mobile_app_role.dart';
import 'package:giaohang_mobile/core/models/order_model.dart';
import 'package:giaohang_mobile/core/models/order_route_distance.dart';
import 'package:giaohang_mobile/core/providers/customer_providers.dart';
import 'package:giaohang_mobile/core/theme/mobile_ui_style.dart';
import 'package:giaohang_mobile/features/auth/screens/driver_auth/driver_auth_screen.dart';
import 'package:giaohang_mobile/features/driver/dispatch_preferences/dispatch_preferences.dart';
import 'package:giaohang_mobile/features/driver/dispatch_preferences/dispatch_preferences_screen.dart';
import 'package:giaohang_mobile/features/driver/screens/account/widgets/driver_account_header_title.dart';
import 'package:giaohang_mobile/features/driver/screens/home/providers/driver_order_route_distance_provider.dart';
import 'package:giaohang_mobile/features/driver/screens/home/widgets/driver_dashboard_order_card.dart';
import 'package:giaohang_mobile/features/driver/screens/home/widgets/driver_home_banner.dart';
import 'package:giaohang_mobile/features/driver/screens/navigation/models/driver_delivery_workflow.dart';
import 'package:giaohang_mobile/features/driver/screens/navigation/widgets/driver_delivery_confirmation_sheet.dart';
import 'package:giaohang_mobile/features/driver/screens/navigation/widgets/driver_order_details_content.dart';
import 'package:giaohang_mobile/features/driver/screens/widgets/driver_stitch_theme.dart';
import 'package:giaohang_mobile/features/driver/screens/widgets/driver_ui_tokens.dart';
import 'package:giaohang_mobile/features/help_center/screens/help_center_screen.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'helpers/utraffic_capture_fonts.dart';

void main() {
  setUpAll(() async {
    await prepareUtrafficCaptureFonts();
    SharedPreferences.setMockInitialValues({});
    await Supabase.initialize(
      url: 'https://example.supabase.co',
      anonKey: 'test-anon-key',
    );
  });

  testWidgets(
    'shared surfaces follow driver style while customer values stay unchanged',
    (tester) async {
      for (final driver in [false, true]) {
        late MobileUiStyle style;
        await tester.pumpWidget(
          MaterialApp(
            theme: driver ? DriverStitchTheme.build() : ThemeData(),
            home: Builder(
              builder: (context) {
                style = MobileUiStyle.of(context);
                return const SizedBox();
              },
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(style.isDriver, driver);
        expect(
          style.bgLight,
          driver ? DriverColors.bgLight : AppColors.bgLight,
        );
        expect(style.radius.lg, driver ? DriverRadius.lg : AppRadius.lg);
        expect(
          style.textOnAccent,
          driver ? DriverColors.textOnAccent : AppColors.textOnAccent,
        );
      }
    },
  );

  for (final (size, scale) in [
    (const Size(390, 844), 1.0),
    (const Size(320, 568), 1.6),
    (const Size(844, 390), 1.6),
    (const Size(1024, 768), 1.0),
  ]) {
    testWidgets(
      'driver family remains readable and actionable at $size x$scale',
      (tester) async {
        tester.view.devicePixelRatio = 1;
        tester.view.physicalSize = size;
        addTearDown(tester.view.resetDevicePixelRatio);
        addTearDown(tester.view.resetPhysicalSize);
        final capture = GlobalKey();
        var continues = 0;
        final order = _order();
        for (final (name, screen) in <(String, Widget)>[
          (
            'tong_quan',
            _page(
              'Tổng quan',
              SingleChildScrollView(
                padding: const EdgeInsets.all(16),
                child: Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 512),
                    child: Column(
                      children: [
                        const DriverHomeBanner(isOnline: true),
                        const SizedBox(height: 16),
                        DriverDashboardOrderCard(
                          order: order,
                          onContinue: () => continues++,
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
          (
            'che_do_nhan_don',
            const DispatchPreferencesScreen(
              userId: 'driver',
              initial: DispatchPreferences(),
            ),
          ),
          (
            'chi_tiet_don',
            _page('Chi tiết đơn hàng', DriverOrderDetailsContent(order: order)),
          ),
          ('dang_nhap', const DriverAuthScreen()),
          (
            'ho_tro',
            HelpCenterScreen(role: MobileAppRole.driver, onChat: () {}),
          ),
          (
            'xac_nhan_giao',
            Scaffold(
              body: SafeArea(
                child: DriverDeliveryConfirmationSheet(
                  action: DriverDeliveryAction.confirmDelivery,
                  order: order,
                  locationProvider: () => null,
                ),
              ),
            ),
          ),
        ]) {
          await tester.pumpWidget(
            ProviderScope(
              key: ValueKey(name),
              overrides: [
                driverByUserIdProvider.overrideWith((ref, id) async => null),
                driverOrderRouteDistanceProvider.overrideWith(
                  (ref, request) async => const OrderRouteDistance(
                    pickupMeters: 1200,
                    deliveryMeters: 5400,
                  ),
                ),
              ],
              child: MaterialApp(
                debugShowCheckedModeBanner: false,
                theme: DriverStitchTheme.build(),
                builder: (context, child) => MediaQuery(
                  data: MediaQuery.of(context).copyWith(
                    textScaler: TextScaler.linear(scale),
                    disableAnimations: true,
                  ),
                  child: child!,
                ),
                home: RepaintBoundary(key: capture, child: screen),
              ),
            ),
          );
          await tester.pumpAndSettle();
          expect(tester.takeException(), isNull, reason: name);
          if (name == 'tong_quan') {
            expect(find.text('250.000đ'), findsOneWidget);
            expect(find.text('40.000đ'), findsOneWidget);
            await tester.ensureVisible(find.text('Tiếp tục giao hàng'));
            await tester.pumpAndSettle();
            await tester.tap(find.text('Tiếp tục giao hàng'));
            expect(continues, 1);
          }
          if (size.width == 390) {
            await _capture(tester, capture, 'flutter_$name.png');
          }
          await tester.pumpWidget(const SizedBox.shrink());
        }
      },
    );
  }
}

Widget _page(String title, Widget child) => Scaffold(
  appBar: AppBar(title: DriverAccountHeaderTitle(title: title)),
  body: SafeArea(child: child),
);
OrderModel _order() => OrderModel(
  id: 'order-demo',
  customerId: 'customer',
  driverId: 'driver',
  status: 'delivering',
  trackingCode: 'GH-2311-0821',
  pickupAddress: '12 Nguyễn Huệ, Quận 1',
  pickupLat: 10.77,
  pickupLng: 106.70,
  deliveryAddress: '45 Điện Biên Phủ, Bình Thạnh',
  deliveryLat: 10.78,
  deliveryLng: 106.71,
  createdAt: DateTime.utc(2026, 11, 23, 3),
  updatedAt: DateTime.utc(2026, 11, 23, 3),
  deliveryFee: 50000,
  driverNetEarning: 40000,
  receiverCollectionAmount: 250000,
  itemName: 'Tài liệu văn phòng',
  itemCategory: 'document',
  note: 'Gọi trước khi giao.',
  serviceType: 'standard',
  paymentMethod: 'cash',
);
Future<void> _capture(WidgetTester tester, GlobalKey key, String name) async {
  await tester.runAsync(() async {
    final boundary =
        key.currentContext!.findRenderObject() as RenderRepaintBoundary;
    final pic = await boundary.toImage(pixelRatio: 2);
    final bytes = await pic.toByteData(format: ui.ImageByteFormat.png);
    pic.dispose();
    final file = File('../../.tmp/driver_full_stitch/$name');
    await file.parent.create(recursive: true);
    await file.writeAsBytes(bytes!.buffer.asUint8List());
  });
}
