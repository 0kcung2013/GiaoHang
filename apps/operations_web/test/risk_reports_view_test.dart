import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:operations_web/features/risk_reports/data/risk_report_repository.dart';
import 'package:operations_web/features/risk_reports/models/risk_message_evidence.dart';
import 'package:operations_web/features/risk_reports/models/risk_report.dart';
import 'package:operations_web/features/risk_reports/screens/risk_reports_view.dart';
import 'package:operations_web/features/risk_reports/widgets/risk_report_actions.dart';
import 'package:operations_web/features/risk_reports/widgets/risk_work_hud.dart';

void main() {
  testWidgets('shows report metrics, filters and risk card', (tester) async {
    tester.view.physicalSize = const Size(1200, 1600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final repository = _FakeRiskReportRepository([_sampleReport]);

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: RiskReportsView(
            isAdmin: true,
            repository: repository,
            currentUserId: 'staff-1',
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Sự cố'), findsOneWidget);
    expect(find.text('Tổng quan kiểm soát'), findsNothing);
    expect(find.text('Địa chỉ nhận bất thường'), findsOneWidget);
    expect(find.textContaining('GH-00001'), findsOneWidget);
    expect(find.text('Nghiêm trọng'), findsNothing);
    expect(find.textContaining('Nguyễn An'), findsOneWidget);
    expect(find.text('Cần Admin'), findsNothing);
    expect(find.byKey(const Key('risk-search-field')), findsOneWidget);
  });

  testWidgets('mine queue only shows reports assigned to current staff', (
    tester,
  ) async {
    final repository = _FakeRiskReportRepository([
      _normalSortReport,
      _assignedReport,
      _closedReport,
    ]);
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: RiskReportsView(
            isAdmin: false,
            repository: repository,
            currentUserId: 'staff-2',
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Assigned report'), findsOneWidget);
    expect(find.text('Closed report'), findsNothing);
    await tester.tap(find.byKey(const Key('risk-queue-filter')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('risk-queue-mine')));
    await tester.pumpAndSettle();

    expect(find.text('Assigned report'), findsOneWidget);
    expect(find.text('Normal report'), findsNothing);
    expect(find.text('Closed report'), findsNothing);
    await tester.tap(find.byKey(const Key('risk-queue-filter')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('risk-queue-closed')));
    await tester.pumpAndSettle();
    expect(find.text('Closed report'), findsOneWidget);
    expect(find.text('Assigned report'), findsNothing);
  });

  testWidgets(
    'support queue keeps severity and category and groups quick filters',
    (tester) async {
      tester.view.physicalSize = const Size(1440, 900);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final repository = _FakeRiskReportRepository([_sampleReport]);
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: RiskReportsView(
              isAdmin: false,
              repository: repository,
              currentUserId: 'staff-2',
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('HÀNG ĐỢI SỰ CỐ'), findsOneWidget);
      expect(
        find.byKey(const Key('support-create-risk-button')),
        findsOneWidget,
      );
      expect(find.text('Nghiêm trọng'), findsOneWidget);
      expect(
        find.descendant(
          of: find.byType(RiskWorkQueueRow),
          matching: find.text('Địa chỉ đáng ngờ'),
        ),
        findsOneWidget,
      );
      expect(find.text('Chưa tiếp nhận'), findsOneWidget);
      expect(find.text('GH-00001'), findsOneWidget);
      await tester.tap(find.byKey(const Key('risk-queue-filter')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('risk-queue-active')), findsOneWidget);
      expect(find.byKey(const Key('risk-queue-mine')), findsOneWidget);
      expect(find.byKey(const Key('risk-queue-closed')), findsOneWidget);
      expect(find.byKey(const Key('risk-queue-all')), findsNothing);
      await tester.tap(find.byKey(const Key('risk-queue-active')));
      await tester.pumpAndSettle();
      expect(find.textContaining('Quá hạn SLA ·'), findsNothing);
      await tester.tap(find.byTooltip('Lọc thêm'));
      await tester.pumpAndSettle();
      expect(find.textContaining('Quá hạn SLA ·'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('compact support report card fits a 375px viewport', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(375, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: RiskReportsView(
            isAdmin: false,
            repository: _FakeRiskReportRepository([_sampleReport]),
            currentUserId: 'staff-2',
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Địa chỉ nhận bất thường'));
    await tester.pumpAndSettle();
    expect(find.text('Về danh sách sự cố'), findsOneWidget);
    expect(
      find.text('Khách thay đổi địa chỉ nhận nhiều lần trong một giờ.'),
      findsOneWidget,
    );
    await tester.tap(find.text('Về danh sách sự cố'));
    await tester.pumpAndSettle();
    expect(find.text('GH-00001'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('action bar requires ownership before status transitions', (
    tester,
  ) async {
    var assigned = false;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: RiskReportActionBar(
            status: RiskStatus.open,
            assignedToMe: false,
            unassigned: true,
            submitting: false,
            transitions: const [RiskStatus.investigating],
            onAssign: () => assigned = true,
            onTransition: (_) => fail('Transition must stay locked.'),
          ),
        ),
      ),
    );

    expect(find.text('Đang xác minh'), findsNothing);
    await tester.tap(find.text('Nhận xử lý'));
    expect(assigned, isTrue);
  });

  testWidgets('action bar exposes one direct finish action', (tester) async {
    tester.view.physicalSize = const Size(720, 240);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    RiskStatus? selected;

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: RiskReportActionBar(
            status: RiskStatus.investigating,
            assignedToMe: true,
            unassigned: false,
            submitting: false,
            transitions: const [RiskStatus.resolved],
            onAssign: () {},
            onTransition: (status) => selected = status,
          ),
        ),
      ),
    );

    expect(find.text('Kết thúc sự cố'), findsOneWidget);
    expect(find.text('Chờ khách phản hồi'), findsNothing);
    expect(find.text('Trạng thái khác'), findsNothing);
    expect(tester.takeException(), isNull);

    await tester.tap(find.text('Kết thúc sự cố'));
    await tester.pumpAndSettle();
    expect(selected, RiskStatus.resolved);
  });

  for (final alreadyClaimed in [false, true]) {
    testWidgets(
      'claim and reply handles ${alreadyClaimed ? 'competing ownership' : 'a failed first send'}',
      (tester) async {
        final repository = _RiskConversationRepository(
          alreadyClaimed: alreadyClaimed,
        );
        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: RiskReportsView(
                isAdmin: false,
                repository: repository,
                currentUserId: 'staff-2',
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        await tester.tap(find.text(_sampleReport.title));
        await tester.pumpAndSettle();
        final field = find.byKey(const Key('risk-case-message-field'));
        expect(field, findsOneWidget);
        const draft = 'Bạn gửi giúp mình địa chỉ mới.';
        await tester.ensureVisible(field);
        await tester.enterText(field, draft);
        await tester.ensureVisible(find.text('Nhận và gửi'));
        await tester.tap(find.text('Nhận và gửi'));
        await tester.pumpAndSettle();
        expect(repository.claimAttempts, 1);
        if (alreadyClaimed) {
          expect(repository.sendAttempts, 0);
          expect(field, findsNothing);
          return;
        }

        expect(repository.sendAttempts, 1);
        expect(tester.widget<TextField>(field).controller!.text, draft);
        expect(find.text('Chưa gửi được phản hồi.'), findsOneWidget);
        repository.failSend = false;
        final send = find.text('Gửi phản hồi');
        await tester.ensureVisible(send);
        await tester.tap(send);
        await tester.pumpAndSettle();
        expect(repository.claimAttempts, 1);
        expect(repository.sent.single.body, draft);
        expect(tester.widget<TextField>(field).controller!.text, isEmpty);
      },
    );
  }

  testWidgets('orders support reports by SLA overdue and severity priority', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1440, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final repository = _FakeRiskReportRepository([
      _normalSortReport,
      _overdueSortReport,
    ]);

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: RiskReportsView(
            isAdmin: false,
            repository: repository,
            currentUserId: 'staff-2',
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    final overdueY = tester.getTopLeft(find.text('Overdue report')).dy;
    final normalY = tester.getTopLeft(find.text('Normal report')).dy;
    expect(overdueY, lessThan(normalY));

    await tester.tap(find.byTooltip('Lọc thêm'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Khẩn cấp / Cao · 1'));
    await tester.pumpAndSettle();
    expect(find.text('Overdue report'), findsOneWidget);
    expect(find.text('Normal report'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('search filters the visible reports', (tester) async {
    final repository = _FakeRiskReportRepository([_sampleReport]);
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: RiskReportsView(
            isAdmin: false,
            repository: repository,
            currentUserId: 'staff-2',
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.enterText(
      find.byKey(const Key('risk-search-field')),
      'KHÔNG-TỒN-TẠI',
    );
    await tester.pump();

    expect(find.text('Không có báo cáo phù hợp'), findsOneWidget);
  });

  testWidgets('refreshes the queue when a realtime report change arrives', (
    tester,
  ) async {
    final repository = _RealtimeRiskReportRepository([_sampleReport]);
    addTearDown(repository.dispose);

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: RiskReportsView(
            isAdmin: false,
            repository: repository,
            currentUserId: 'staff-2',
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(repository.fetchCount, 1);

    repository.reports.add(_normalSortReport);
    repository.emitChange();
    await tester.pumpAndSettle();

    expect(repository.fetchCount, 2);
  });

  testWidgets('filters support reports by any of the 9 risk categories', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1440, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final repository = _FakeRiskReportRepository([
      _sampleReport, // suspiciousAddress
      _normalSortReport, // deliveryDelay
    ]);

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: RiskReportsView(
            isAdmin: false,
            repository: repository,
            currentUserId: 'staff-2',
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('risk-category-bar')), findsOneWidget);
    for (final category in RiskCategory.values) {
      expect(find.byKey(Key('risk-category-${category.name}')), findsOneWidget);
    }

    await tester.tap(find.byKey(const Key('risk-category-deliveryDelay')));
    await tester.pumpAndSettle();
    expect(find.text('Normal report'), findsOneWidget);
    expect(find.text('Địa chỉ nhận bất thường'), findsNothing);

    await tester.tap(find.byKey(const Key('risk-category-all')));
    await tester.pumpAndSettle();
    expect(find.text('Normal report'), findsOneWidget);
    expect(find.text('Địa chỉ nhận bất thường'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}

final _sampleReport = RiskReport(
  id: 'risk-1',
  orderId: 'order-1',
  reportedBy: 'staff-2',
  assignedTo: null,
  category: RiskCategory.suspiciousAddress,
  severity: RiskSeverity.critical,
  status: RiskStatus.open,
  title: 'Địa chỉ nhận bất thường',
  description: 'Khách thay đổi địa chỉ nhận nhiều lần trong một giờ.',
  resolution: null,
  createdAt: DateTime(2026, 8, 1, 10),
  updatedAt: DateTime(2026, 8, 1, 10, 5),
  reporterRole: RiskReporterRole.customer,
  reporterName: 'Nguyễn An',
  triageDueAt: DateTime(2026, 8, 1, 10, 10),
  escalatedAt: DateTime(2026, 8, 1, 10, 11),
  interventionState: RiskInterventionState.awaitingTriage,
  order: const RiskOrderSummary(
    trackingCode: 'GH-00001',
    status: 'delivering',
    pickupAddress: 'Thủ Dầu Một, Bình Dương',
    deliveryAddress: 'Quận 1, TP.HCM',
  ),
);

final _normalSortReport = RiskReport(
  id: 'normal-risk',
  orderId: 'normal-order',
  reportedBy: 'customer-1',
  assignedTo: null,
  category: RiskCategory.deliveryDelay,
  severity: RiskSeverity.medium,
  status: RiskStatus.open,
  title: 'Normal report',
  description: 'Waiting for triage.',
  resolution: null,
  createdAt: DateTime(2026, 8, 1, 11),
  updatedAt: DateTime(2026, 8, 1, 11, 5),
  triageDueAt: DateTime(2026, 8, 1, 11, 10),
  order: const RiskOrderSummary(
    trackingCode: 'GH-NORMAL',
    status: 'delivering',
    pickupAddress: 'Pickup',
    deliveryAddress: 'Delivery',
  ),
);

final _overdueSortReport = RiskReport(
  id: 'overdue-risk',
  orderId: 'overdue-order',
  reportedBy: 'driver-1',
  assignedTo: null,
  category: RiskCategory.safety,
  severity: RiskSeverity.high,
  status: RiskStatus.open,
  title: 'Overdue report',
  description: 'Needs immediate triage.',
  resolution: null,
  createdAt: DateTime(2026, 8, 1, 10),
  updatedAt: DateTime(2026, 8, 1, 10, 5),
  triageDueAt: DateTime(2026, 8, 1, 10, 10),
  escalatedAt: DateTime(2026, 8, 1, 10, 11),
  interventionState: RiskInterventionState.awaitingTriage,
  order: const RiskOrderSummary(
    trackingCode: 'GH-OVERDUE',
    status: 'delivering',
    pickupAddress: 'Pickup',
    deliveryAddress: 'Delivery',
  ),
);

final _assignedReport = RiskReport(
  id: 'assigned-risk',
  orderId: 'assigned-order',
  reportedBy: 'customer-2',
  assignedTo: 'staff-2',
  assignedToName: 'CSKH Bình',
  category: RiskCategory.contactIssue,
  severity: RiskSeverity.medium,
  status: RiskStatus.investigating,
  title: 'Assigned report',
  description: 'Owned by current staff.',
  resolution: null,
  createdAt: DateTime(2026, 8, 1, 9),
  updatedAt: DateTime(2026, 8, 1, 9, 5),
  order: const RiskOrderSummary(
    trackingCode: 'GH-ASSIGNED',
    status: 'delivering',
    pickupAddress: 'Pickup',
    deliveryAddress: 'Delivery',
  ),
);

final _closedReport = RiskReport(
  id: 'closed-risk',
  orderId: 'closed-order',
  reportedBy: 'customer-1',
  assignedTo: 'staff-2',
  category: RiskCategory.contactIssue,
  severity: RiskSeverity.medium,
  status: RiskStatus.resolved,
  title: 'Closed report',
  description: 'Resolved.',
  resolution: 'Done.',
  createdAt: DateTime(2026, 8, 1),
  updatedAt: DateTime(2026, 8, 2),
  order: const RiskOrderSummary(
    trackingCode: 'GH-CLOSED',
    status: 'delivered',
    pickupAddress: 'Pickup',
    deliveryAddress: 'Delivery',
  ),
);

class _FakeRiskReportRepository implements RiskReportRepository {
  _FakeRiskReportRepository(this.reports);
  final List<RiskReport> reports;

  @override
  Future<void> assignToMe(String reportId) async {}

  @override
  Future<void> changeStatus(
    String reportId,
    RiskStatus status, {
    String? resolution,
  }) async {}

  @override
  Future<void> createReport(RiskReportDraft draft) async {}

  @override
  Future<List<RiskReportEvent>> fetchEvents(String reportId) async => [];

  @override
  Future<List<RiskOrderMessage>> fetchOrderMessages(String orderId) async => [];

  @override
  Future<List<RiskMessageEvidence>> fetchMessageEvidence(
    String reportId,
  ) async => [];

  @override
  Future<List<RiskMessageEvidence>> attachMessageEvidence(
    String reportId,
    List<String> messageIds,
  ) async => [];

  @override
  Future<List<RiskReport>> fetchReports() async => reports;
}

class _RiskConversationRepository extends _FakeRiskReportRepository
    implements RiskCaseConversationRepository {
  _RiskConversationRepository({required this.alreadyClaimed})
    : super([_sampleReport]);

  final bool alreadyClaimed;
  final sent = <CaseMessage>[];
  bool failSend = true;
  int claimAttempts = 0;
  int sendAttempts = 0;

  @override
  Future<void> assignToMe(String reportId) async {
    claimAttempts++;
    reports[0] = RiskReport.fromJson({
      ...reports.single.toJson(),
      'assigned_to': alreadyClaimed ? 'other-staff' : 'staff-2',
      'status': RiskStatus.investigating.databaseValue,
    });
    if (alreadyClaimed) throw StateError('Already assigned');
  }

  @override
  Future<List<CaseMessage>> fetchCaseMessages(String reportId) async => sent;

  @override
  Future<void> postCaseMessage(
    String reportId,
    String body, {
    required CaseMessageVisibility visibility,
  }) async {
    sendAttempts++;
    if (failSend) throw StateError('Send failed');
    sent.add(
      CaseMessage(
        id: 'reply',
        caseId: reportId,
        senderId: 'staff-2',
        senderRole: 'support',
        visibility: visibility,
        body: body,
        createdAt: DateTime(2026, 8, 1, 10, 15),
      ),
    );
  }
}

class _RealtimeRiskReportRepository extends _FakeRiskReportRepository
    implements RiskReportChangesRepository {
  _RealtimeRiskReportRepository(super.reports);

  final _changes = StreamController<void>.broadcast();
  int fetchCount = 0;

  void emitChange() => _changes.add(null);
  Future<void> dispose() => _changes.close();

  @override
  Stream<void> watchReportChanges() => _changes.stream;

  @override
  Future<List<RiskReport>> fetchReports() async {
    fetchCount += 1;
    return reports;
  }
}
