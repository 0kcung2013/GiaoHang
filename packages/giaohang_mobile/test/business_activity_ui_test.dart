import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:giaohang_design/giaohang_design.dart';
import 'package:giaohang_domain/giaohang_domain.dart';
import 'package:giaohang_mobile/core/models/customer_wallet.dart';
import 'package:giaohang_mobile/features/customer/business/business_activity_screen.dart';
import 'package:giaohang_mobile/features/customer/business/business_repository.dart';
import 'package:giaohang_mobile/features/customer/business/business_strings.dart';
import 'package:giaohang_mobile/features/customer/business/business_workspace_screen.dart';
import 'package:giaohang_mobile/features/customer/business/widgets/business_owner_dashboard.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'helpers/utraffic_capture_fonts.dart';

const _workspace = BusinessWorkspace(
  ownerId: 'owner',
  isOwner: true,
  businessName: 'Dat123',
  members: [
    BusinessMembership(
      id: 'membership',
      memberId: 'employee',
      email: 'nhanvien@example.com',
      status: 'active',
    ),
  ],
);

class _Repository extends BusinessRepository {
  _Repository()
    : super(
        SupabaseClient(
          'https://example.invalid',
          'test',
          authOptions: const AuthClientOptions(autoRefreshToken: false),
        ),
      );
  final queries =
      <
        ({String kind, String? actor, DateTime start, DateTime end, int offset})
      >[];
  final commands = <String>[];
  bool fail = false;

  @override
  Future<BusinessWorkspace> workspace() async => _workspace;
  @override
  Future<CustomerWalletSummary> walletSummary() async =>
      const CustomerWalletSummary(availableBalance: 500000, totalReceived: 0);
  @override
  Future<List<Map<String, dynamic>>> recentOrders({
    required String ownerId,
    required DateTime start,
    int limit = 1000,
  }) async => const [];
  @override
  Future<int> orderCount({
    required String ownerId,
    required DateTime start,
    required DateTime end,
  }) async => 137;
  @override
  Future<void> membership(String action, {String? email, String? id}) async =>
      commands.add('$action:$id');
  @override
  Future<BusinessActivityPage> activity({
    required String ownerId,
    required String kind,
    required DateTime start,
    required DateTime end,
    String? actorId,
    int offset = 0,
  }) async {
    queries.add((
      kind: kind,
      actor: actorId,
      start: start,
      end: end,
      offset: offset,
    ));
    if (fail) throw StateError('offline');
    return BusinessActivityPage([
      {
        'id': 'record-$offset',
        'tracking_code': offset == 0 ? 'GH-20001' : 'GH-20002',
        'status': 'delivering',
        'creator_name': 'Nguyễn Minh Anh',
        'created_at': '2026-11-21T10:00:00Z',
        'pickup_address':
            '12 Đường DX 124, Khu phố Tân An 3, Thành phố Hồ Chí Minh',
        'delivery_address':
            '58 Lê Lợi, Phường Bình Nhâm, Thành phố Hồ Chí Minh',
        'delivery_fee': 84000,
        'customer_platform_fee_amount': 2520,
        'transaction_type': 'delivery_fee_payment',
        'amount': 86520,
        'available_delta': -86520,
        'metadata': {
          'payment_state': 'reserved',
          'balance_before': 200000,
          'balance_after': 113480,
        },
      },
    ], offset == 0);
  }
}

void main() {
  setUpAll(prepareUtrafficCaptureFonts);

  testWidgets('home hides order details and opens all orders for today', (
    tester,
  ) async {
    final repository = _Repository();
    final boundary = GlobalKey();
    await _pump(
      tester,
      repository,
      RepaintBoundary(
        key: boundary,
        child: Scaffold(
          backgroundColor: AppColors.bgLight,
          body: SafeArea(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(AppSpacing.screenH),
              child: const BusinessOwnerDashboard(ownerId: 'owner'),
            ),
          ),
        ),
      ),
    );
    expect(find.text('Dat123'), findsNothing);
    expect(find.text('137'), findsOneWidget);
    expect(find.text(BusinessText.monthOrders), findsOneWidget);
    expect(find.text(BusinessText.last7Days), findsOneWidget);
    expect(find.text(BusinessText.shortcuts), findsOneWidget);
    expect(find.textContaining('GH-20001'), findsNothing);
    expect(repository.queries, isEmpty);
    await _capture(tester, boundary, 'business_home_390');
    await tester.tap(find.text(BusinessText.todayOrders));
    await tester.pumpAndSettle();
    final query = repository.queries.single;
    final today = VietnamTime.dateOnly(VietnamTime.now());
    expect(query.start, businessReportBoundary(today));
    expect(query.end.difference(query.start), const Duration(days: 1));
    expect(query.actor, isNull);
    expect(find.byType(BusinessActivityScreen), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  for (final viewport in [
    (const Size(390, 844), 1.0),
    (const Size(320, 568), 1.6),
    (const Size(844, 390), 1.6),
    (const Size(1200, 800), 1.0),
  ]) {
    for (final kind in ['orders', 'transactions']) {
      testWidgets('$kind fits $viewport and retains record detail', (
        tester,
      ) async {
        final repository = _Repository();
        final boundary = GlobalKey();
        await _pump(
          tester,
          repository,
          RepaintBoundary(
            key: boundary,
            child: BusinessActivityScreen(
              workspace: _workspace,
              kind: kind,
              title: kind == 'orders'
                  ? BusinessText.orders
                  : BusinessText.transactions,
              initialActorId: 'employee',
            ),
          ),
          size: viewport.$1,
          scale: viewport.$2,
        );
        expect(repository.queries.single.actor, 'employee');
        if (viewport.$1.width == 390) {
          await _capture(tester, boundary, 'business_${kind}_390');
        }
        final pageScroll = find
            .descendant(
              of: find.byType(CustomScrollView),
              matching: find.byType(Scrollable),
            )
            .first;
        await tester.scrollUntilVisible(
          find.text('GH-20001').hitTestable(),
          160,
          scrollable: pageScroll,
        );
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        if (kind == 'transactions') {
          expect(find.text('-86.520đ'), findsOneWidget);
          expect(find.text(BusinessText.reserved), findsOneWidget);
        }
        await tester.tap(find.text('GH-20001'));
        await tester.pumpAndSettle();
        expect(find.text('Mã tham chiếu'), findsOneWidget);
        expect(tester.takeException(), isNull);
        await tester.tap(find.byTooltip(BusinessText.close));
        await tester.pumpAndSettle();
        await tester.scrollUntilVisible(
          find.text(BusinessText.more).hitTestable(),
          160,
          scrollable: pageScroll,
        );
        await tester.tap(find.text(BusinessText.more));
        await tester.pumpAndSettle();
        expect(repository.queries.last.offset, 1);
        await tester.scrollUntilVisible(
          find.text('GH-20002').hitTestable(),
          160,
          scrollable: pageScroll,
        );
        expect(tester.takeException(), isNull);
      });
    }
  }

  testWidgets(
    'filters query selected actor and day, with retry after failure',
    (tester) async {
      final repository = _Repository()..fail = true;
      await _pump(
        tester,
        repository,
        const BusinessActivityScreen(
          workspace: _workspace,
          kind: 'orders',
          title: BusinessText.orders,
        ),
      );
      expect(find.text(BusinessText.loadError), findsOneWidget);
      repository.fail = false;
      await tester.tap(find.text(BusinessText.retry));
      await tester.pumpAndSettle();
      await tester.tap(find.text(BusinessText.today));
      await tester.pumpAndSettle();
      expect(
        repository.queries.last.end.difference(repository.queries.last.start),
        const Duration(days: 1),
      );
      await tester.tap(find.byType(DropdownButtonFormField<String>));
      await tester.pumpAndSettle();
      await tester.tap(find.text('nhanvien@example.com').last);
      await tester.pumpAndSettle();
      expect(repository.queries.last.actor, 'employee');
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('revocation still requires confirmation', (tester) async {
    final repository = _Repository();
    final boundary = GlobalKey();
    await _pump(
      tester,
      repository,
      RepaintBoundary(key: boundary, child: const BusinessWorkspaceScreen()),
    );
    await _capture(tester, boundary, 'business_members_390');
    await tester.tap(find.text(BusinessText.revoke));
    await tester.pumpAndSettle();
    await tester.tap(find.text(BusinessText.cancel));
    await tester.pumpAndSettle();
    expect(repository.commands, isEmpty);
    await tester.tap(find.text(BusinessText.revoke));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, BusinessText.revoke));
    await tester.pumpAndSettle();
    expect(repository.commands, ['revoke:membership']);
    expect(tester.takeException(), isNull);
  });

  for (final size in [const Size(320, 568), const Size(844, 390)]) {
    testWidgets('invite remains usable with keyboard at $size', (tester) async {
      final repository = _Repository();
      await _pump(
        tester,
        repository,
        const BusinessWorkspaceScreen(),
        size: size,
        scale: 1.6,
      );
      await tester.tap(find.text(BusinessText.invite));
      await tester.pumpAndSettle();
      tester.view.viewInsets = const FakeViewPadding(bottom: 220);
      addTearDown(tester.view.resetViewInsets);
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.byType(TextFormField));
      await tester.enterText(find.byType(TextFormField), 'invalid');
      final submit = find
          .widgetWithText(FilledButton, BusinessText.invite)
          .last;
      await tester.ensureVisible(submit);
      await tester.pumpAndSettle();
      await tester.tap(submit);
      await tester.pumpAndSettle();
      expect(find.text(BusinessText.invalidEmail), findsOneWidget);
      expect(repository.commands, isEmpty);
      expect(tester.takeException(), isNull);
    });
  }
}

Future<void> _pump(
  WidgetTester tester,
  _Repository repository,
  Widget home, {
  Size size = const Size(390, 844),
  double scale = 1,
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        businessRepositoryProvider.overrideWithValue(repository),
        businessWorkspaceProvider.overrideWith(
          (ref) => ref.watch(businessRepositoryProvider).workspace(),
        ),
      ],
      child: MaterialApp(
        theme: ThemeData(
          fontFamily: AppTextStyles.bodyMedium.fontFamily,
          colorSchemeSeed: AppColors.accent,
        ),
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(
            context,
          ).copyWith(textScaler: TextScaler.linear(scale)),
          child: child!,
        ),
        home: home,
      ),
    ),
  );
  await tester.pumpAndSettle();
}

Future<void> _capture(WidgetTester tester, GlobalKey key, String name) async {
  if (!const bool.fromEnvironment('CAPTURE_BUSINESS_UI')) return;
  await tester.runAsync(() async {
    final boundary =
        key.currentContext!.findRenderObject() as RenderRepaintBoundary;
    final capture = await boundary.toImage();
    final bytes = await capture.toByteData(format: ui.ImageByteFormat.png);
    capture.dispose();
    final file = File('../../artifacts/$name.png');
    await file.parent.create(recursive: true);
    await file.writeAsBytes(bytes!.buffer.asUint8List());
  });
}
