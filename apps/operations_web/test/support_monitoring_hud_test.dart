import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:giaohang_domain/giaohang_domain.dart';
import 'package:operations_web/features/support/data/support_order_context_repository.dart';
import 'package:operations_web/features/support_monitoring/models/monitoring_order_case.dart';
import 'package:operations_web/features/support_monitoring/screens/support_monitoring_screen.dart';

import 'support_journey_workspace_test.dart';
import 'support_monitoring_workflow_test.dart';

void main() {
  test(
    'MonitoringOrderCase groups tickets by order_id and classifies closed intervention + automatic notice as finished',
    () {
      final pairedAutoDriver = monitoringTicket({
        'id': 'auto-driver',
        'order_id': 'order-2',
        'tracking_code': 'GH-10647',
        'requester_id': 'driver-old',
        'requester_role': 'driver',
        'requester_name': 'Nguyễn Văn Đạt',
      });
      final pairedAutoCustomer = monitoringTicket({
        'id': 'auto-customer',
        'order_id': 'order-2',
        'tracking_code': 'GH-10647',
        'requester_id': 'customer-2',
        'requester_role': 'customer',
        'requester_name': 'Trần Thu Hà',
        'subject': 'Giám sát: tìm tài xế thay thế',
      });
      final closedCustody = monitoringTicket({
        'id': 'closed-custody',
        'order_id': 'order-3',
        'tracking_code': 'GH-10379',
        'status': 'resolved',
        'subject': 'Giám sát: mất GPS khi đang giữ hàng',
        'message': 'Mất GPS khi đã nhận hàng; CSKH cần liên hệ xác minh.',
        'last_message_body':
            'Mất GPS khi đã nhận hàng; CSKH cần liên hệ xác minh.',
      });
      final oldAutoOnClosedOrder = monitoringTicket({
        'id': 'closed-order-auto',
        'order_id': 'order-3',
        'tracking_code': 'GH-10379',
      });

      final grouped = MonitoringOrderCase.groupTickets([
        pairedAutoDriver,
        pairedAutoCustomer,
        closedCustody,
        oldAutoOnClosedOrder,
      ]);

      expect(grouped, hasLength(2));
      final order2 = grouped.firstWhere((c) => c.id == 'order-2');
      expect(order2.isAutomaticOnly, isTrue);
      expect(order2.isAllClosed, isFalse);
      expect(order2.distinctEventCount, 1);

      // Đơn có ca CSKH đã kết thúc + ticket tự động cũ phải nằm ở Đã xong, không lẫn vào tự động.
      final order3 = grouped.firstWhere((c) => c.id == 'order-3');
      expect(order3.isAutomaticOnly, isFalse);
      expect(order3.isAllClosed, isTrue);
      expect(order3.distinctEventCount, 2);
    },
  );

  testWidgets(
    '2-tab Style A top bar uses custom dynamic icons, hides automatic-only orders, preserves state, and fits 1440/1024/390',
    (tester) async {
      await tester.binding.setSurfaceSize(const Size(1440, 900));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      final archiveRepo = WorkspaceRepository();
      final ticketRepo = _GroupedMonitoringTicketRepo();

      await tester.pumpWidget(
        MaterialApp(
          home: SupportMonitoringScreen(
            repository: archiveRepo,
            ticketRepository: ticketRepo,
            currentUserId: 'staff',
            isAdmin: false,
            tileProvider: WorkspaceTiles(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Top bar chỉ còn đúng 2 tab: Cần xử lý và Hành trình GPS (đã xóa Nhật ký tự động).
      expect(find.byKey(const Key('monitoring-top-bar')), findsOneWidget);
      expect(
        find.byKey(const Key('monitoring-mode-incidents')),
        findsOneWidget,
      );
      expect(find.byKey(const Key('monitoring-mode-journeys')), findsOneWidget);
      expect(find.text('Nhật ký tự động'), findsNothing);

      // Icon động dùng bộ asset WebP mới (trạng thái cảnh báo đỏ khi có đơn cần xử lý).
      expect(
        find.byKey(
          const ValueKey('assets/journeys/tab_intervention_alert.webp'),
        ),
        findsOneWidget,
      );
      expect(
        find.byKey(const ValueKey('assets/journeys/tab_gps_journey.webp')),
        findsOneWidget,
      );

      // Đơn thuần tự động (order-2) không hiện trong hàng đợi giám sát.
      expect(
        find.byKey(const ValueKey('monitoring-order-order-2')),
        findsNothing,
      );

      // Đơn cần xử lý (order-1) gộp 3 ticket vào 1 thẻ duy nhất.
      final order1Card = find.byKey(const ValueKey('monitoring-order-order-1'));
      expect(order1Card, findsOneWidget);
      await tester.tap(order1Card);
      await tester.pumpAndSettle();

      expect(
        find.byKey(const Key('monitoring-order-timeline')),
        findsOneWidget,
      );
      expect(
        find.byKey(const Key('monitoring-channel-switcher')),
        findsOneWidget,
      );

      // Bộ lọc "Đã xong" hiển thị đơn đã có ca CSKH kết thúc (order-3).
      await tester.tap(
        find.byKey(const ValueKey('monitoring-filter-finished')),
      );
      await tester.pumpAndSettle();
      expect(
        find.byKey(const ValueKey('monitoring-order-order-3')),
        findsOneWidget,
      );

      // Quay về "Tất cả" và tìm kiếm.
      await tester.tap(find.byKey(const ValueKey('monitoring-filter-all')));
      await tester.pumpAndSettle();
      await tester.enterText(
        find.byKey(const Key('monitoring-incident-search')),
        'GPS',
      );
      await tester.pumpAndSettle();

      // Chuyển sang Hành trình GPS và chọn order-1.
      await tester.tap(find.byKey(const Key('monitoring-mode-journeys')));
      await tester.pumpAndSettle();
      expect(find.text('Lưu trữ 14 ngày'), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey('journey-order-order-1')));
      await tester.pumpAndSettle();
      expect(archiveRepo.journeyRequests, ['order-1']);

      // Quay lại Cần xử lý: giữ nguyên từ khóa tìm kiếm & đơn đang chọn.
      await tester.tap(find.byKey(const Key('monitoring-mode-incidents')));
      await tester.pumpAndSettle();
      final searchField = tester.widget<TextField>(
        find.byKey(const Key('monitoring-incident-search')),
      );
      expect(searchField.controller?.text, 'GPS');
      expect(order1Card, findsOneWidget);

      // Kiểm tra responsive ở 1440px, 1024px, 390px trên cả 2 tab.
      for (final size in const [
        Size(1440, 900),
        Size(1024, 768),
        Size(390, 844),
      ]) {
        await tester.binding.setSurfaceSize(size);
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull, reason: 'Incidents at $size');

        await tester.ensureVisible(
          find.byKey(const Key('monitoring-mode-journeys')),
        );
        await tester.tap(find.byKey(const Key('monitoring-mode-journeys')));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull, reason: 'Journeys at $size');

        await tester.ensureVisible(
          find.byKey(const Key('monitoring-mode-incidents')),
        );
        await tester.tap(find.byKey(const Key('monitoring-mode-incidents')));
        await tester.pumpAndSettle();
      }
    },
  );

  testWidgets('Calm icon renders when 0 incidents need intervention', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(1440, 900));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    await tester.pumpWidget(
      MaterialApp(
        home: SupportMonitoringScreen(
          repository: WorkspaceRepository(),
          ticketRepository: _EmptyMonitoringTicketRepo(),
          currentUserId: 'staff',
          isAdmin: false,
          tileProvider: WorkspaceTiles(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(
      find.byKey(const ValueKey('assets/journeys/tab_intervention_calm.webp')),
      findsOneWidget,
    );
    expect(find.text('GPS ỔN ĐỊNH'), findsOneWidget);
  });

  testWidgets(
    'Grouped monitoring preserves initialTicketId deep-link, contact hub, custody cockpit, and journey replay jump',
    (tester) async {
      tester.view.physicalSize = const Size(1440, 900);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);

      final archiveRepo = WorkspaceRepository();
      final ticketRepo = _GroupedMonitoringTicketRepo();

      await tester.pumpWidget(
        MaterialApp(
          home: SupportMonitoringScreen(
            repository: archiveRepo,
            ticketRepository: ticketRepo,
            currentUserId: 'staff',
            isAdmin: false,
            tileProvider: WorkspaceTiles(),
            initialTicketId: 'custody',
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(
        find.byKey(const Key('monitoring-order-timeline')),
        findsOneWidget,
      );
      final contactHub = find.byKey(const Key('monitoring-contact-hub'));
      expect(contactHub, findsOneWidget);
      expect(
        find.descendant(of: contactHub, matching: find.text('0909111222')),
        findsOneWidget,
      );
      expect(
        find.descendant(of: contactHub, matching: find.text('0908333444')),
        findsOneWidget,
      );
      expect(
        find.descendant(of: contactHub, matching: find.text('0907555666')),
        findsOneWidget,
      );

      final lookupScrollable = find
          .descendant(
            of: find.byKey(const Key('support-work-lookup-panel')),
            matching: find.byType(Scrollable),
          )
          .first;
      // Vụ mất GPS khi giữ hàng dùng khung leo thang + kết luận thay cho
      // thẻ quy trình chung.
      expect(find.byKey(const Key('custody-escalation-card')), findsOneWidget);
      await tester.scrollUntilVisible(
        find.byKey(const Key('custody-verdict-card')),
        220,
        scrollable: lookupScrollable,
      );
      expect(find.byKey(const Key('custody-verdict-card')), findsOneWidget);
      expect(find.byKey(const Key('monitoring-playbook-card')), findsNothing);

      final replayButton = find.byKey(
        const Key('monitoring-open-journey-replay'),
      );
      await tester.scrollUntilVisible(
        replayButton,
        -220,
        scrollable: lookupScrollable,
      );
      await tester.ensureVisible(replayButton);
      await tester.pumpAndSettle();
      await tester.tap(replayButton);
      await tester.pumpAndSettle();

      expect(archiveRepo.journeyRequests, ['order-1']);
      expect(tester.takeException(), isNull);
    },
  );
}

class _EmptyMonitoringTicketRepo extends MonitoringRepository {
  @override
  Future<List<SupportTicket>> fetchTickets() async => const [];
}

class _GroupedMonitoringTicketRepo extends MonitoringRepository
    implements SupportOrderContextRepository {
  @override
  Future<List<SupportTicket>> fetchTickets() async => [
    // Đơn 1: từng bị thu hồi tự động, sau đó tài xế mới mất GPS khi giữ hàng (Tài xế + Khách).
    monitoringTicket({
      'id': 'order1-auto',
      'order_id': 'order-1',
      'tracking_code': 'GH-10645',
      'requester_id': 'former-driver-1',
      'requester_role': 'driver',
      'requester_name': 'Lê Tài Xế Cũ',
      'created_at': '2026-10-11T07:00:00Z',
      'updated_at': '2026-10-11T07:00:00Z',
    }),
    monitoringTicket({
      'id': 'custody',
      'order_id': 'order-1',
      'tracking_code': 'GH-10645',
      'assigned_to': 'staff',
      'requester_id': 'driver-1',
      'requester_role': 'driver',
      'requester_name': 'Nguyễn Văn Tài',
      'requester_phone': '0909111222',
      'subject': 'Giám sát: mất GPS khi đang giữ hàng',
      'message': 'Mất GPS khi đã nhận hàng; CSKH cần liên hệ xác minh.',
      'last_message_body':
          'Mất GPS khi đã nhận hàng; CSKH cần liên hệ xác minh.',
      'created_at': '2026-10-11T07:30:00Z',
      'updated_at': '2026-10-11T07:30:00Z',
    }),
    monitoringTicket({
      'id': 'custody-customer',
      'order_id': 'order-1',
      'tracking_code': 'GH-10645',
      'requester_id': 'customer-1',
      'requester_role': 'customer',
      'requester_name': 'Lê Khách Đặt',
      'requester_phone': '0908333444',
      'subject': 'Giám sát: cần xác minh hành trình',
      'message': 'Mất GPS khi đã nhận hàng; CSKH cần liên hệ xác minh.',
      'last_message_body':
          'Mất GPS khi đã nhận hàng; CSKH cần liên hệ xác minh.',
      'created_at': '2026-10-11T07:30:00Z',
      'updated_at': '2026-10-11T07:30:00Z',
    }),
    // Đơn 2: chỉ có cặp thông báo thu hồi tự động (ẩn khỏi màn Giám sát).
    monitoringTicket({
      'id': 'auto-driver-2',
      'order_id': 'order-2',
      'tracking_code': 'GH-10647',
      'requester_id': 'driver-2',
      'requester_role': 'driver',
      'requester_name': 'Nguyễn Văn Đạt',
      'requester_phone': '0987654321',
    }),
    monitoringTicket({
      'id': 'auto-customer-2',
      'order_id': 'order-2',
      'tracking_code': 'GH-10647',
      'requester_id': 'customer-2',
      'requester_role': 'customer',
      'requester_name': 'Trần Thu Hà',
      'subject': 'Giám sát: tìm tài xế thay thế',
    }),
    // Đơn 3: có ca mất GPS đã kết thúc + ticket tự động cũ -> thuộc bộ lọc Đã xong.
    monitoringTicket({
      'id': 'order3-closed',
      'order_id': 'order-3',
      'tracking_code': 'GH-10379',
      'status': 'resolved',
      'subject': 'Giám sát: mất GPS khi đang giữ hàng',
      'message': 'Mất GPS khi đã nhận hàng; CSKH cần liên hệ xác minh.',
      'last_message_body':
          'Mất GPS khi đã nhận hàng; CSKH cần liên hệ xác minh.',
    }),
    monitoringTicket({
      'id': 'order3-old-auto',
      'order_id': 'order-3',
      'tracking_code': 'GH-10379',
    }),
  ];

  @override
  Future<SupportOrderContextData> fetch(
    String orderId,
  ) async => SupportOrderContextData(
    order: RiskOrderSummary(
      id: orderId,
      trackingCode: orderId == 'order-2' ? 'GH-10647' : 'GH-10645',
      status: orderId == 'order-2' ? 'pending' : 'delivering',
      customerId: 'customer-1',
      driverId: orderId == 'order-2' ? null : 'driver-1',
      pickupAddress: 'Kho lấy hàng',
      deliveryAddress: 'Điểm giao hàng',
      recipientName: 'Trần Người Nhận',
      recipientPhone: '0907555666',
      driver: const RiskContact(name: 'Nguyễn Văn Tài', phone: '0909111222'),
      customer: const RiskContact(name: 'Lê Khách Đặt', phone: '0908333444'),
    ),
  );
}
