import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:giaohang_domain/giaohang_domain.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:operations_web/features/returns/constants/support_returns_strings.dart';
import 'package:operations_web/features/returns/data/support_returns_repository.dart';
import 'package:operations_web/features/returns/dialogs/support_return_dispute_dialog.dart';
import 'package:operations_web/features/returns/models/support_return_record.dart';
import 'package:operations_web/features/returns/screens/support_returns_screen.dart';
import 'package:operations_web/features/support_orders/data/support_order_repository.dart';
import 'package:operations_web/features/support_orders/models/support_order.dart';
import 'package:operations_web/features/support_orders/models/support_order_proof.dart';
import 'helpers/admin_test_fixtures.dart';

Map<String, dynamic> _row(
  String id, {
  String status = 'returned',
  List<Map<String, dynamic>> tickets = const [],
}) => {
  'id': id,
  'order_id': 'order-$id',
  'risk_report_id': 'risk-$id',
  'driver_id': 'driver-$id',
  'status': status,
  'destination_address': '12 Nguyễn Huệ, Quận 1, TP. Hồ Chí Minh',
  'destination_lat': 10.77,
  'destination_lng': 106.7,
  'receiver_name': status == 'returned' ? 'Nguyễn Văn An' : null,
  'approved_at': '2026-12-05T01:00:00Z',
  'started_at': '2026-12-05T01:05:00Z',
  'returned_at': status == 'returned' ? '2026-12-05T01:30:00Z' : null,
  'created_at': '2026-12-05T01:00:00Z',
  'updated_at': '2026-12-05T01:30:00Z',
  'driver_return_earning': 15000,
  'customer_return_charge': 0,
  'driver': {'full_name': 'Trần Minh Đạt'},
  'order': {
    'id': 'order-$id',
    'tracking_code': 'GH-$id',
    'status': status,
    'customer_id': 'customer-$id',
    'driver_id': 'driver-$id',
    'pickup_address': '12 Nguyễn Huệ',
    'delivery_address': '50 Lê Lợi',
    'customer': {'full_name': 'Nguyễn Văn An'},
    'created_at': '2026-12-05T01:00:00Z',
    'updated_at': '2026-12-05T01:30:00Z',
    'tickets': tickets,
  },
};

Map<String, dynamic> _ticket({
  String status = 'open',
  String subject = SupportReturnsStrings.disputeSubject,
}) => {
  'id': 'dispute-1',
  'requester_id': 'customer-10645',
  'order_id': 'order-10645',
  'subject': subject,
  'message': 'Khách phản ánh thiếu một kiện khi nhận lại hàng.',
  'status': status,
  'priority': 'high',
  'requester': {'full_name': 'Nguyễn Văn An', 'role': 'customer'},
  'created_at': '2026-12-05T02:00:00Z',
  'updated_at': '2026-12-05T02:00:00Z',
};

void main() {
  setUpAll(() async {
    await loadAdminTestFonts();
    await (FontLoader('Be Vietnam Pro')..addFont(
          File.fromUri(
            File(
              Platform.resolvedExecutable,
            ).parent.uri.resolve('../../material_fonts/roboto-regular.ttf'),
          ).readAsBytes().then(ByteData.sublistView),
        ))
        .load();
    await (FontLoader('MaterialIcons')..addFont(
          File.fromUri(
            File(Platform.resolvedExecutable).parent.uri.resolve(
              '../../material_fonts/MaterialIcons-Regular.otf',
            ),
          ).readAsBytes().then(ByteData.sublistView),
        ))
        .load();
  });
  test('only return disputes are classified, including closed history', () {
    final record = SupportReturnRecord.fromJson(
      _row(
        '10645',
        tickets: [
          _ticket(),
          _ticket(status: 'resolved'),
          _ticket(subject: 'Giao hàng chậm'),
        ],
      ),
    );
    expect(record.disputes, hasLength(2));
    expect(record.openDisputes, hasLength(1));
    expect(SupportReturnScope.disputes.includes(record), isTrue);
    expect(record.matches('nguyễn văn an'), isTrue);
    expect(record.matches('10645'), isTrue);
    expect(SupportReturnScope.active.includes(record), isFalse);
  });

  test('falls back to enriched order driver name when users join is null', () {
    final row = _row('10652', status: 'returning');
    row['driver'] = null;
    (row['order'] as Map)['driver'] = {'full_name': 'Nguyễn Minh Tài'};
    final record = SupportReturnRecord.fromJson(row);
    expect(record.driverName, 'Nguyễn Minh Tài');
    expect(record.matches('nguyễn minh tài'), isTrue);
  });

  testWidgets(
    'cancelled return does not offer a driver who was reassigned off the order',
    (tester) async {
      final row = _row('10645', status: 'cancelled');
      (row['order'] as Map)['driver_id'] = 'replacement-driver';
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SupportReturnDisputeDialog(
              record: SupportReturnRecord.fromJson(row),
              onSave: (_) async {},
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('return-dispute-requester')));
      await tester.pumpAndSettle();
      expect(find.textContaining('Khách hàng ·'), findsOneWidget);
      expect(find.textContaining('Tài xế ·'), findsNothing);
      expect(tester.takeException(), isNull);
    },
  );

  Future<_FakeReturns> mount(
    WidgetTester tester, {
    Size size = const Size(1440, 960),
  }) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final repository = _FakeReturns();
    final router = GoRouter(
      initialLocation: '/support-returns',
      routes: [
        GoRoute(
          path: '/support-returns',
          builder: (_, _) => RepaintBoundary(
            key: const Key('return-capture'),
            child: SupportReturnsScreen(
              repository: repository,
              proofRepository: _FakeProofs(),
            ),
          ),
        ),
        GoRoute(
          path: '/support-ticket/:id',
          builder: (_, _) =>
              const Scaffold(body: Text('Hồ sơ tranh chấp đang xử lý')),
        ),
        GoRoute(
          path: '/support-case/:id',
          builder: (_, _) => const Scaffold(body: Text('Hồ sơ yêu cầu hoàn')),
        ),
      ],
    );
    addTearDown(router.dispose);
    await tester.pumpWidget(
      MaterialApp.router(
        routerConfig: router,
        debugShowCheckedModeBanner: false,
        theme: ThemeData(textTheme: GoogleFonts.plusJakartaSansTextTheme()),
      ),
    );
    await tester.pumpAndSettle();
    return repository;
  }

  testWidgets('queue filters, searches and opens existing dispute', (
    tester,
  ) async {
    await mount(tester);
    expect(find.text('Đơn hoàn'), findsNWidgets(2));
    await tester.tap(find.byKey(const ValueKey('return-filter-disputes')));
    await tester.pumpAndSettle();
    expect(find.text('GH-10645'), findsOneWidget);
    expect(find.text('GH-10646'), findsNothing);
    await tester.tap(find.text('GH-10645'));
    await tester.pumpAndSettle();
    expect(find.text('Người tiếp nhận hàng hoàn'), findsOneWidget);
    expect(find.text('Nguyễn Văn An'), findsOneWidget);
    final captureDir = Platform.environment['CAPTURE_RETURNS_UI_DIR'];
    if (captureDir != null) {
      await tester.runAsync(() async {
        final boundary = tester.renderObject<RenderRepaintBoundary>(
          find.byKey(const Key('return-capture')),
        );
        final image = await boundary.toImage();
        final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
        Directory(captureDir).createSync(recursive: true);
        File(
          '$captureDir/returns_desktop.png',
        ).writeAsBytesSync(bytes!.buffer.asUint8List());
        image.dispose();
      });
    }
    await tester.tap(find.byKey(const ValueKey('return-dispute-dispute-1')));
    await tester.pumpAndSettle();
    expect(find.text('Hồ sơ tranh chấp đang xử lý'), findsOneWidget);
    tester.state<NavigatorState>(find.byType(Navigator).last).pop();
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const Key('support-return-search')),
      '10646',
    );
    await tester.pumpAndSettle();
    expect(find.text(SupportReturnsStrings.empty), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('return-filter-active')));
    await tester.pumpAndSettle();
    expect(find.text('GH-10646'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'narrow layout opens detail, keeps search on close, handles keyboard',
    (tester) async {
      await mount(tester, size: const Size(390, 844));
      await tester.enterText(
        find.byKey(const Key('support-return-search')),
        '10646',
      );
      await tester.pumpAndSettle();
      tester.view.viewInsets = const FakeViewPadding(bottom: 300);
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      tester.view.resetViewInsets();
      await tester.pumpAndSettle();
      await tester.tap(find.text('GH-10646'));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('create-return-dispute')), findsOneWidget);
      await tester.tap(find.byTooltip('Đóng').first);
      await tester.pumpAndSettle();
      expect(find.text('GH-10646'), findsOneWidget);
      expect(find.text('GH-10645'), findsNothing);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'create dispute keeps data on failure and prevents duplicate open party',
    (tester) async {
      final record = SupportReturnRecord.fromJson(
        _row('10645', tickets: [_ticket()]),
      );
      final drafts = <SupportTicketDraft>[];
      await tester.pumpWidget(
        MaterialApp(
          home: Builder(
            builder: (context) => Scaffold(
              body: TextButton(
                onPressed: () => showDialog<void>(
                  context: context,
                  builder: (_) => SupportReturnDisputeDialog(
                    record: record,
                    onSave: (draft) async {
                      drafts.add(draft);
                      if (drafts.length == 1) throw StateError('network');
                    },
                  ),
                ),
                child: const Text('Mở'),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('Mở'));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('return-dispute-requester')));
      await tester.pumpAndSettle();
      await tester.tap(find.textContaining('Khách hàng ·').last);
      await tester.pumpAndSettle();
      await tester.enterText(
        find.byKey(const Key('return-dispute-description')),
        'Kiện hàng bị hỏng khi hoàn trả.',
      );
      await tester.tap(find.text('Lưu hồ sơ'));
      await tester.pumpAndSettle();
      expect(drafts, isEmpty);
      expect(
        find.textContaining('Bên này đã có tranh chấp mở.'),
        findsOneWidget,
      );
      await tester.tap(find.byKey(const Key('return-dispute-requester')));
      await tester.pumpAndSettle();
      await tester.tap(find.textContaining('Tài xế ·').last);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Lưu hồ sơ'));
      await tester.pumpAndSettle();
      expect(find.text(SupportReturnsStrings.saveError), findsOneWidget);
      expect(find.text('Kiện hàng bị hỏng khi hoàn trả.'), findsOneWidget);
      await tester.tap(find.text('Lưu hồ sơ'));
      await tester.pumpAndSettle();
      expect(drafts, hasLength(2));
      expect(drafts.last.orderId, 'order-10645');
      expect(drafts.last.requesterId, 'driver-10645');
      expect(drafts.last.subject, SupportReturnsStrings.disputeSubject);
      expect(find.byType(SupportReturnDisputeDialog), findsNothing);
    },
  );
}

class _FakeReturns implements SupportReturnsRepository {
  @override
  Future<List<SupportReturnRecord>> fetchReturns() async => [
    SupportReturnRecord.fromJson(_row('10645', tickets: [_ticket()])),
    SupportReturnRecord.fromJson(_row('10646', status: 'returning')),
  ];
  @override
  Future<void> createDispute(SupportTicketDraft draft) async {}
}

class _FakeProofs implements SupportOrderRepository {
  @override
  Future<List<SupportOrderProof>> fetchDeliveryProofs(String orderId) async =>
      [];
  @override
  Future<List<SupportOrder>> fetchOrders({String trackingCode = ''}) async =>
      [];
  @override
  Future<List<SupportOrderStatusLog>> fetchStatusLogs(String orderId) async =>
      [];
  @override
  Future<String> resolveDeliveryProofUrl(String storagePath) async =>
      storagePath;
}
