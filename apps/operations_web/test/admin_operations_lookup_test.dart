import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:giaohang_domain/giaohang_domain.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:operations_web/features/admin/screens/orders/admin_orders_screen.dart';
import 'package:operations_web/features/support/data/support_ticket_repository.dart';
import 'package:operations_web/features/support/screens/support_home_screen.dart';
import 'package:operations_web/features/support_reviews/support_review_repository.dart';
import 'package:operations_web/features/support_reviews/support_reviews_screen.dart';
import 'package:operations_web/features/support_transactions/models/support_transaction.dart';
import 'package:operations_web/features/support_transactions/screens/support_transactions_screen.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'helpers/admin_test_fixtures.dart';
import 'helpers/transaction_test_repository.dart';

void main() {
  setUpAll(loadAdminTestFonts);

  testWidgets('Admin Orders renders KPIs, charts, quick pills and pagination', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(1440, 900));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final repo = FakeAdminOrders();
    await tester.pumpWidget(adminTestApp(AdminOrdersScreen(repository: repo)));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('admin-orders-kpi-total')), findsOneWidget);
    expect(find.text('Phân bổ đơn theo khung giờ'), findsOneWidget);
    expect(find.text('Tỷ trọng trạng thái'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Admin Bad Reviews renders KPI strip, 3 charts and table', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(1440, 900));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final repo = _FakeReviewRepo();

    await tester.pumpWidget(
      MaterialApp(
        home: SupportReviewsScreen(admin: true, repository: repo),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('admin-reviews-kpi-active')), findsOneWidget);
    expect(find.byKey(const Key('admin-reviews-kpi-appeals')), findsOneWidget);
    expect(find.byKey(const Key('admin-reviews-kpi-1star')), findsOneWidget);
    expect(find.byKey(const Key('admin-reviews-kpi-closed')), findsOneWidget);
    expect(find.text('Cần xử lý'), findsWidgets);
    expect(find.text('Kháng cáo'), findsWidgets);
    expect(find.text('Đánh giá 1★'), findsOneWidget);
    expect(find.text('Đã kết luận'), findsWidgets);
    expect(find.text('Phân bổ 1★ – 3★'), findsOneWidget);
    expect(find.text('Phân bổ lý do'), findsOneWidget);
    expect(find.text('Tiến độ xác minh'), findsOneWidget);
    expect(find.text('GH-9001'), findsOneWidget);

    await tester.tap(find.byKey(const Key('admin-reviews-kpi-appeals')));
    await tester.pumpAndSettle();
    expect(repo.lastScope, 'appeals');
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'Admin Delivery Incidents renders grouped bar, SLA gauges and paginates 18 tickets',
    (tester) async {
      await tester.binding.setSurfaceSize(const Size(1440, 900));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      final repo = _FakeMonitoringTicketRepo();

      await tester.pumpWidget(
        MaterialApp(
          home: SupportHomeScreen(
            isAdmin: true,
            monitoring: true,
            currentUserId: 'admin-1',
            repository: repo,
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(
        find.byKey(const Key('admin-incidents-kpi-active')),
        findsOneWidget,
      );
      expect(
        find.byKey(const Key('admin-incidents-kpi-overdue')),
        findsOneWidget,
      );
      expect(
        find.byKey(const Key('admin-incidents-kpi-waiting')),
        findsOneWidget,
      );
      expect(find.byKey(const Key('admin-incidents-kpi-auto')), findsOneWidget);
      expect(find.text('Sự cố theo nhóm & mức độ'), findsOneWidget);
      expect(find.text('Chỉ số SLA phản hồi'), findsOneWidget);
      expect(find.text('Trang 1 / 2'), findsOneWidget);
      expect(find.text('GH-M01'), findsOneWidget);
      expect(find.text('GH-M06'), findsNothing);

      final nextBtn = find.text('Trang sau');
      await tester.ensureVisible(nextBtn);
      await tester.pumpAndSettle();
      await tester.tap(nextBtn);
      await tester.pumpAndSettle();
      expect(find.text('Trang 2 / 2'), findsOneWidget);
      expect(find.text('GH-M06'), findsOneWidget);

      final overdueCard = find.byKey(const Key('admin-incidents-kpi-overdue'));
      await tester.ensureVisible(overdueCard);
      await tester.pumpAndSettle();
      await tester.tap(overdueCard);
      await tester.pumpAndSettle();
      expect(find.text('Trang 1 / 1'), findsOneWidget);
      expect(find.text('GH-M01'), findsOneWidget);
      expect(find.text('GH-M02'), findsNothing);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'Admin Transactions renders financial KPIs, 3 charts and paginated table',
    (tester) async {
      await tester.binding.setSurfaceSize(const Size(1440, 900));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      final repo = TransactionTestRepository()
        ..loader = (g, s, b) async => TransactionPage(
          rows: [
            for (var i = 1; i <= 18; i++)
              transactionFixture(
                id: 'tx-$i',
                status: i.isEven ? 'completed' : 'pending',
              ),
          ],
          hasMore: false,
          serverNow: DateTime.utc(2026, 11, 20),
        );

      await tester.pumpWidget(
        MaterialApp(
          home: SupportTransactionsScreen(admin: true, repository: repo),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('admin-tx-kpi-total')), findsOneWidget);
      expect(find.byKey(const Key('admin-tx-kpi-ok')), findsOneWidget);
      expect(find.byKey(const Key('admin-tx-kpi-pending')), findsOneWidget);
      expect(find.byKey(const Key('admin-tx-kpi-failed')), findsOneWidget);
      expect(find.text('Lưu lượng theo khung giờ'), findsOneWidget);
      expect(find.text('Cơ cấu nguồn giao dịch'), findsOneWidget);
      expect(find.text('Tỷ lệ đối soát đạt'), findsOneWidget);
      expect(find.text('Trang 1 / 2'), findsOneWidget);
      expect(find.text('VNPAY-tx-1'), findsOneWidget);
      expect(find.text('VNPAY-tx-18'), findsNothing);

      final nextBtn = find.text('Trang sau');
      await tester.ensureVisible(nextBtn);
      await tester.pumpAndSettle();
      await tester.tap(nextBtn);
      await tester.pumpAndSettle();
      expect(find.text('Trang 2 / 2'), findsOneWidget);
      expect(find.text('VNPAY-tx-18'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );
}

class _FakeReviewRepo extends SupportReviewRepository {
  _FakeReviewRepo()
    : super(
        SupabaseClient(
          'https://example.invalid',
          'test-key',
          authOptions: const AuthClientOptions(autoRefreshToken: false),
          httpClient: MockClient(
            (_) async => http.Response(
              '[]',
              200,
              headers: {'content-type': 'application/json'},
            ),
          ),
        ),
      );

  String? lastScope;

  @override
  Future<ReviewPage> list(ReviewRow filters) async {
    lastScope = filters['p_scope'] as String?;
    return (
      total: 2,
      scopes: const {
        'active': 2,
        'mine': 1,
        'new': 1,
        'closed': 3,
        'appeals': 1,
      },
      items: const [
        {
          'review_id': 'rev-1',
          'order_id': 'ord-1',
          'rating': 1,
          'tracking_code': 'GH-9001',
          'direction': 'customer_to_driver',
          'sender_name': 'Khách A',
          'recipient_name': 'Tài xế B',
          'state': 'investigating',
          'category': 'late',
          'created_at': '2026-11-20T03:00:00Z',
        },
        {
          'review_id': 'rev-2',
          'order_id': 'ord-2',
          'rating': 2,
          'tracking_code': 'GH-9002',
          'direction': 'customer_to_driver',
          'sender_name': 'Khách C',
          'recipient_name': 'Tài xế D',
          'state': 'new',
          'category': 'conduct',
          'created_at': '2026-11-20T04:00:00Z',
        },
      ],
    );
  }
}

class _FakeMonitoringTicketRepo implements SupportTicketRepository {
  @override
  Future<List<SupportTicket>> fetchTickets() async {
    final now = DateTime.now();
    return [
      for (var i = 1; i <= 18; i++)
        SupportTicket(
          id: 'ticket-$i',
          requesterId: 'driver-$i',
          requesterRole: 'driver',
          orderId: 'order-$i',
          trackingCode: 'GH-M${i.toString().padLeft(2, '0')}',
          subject: i.isEven
              ? 'Giám sát: mất tín hiệu GPS'
              : 'Giám sát: chưa xuất phát',
          message: 'CSKH cần liên hệ xác minh.',
          status: i == 1
              ? SupportTicketStatus.waitingAdmin
              : SupportTicketStatus.open,
          priority: i <= 5
              ? SupportTicketPriority.high
              : SupportTicketPriority.normal,
          createdAt: now.subtract(Duration(minutes: 40 + i)),
          updatedAt: now.subtract(Duration(minutes: i)),
          responseDueAt: i == 1
              ? now.subtract(const Duration(minutes: 5))
              : null,
        ),
    ];
  }

  @override
  Future<void> createTicket(
    SupportTicketDraft draft,
    String actorId,
  ) async {}

  @override
  Future<void> updateStatus(
    String ticketId,
    SupportTicketStatus status,
  ) async {}
}
