import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:operations_web/features/support/models/support_ticket.dart';
import 'package:operations_web/features/support_monitoring/screens/support_monitoring_screen.dart';

import 'support_journey_workspace_test.dart';
import 'support_monitoring_workflow_test.dart';

void main() {
  testWidgets(
    'Monitoring HUD shows real KPIs, switches modes preserving state, and fits 1440/1024/390',
    (tester) async {
      await tester.binding.setSurfaceSize(const Size(1440, 900));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      final archiveRepo = WorkspaceRepository();
      final ticketRepo = _DualModeMonitoringTicketRepo();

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

      // Default mode is Sự cố giám sát when tickets are active.
      expect(find.byKey(const Key('monitoring-kpi-intervention')), findsOneWidget);
      expect(find.byKey(const Key('monitoring-kpi-tracking')), findsOneWidget);
      expect(find.byKey(const Key('monitoring-kpi-automatic')), findsOneWidget);
      expect(find.byKey(const Key('monitoring-kpi-archives')), findsOneWidget);
      expect(find.text('Sự cố giám sát'), findsOneWidget);
      expect(find.text('Hành trình GPS'), findsWidgets);

      // Select an incident ticket and type a filter query.
      final urgentCard = find.byKey(const ValueKey('monitoring-ticket-custody'));
      expect(urgentCard, findsOneWidget);
      await tester.tap(urgentCard);
      await tester.pumpAndSettle();

      await tester.enterText(
        find.byKey(const Key('monitoring-incident-search')),
        'GPS',
      );
      await tester.pumpAndSettle();

      // Switch to Hành trình GPS mode and select an order.
      await tester.tap(find.byKey(const Key('monitoring-mode-journeys')));
      await tester.pumpAndSettle();
      expect(find.text('Lưu trữ 14 ngày'), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey('journey-order-order-1')));
      await tester.pumpAndSettle();
      expect(archiveRepo.journeyRequests, ['order-1']);

      // Switch back to Sự cố giám sát: search text & selected ticket preserved.
      await tester.tap(find.byKey(const Key('monitoring-mode-incidents')));
      await tester.pumpAndSettle();
      final searchField = tester.widget<TextField>(
        find.byKey(const Key('monitoring-incident-search')),
      );
      expect(searchField.controller?.text, 'GPS');
      expect(find.byKey(const ValueKey('monitoring-ticket-custody')), findsOneWidget);

      // Tap KPI "Thu hồi tự động" filters to automatic scope.
      await tester.enterText(
        find.byKey(const Key('monitoring-incident-search')),
        '',
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('monitoring-kpi-automatic')));
      await tester.pumpAndSettle();
      expect(
        find.byKey(const ValueKey('monitoring-ticket-automatic')),
        findsOneWidget,
      );

      // Tap KPI "Hành trình GPS 14 ngày" switches back to journeys with order-1 still loaded.
      await tester.tap(find.byKey(const Key('monitoring-kpi-archives')));
      await tester.pumpAndSettle();
      expect(archiveRepo.journeyRequests, ['order-1']);

      // Responsive verification: 1440px, 1024px, 390px in both modes.
      for (final size in const [
        Size(1440, 900),
        Size(1024, 768),
        Size(390, 844),
      ]) {
        await tester.binding.setSurfaceSize(size);
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull, reason: 'Journeys at $size');

        await tester.tap(find.byKey(const Key('monitoring-mode-incidents')));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull, reason: 'Incidents at $size');

        await tester.tap(find.byKey(const Key('monitoring-mode-journeys')));
        await tester.pumpAndSettle();
      }
    },
  );
}

class _DualModeMonitoringTicketRepo extends MonitoringRepository {
  @override
  Future<List<SupportTicket>> fetchTickets() async => [
    monitoringTicket(),
    monitoringTicket({
      'id': 'custody',
      'assigned_to': 'staff',
      'subject': 'Giám sát: mất GPS khi đang giữ hàng',
      'message': 'Mất GPS khi đã nhận hàng; CSKH cần liên hệ xác minh.',
      'last_message_body':
          'Mất GPS khi đã nhận hàng; CSKH cần liên hệ xác minh.',
    }),
  ];
}
