import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:operations_web/features/risk_reports/data/risk_report_repository.dart';
import 'package:operations_web/features/risk_reports/models/risk_report.dart';
import 'package:operations_web/features/risk_reports/screens/risk_reports_view.dart';
import 'package:operations_web/features/support/data/support_ticket_repository.dart';
import 'package:operations_web/features/support/models/support_ticket.dart';
import 'package:operations_web/features/support/screens/support_home_screen.dart';

void main() {
  testWidgets('work queue opens an interactive sample and resets on close', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: SupportHomeScreen(
          repository: _EmptyWorkQueue(),
          currentUserId: 'real-staff',
          workQueue: true,
          digitalTwin: true,
          showSampleInQueue: true,
        ),
      ),
    );
    await tester.pumpAndSettle();

    const subject = 'Khách hỏi giờ giao dự kiến';
    final sample = find.text(subject);
    expect(find.text('Mẫu'), findsOneWidget);
    expect(find.text('Hồ sơ mẫu'), findsNothing);
    final search = find.byKey(const Key('support-ticket-search'));
    await tester.enterText(search, 'GH-KHONG-KHOP');
    await tester.pumpAndSettle();
    expect(sample, findsNothing);
    await tester.enterText(search, '');
    await tester.pumpAndSettle();
    await tester.tap(sample);
    await tester.pumpAndSettle();
    expect(
      find.descendant(of: find.byType(Dialog), matching: sample),
      findsOneWidget,
    );
    final orderCode = find.byKey(const Key('support-work-lookup-code'));
    await tester.ensureVisible(orderCode);
    await tester.enterText(orderCode, 'GH-MAU-001');
    await tester.testTextInput.receiveAction(TextInputAction.search);
    await tester.pumpAndSettle();
    expect(find.text('Kết quả tra cứu GH-MAU-001'), findsOneWidget);
    final paymentTitle = find.text('Thanh toán và khoản thu');
    await tester.ensureVisible(paymentTitle);
    expect(
      tester.widget<Text>(paymentTitle).style?.fontWeight,
      FontWeight.w700,
    );

    const response = 'Mình đang kiểm tra giờ giao.';
    await tester.enterText(
      find.byKey(const Key('support-case-message-field')),
      response,
    );
    await tester.tap(find.byKey(const Key('send-support-case-message')));
    await tester.pumpAndSettle();
    expect(find.text(response), findsOneWidget);
    expect(find.byKey(const Key('support-ticket-wait-action')), findsOneWidget);

    await tester.tap(find.byTooltip('Đóng mẫu'));
    await tester.pumpAndSettle();
    expect(sample, findsOneWidget);
    await tester.tap(sample);
    await tester.pumpAndSettle();
    expect(find.text(response), findsNothing);
    expect(find.text('Nhận và gửi'), findsOneWidget);
  });

  testWidgets('incident queue opens the sample with local order actions', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(375, 640);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: RiskReportsView(
            isAdmin: false,
            repository: _EmptyIncidentQueue(),
            currentUserId: 'real-staff',
            showSampleInQueue: true,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Mẫu'), findsOneWidget);
    await tester.tap(find.text('Hàng vượt kích thước xe'));
    await tester.pumpAndSettle();

    final reference = find.text('Thông tin đối chiếu');
    await tester.ensureVisible(reference);
    await tester.tap(reference);
    await tester.pumpAndSettle();
    expect(find.text('Liên hệ các bên'), findsOneWidget);
    expect(find.text('Xem hành trình GPS'), findsNothing);

    final cancelDriver = find.byKey(const Key('release-driver-button'));
    await tester.ensureVisible(cancelDriver);
    await tester.tap(cancelDriver);
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('confirm-risk-operation')));
    await tester.pumpAndSettle();
    expect(find.text('Đã cập nhật xử lý đơn.'), findsOneWidget);
    expect(find.text('Kết thúc sự cố'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}

class _EmptyWorkQueue extends Fake implements SupportTicketRepository {
  @override
  Future<List<SupportTicket>> fetchTickets() async => const [];
}

class _EmptyIncidentQueue extends Fake implements RiskReportRepository {
  @override
  Future<List<RiskReport>> fetchReports() async => const [];
}
