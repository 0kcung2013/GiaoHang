import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:giaohang_domain/giaohang_domain.dart';
import 'package:giaohang_mobile/core/models/customer_wallet.dart';
import 'package:giaohang_mobile/features/customer/business/business_activity_screen.dart';
import 'package:giaohang_mobile/features/customer/business/business_repository.dart';
import 'package:giaohang_mobile/features/customer/business/business_strings.dart';
import 'package:giaohang_mobile/features/customer/business/business_workspace_screen.dart';
import 'package:giaohang_mobile/features/customer/business/models/business_overview.dart';
import 'package:giaohang_mobile/features/customer/business/widgets/business_activity_filters.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class _FakeBusinessRepository extends BusinessRepository {
  _FakeBusinessRepository(this.data)
    : super(
        SupabaseClient(
          'https://example.invalid',
          'test',
          authOptions: const AuthClientOptions(autoRefreshToken: false),
        ),
      );
  final BusinessWorkspace data;

  @override
  Future<BusinessWorkspace> workspace() async => data;

  @override
  Future<List<Map<String, dynamic>>> recentOrders({
    required String ownerId,
    required DateTime start,
    int limit = 1000,
  }) async => const [];

  @override
  Future<CustomerWalletSummary> walletSummary() async =>
      const CustomerWalletSummary(availableBalance: 200000, totalReceived: 0);

  @override
  Future<BusinessActivityPage> activity({
    required String ownerId,
    required String kind,
    required DateTime start,
    required DateTime end,
    String? actorId,
    int offset = 0,
  }) async => const BusinessActivityPage([
    {
      'id': 'o-1',
      'tracking_code': 'GH-90001',
      'status': 'delivering',
      'creator_name': 'Minh',
      'created_at': '2026-12-06T03:00:00Z',
      'pickup_address': 'Quận 1',
      'delivery_address': 'Quận 3',
      'delivery_fee': 25000,
    },
    {
      'id': 'o-2',
      'tracking_code': 'GH-90002',
      'status': 'delivered',
      'creator_name': 'Lan',
      'created_at': '2026-12-06T04:00:00Z',
      'pickup_address': 'Quận 7',
      'delivery_address': 'Thủ Đức',
      'delivery_fee': 32000,
    },
  ], false);
}

void main() {
  // 06/12/2026 12:00 giờ Việt Nam (UTC+7).
  final now = DateTime(2026, 12, 6, 12);
  Map<String, dynamic> row(String createdUtc, String status, [String? by]) => {
    'created_at': createdUtc,
    'status': status,
    'created_by_user_id': by,
  };

  test('aggregates today, month, active, week and creators', () {
    final overview = BusinessOverview.fromRows([
      row('2026-12-06T01:00:00Z', 'delivering', 'a'),
      row('2026-12-06T02:00:00Z', 'cancelled', 'a'),
      row('2026-12-05T02:00:00Z', 'delivered', 'b'),
      row('2026-12-01T02:00:00Z', 'delivered', 'b'),
      row('2026-11-30T02:00:00Z', 'delivered', 'b'),
      row('not-a-date', 'delivered', 'b'),
    ], now);
    expect(overview.today, 2);
    expect(overview.cancelledToday, 1);
    expect(overview.month, 4);
    expect(overview.active, 1);
    expect(overview.week.length, 7);
    expect(overview.week.last, 2);
    expect(overview.week[5], 1);
    expect(overview.week[0], 1); // 30/11 nằm trong 7 ngày gần nhất.
    expect(overview.byCreator['a'], (today: 2, month: 2));
    expect(overview.byCreator['b'], (today: 0, month: 2));
    expect(overview.truncated, isFalse);
  });

  test('window covers both month start and the last seven days', () {
    expect(
      BusinessOverview.windowStart(DateTime(2026, 12, 6)),
      DateTime(2026, 11, 30),
    );
    expect(
      BusinessOverview.windowStart(DateTime(2026, 12, 20)),
      DateTime(2026, 12, 1),
    );
  });

  test('flags a result that reached the row limit', () {
    final rows = List.generate(
      BusinessOverview.rowLimit,
      (_) => row('2026-12-06T01:00:00Z', 'delivered'),
    );
    expect(BusinessOverview.fromRows(rows, now).truncated, isTrue);
  });

  test('order quick filter matches status and tracking code', () {
    final active = {'status': 'delivering', 'tracking_code': 'GH-20001'};
    final done = {'status': 'delivered', 'tracking_code': 'GH-20002'};
    bool match(
      Map<String, dynamic> r,
      BusinessOrderStatusFilter s, [
      String q = '',
    ]) => businessOrderMatches(r, status: s, query: q);
    expect(match(active, BusinessOrderStatusFilter.active), isTrue);
    expect(match(done, BusinessOrderStatusFilter.active), isFalse);
    expect(match(done, BusinessOrderStatusFilter.done, 'gh-20002'), isTrue);
    expect(match(done, BusinessOrderStatusFilter.all, '20001'), isFalse);
  });

  testWidgets('employee search appears past 3 members and filters list', (
    tester,
  ) async {
    const workspace = BusinessWorkspace(
      ownerId: 'owner',
      isOwner: true,
      members: [
        BusinessMembership(
          id: '1',
          memberId: 'u1',
          email: 'alpha@shop.vn',
          status: 'active',
        ),
        BusinessMembership(
          id: '2',
          memberId: 'u2',
          email: 'bravo@shop.vn',
          status: 'active',
        ),
        BusinessMembership(
          id: '3',
          memberId: 'u3',
          email: 'charlie@shop.vn',
          status: 'active',
        ),
        BusinessMembership(id: '4', email: 'delta@shop.vn', status: 'pending'),
      ],
    );
    final repo = _FakeBusinessRepository(workspace);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          businessRepositoryProvider.overrideWithValue(repo),
          businessWorkspaceProvider.overrideWith((ref) => repo.workspace()),
        ],
        child: const MaterialApp(home: BusinessWorkspaceScreen()),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text(BusinessText.activeCount(3)), findsOneWidget);
    expect(find.text(BusinessText.pendingCount(1)), findsOneWidget);
    await tester.enterText(find.byType(TextField), 'delta');
    await tester.pumpAndSettle();
    expect(find.text('delta@shop.vn'), findsOneWidget);
    expect(find.text('alpha@shop.vn'), findsNothing);
    await tester.enterText(find.byType(TextField), 'zzz');
    await tester.pumpAndSettle();
    expect(find.text(BusinessText.noSearchResult), findsOneWidget);
  });

  testWidgets(
    'order list filters loaded rows by status chip and tracking code',
    (tester) async {
      const workspace = BusinessWorkspace(ownerId: 'owner', isOwner: true);
      final repo = _FakeBusinessRepository(workspace);
      await tester.pumpWidget(
        ProviderScope(
          overrides: [businessRepositoryProvider.overrideWithValue(repo)],
          child: const MaterialApp(
            home: BusinessActivityScreen(
              workspace: workspace,
              kind: 'orders',
              title: BusinessText.orders,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text(BusinessText.statusDone));
      await tester.pumpAndSettle();
      expect(find.text('GH-90002'), findsOneWidget);
      expect(find.text('GH-90001'), findsNothing);
      await tester.tap(find.text(BusinessText.statusAll));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField), '90001');
      await tester.pumpAndSettle();
      expect(find.text('GH-90001'), findsOneWidget);
      expect(find.text('GH-90002'), findsNothing);
      await tester.enterText(find.byType(TextField), '99999');
      await tester.pumpAndSettle();
      expect(find.text(BusinessText.noMatch), findsOneWidget);
    },
  );
}
