import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:operations_web/features/risk_reports/data/risk_report_repository.dart';
import 'package:operations_web/features/risk_reports/models/risk_message_evidence.dart';
import 'package:operations_web/features/risk_reports/models/risk_report.dart';
import 'package:operations_web/features/risk_reports/screens/risk_reports_view.dart';
import 'package:operations_web/features/risk_reports/widgets/risk_report_actions.dart';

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

  testWidgets('support queue hides severity metrics and severity badges', (
    tester,
  ) async {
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

    expect(find.text('Nghiêm trọng'), findsNothing);
    expect(find.text('Mức độ'), findsNothing);
    expect(find.text('Trạng thái'), findsNothing);
    expect(find.byKey(const Key('create-risk-report-button')), findsNothing);
    expect(find.text('GH-00001'), findsOneWidget);
    expect(find.byKey(const Key('risk-reporter-avatar')), findsNothing);
    await tester.tap(find.byKey(const Key('risk-queue-filter')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('risk-queue-active')), findsOneWidget);
    expect(find.byKey(const Key('risk-queue-closed')), findsOneWidget);
    expect(find.byKey(const Key('risk-queue-all')), findsNothing);
    expect(find.text('Cần Admin'), findsNothing);
    expect(find.text('Chưa có người phụ trách'), findsNothing);
  });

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

    expect(find.text('Kết thúc'), findsOneWidget);
    expect(find.text('Chờ khách phản hồi'), findsNothing);
    expect(find.text('Trạng thái khác'), findsNothing);
    expect(tester.takeException(), isNull);

    await tester.tap(find.text('Kết thúc'));
    await tester.pumpAndSettle();
    expect(selected, RiskStatus.resolved);
  });

  testWidgets(
    'orders reports by update time regardless of response deadlines',
    (tester) async {
      tester.view.physicalSize = const Size(1200, 1600);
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
      expect(normalY, lessThan(overdueY));
    },
  );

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
