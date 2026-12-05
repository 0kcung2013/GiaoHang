import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:operations_web/features/risk_reports/models/risk_report.dart';
import 'package:operations_web/features/risk_reports/widgets/risk_report_actions.dart';
import 'package:operations_web/features/risk_reports/widgets/risk_report_detail_body.dart';
import 'package:operations_web/features/support_reviews/twin/review_hud_theme.dart';

void main() {
  testWidgets(
    'dark HUD desktop incident renders balanced 2-column layout with side-by-side decisions',
    (tester) async {
      tester.view.physicalSize = const Size(1440, 900);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);

      await tester.pumpWidget(
        MaterialApp(
          theme: reviewHudThemeData(ThemeData.dark()),
          home: Scaffold(
            body: Column(
              children: [
                Expanded(child: _darkHudBody()),
                RiskReportActionBar(
                  status: RiskStatus.investigating,
                  assignedToMe: true,
                  unassigned: false,
                  submitting: false,
                  transitions: const [RiskStatus.resolved],
                  onAssign: () {},
                  onTransition: (_) {},
                ),
              ],
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Balanced 2-column workbench is active on wide Dark HUD desktop.
      expect(
        find.byKey(const Key('risk-desktop-split-layout')),
        findsOneWidget,
      );
      expect(find.byKey(const Key('risk-summary-card')), findsOneWidget);
      expect(
        find.byKey(const Key('risk-workspace-primary-column')),
        findsOneWidget,
      );
      expect(
        find.byKey(const Key('risk-workspace-side-column')),
        findsOneWidget,
      );

      // Decision buttons sit side-by-side instead of full-width stacked bars.
      final continueRect = tester.getRect(
        find.byKey(const Key('continue-delivery-button')),
      );
      final returnRect = tester.getRect(
        find.byKey(const Key('return-order-button')),
      );
      expect(continueRect.top, closeTo(returnRect.top, 2));
      expect(returnRect.left, greaterThan(continueRect.right));

      // Side rail surfaces contacts, order details, and history without empty void.
      final primaryRect = tester.getRect(
        find.byKey(const Key('risk-workspace-primary-column')),
      );
      final sideRect = tester.getRect(
        find.byKey(const Key('risk-workspace-side-column')),
      );
      expect(sideRect.left, greaterThan(primaryRect.right));
      expect(find.text('Liên hệ các bên'), findsOneWidget);
      expect(find.text('Lộ trình & Bằng chứng'), findsOneWidget);
      expect(find.text('Xem hành trình GPS'), findsOneWidget);

      // Footer balances status hint on the left with action on the right.
      expect(
        find.text('Bạn đang phụ trách · Đóng hồ sơ sau khi xử lý xong'),
        findsOneWidget,
      );
      expect(find.text('Kết thúc sự cố'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'dark HUD falls back cleanly to single column on narrow screens',
    (tester) async {
      tester.view.physicalSize = const Size(420, 800);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);

      await tester.pumpWidget(
        MaterialApp(
          theme: reviewHudThemeData(ThemeData.dark()),
          home: Scaffold(body: _darkHudBody()),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('risk-desktop-split-layout')), findsNothing);
      expect(find.text('Thông tin đối chiếu'), findsOneWidget);
      expect(find.byKey(const Key('continue-delivery-button')), findsOneWidget);
      expect(find.byKey(const Key('return-order-button')), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );
}

Widget _darkHudBody() {
  final report = RiskReport(
    id: 'risk-hud-1',
    orderId: 'order-hud-1',
    reportedBy: 'staff-1',
    assignedTo: 'staff-1',
    assignedToName: 'Chăm sóc khách hàng',
    category: RiskCategory.contactIssue,
    severity: RiskSeverity.medium,
    status: RiskStatus.investigating,
    title: 'Trao đổi với CSKH',
    description: 'ko nhận hàng',
    resolution: null,
    createdAt: DateTime(2026, 12, 5, 18),
    updatedAt: DateTime(2026, 12, 5, 18, 30),
    reporterRole: RiskReporterRole.support,
    reporterName: 'Chăm sóc khách hàng',
    order: const RiskOrderSummary(
      trackingCode: 'GH-18645',
      status: 'delivering',
      pickupAddress: '12 Nguyễn Huệ, Quận 1',
      deliveryAddress: '85 Lê Văn Sỹ, Quận 3',
      recipientName: 'Nguyễn Minh Anh',
      recipientPhone: '0901234567',
    ),
  );

  return RiskReportDetailBody(
    report: report,
    currentUserId: 'staff-1',
    intervention: RiskIntervention(
      riskReportId: report.id,
      orderId: report.orderId,
      state: RiskInterventionState.awaitingTriage,
      driverId: 'driver-1',
      decisionDueAt: DateTime(2026, 12, 5, 19),
      instruction: null,
      driverReleasedAt: null,
    ),
    notes: const [],
    attachments: const [],
    messageEvidence: const [],
    availableMessages: const [],
    evidenceLoading: false,
    attachingEvidence: false,
    onAttachEvidence: (_) async {},
    caseMessages: const [],
    canReply: false,
    onSendMessage: (_, _) async {},
    events: const [],
    onHoldBeforePickup: () async {},
    onDecision: (_, _) async {},
    onApproveReturn: (_) async {},
    onConfirmCustody: () async {},
    onResumeOrder: () async {},
    onAddNote: (_) async {},
  );
}
