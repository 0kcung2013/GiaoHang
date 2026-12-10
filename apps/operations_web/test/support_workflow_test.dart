import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:giaohang_domain/giaohang_domain.dart'
    show RiskCategory, RiskOrderSummary, SupportIssue;
import 'package:operations_web/features/support/data/support_order_context_repository.dart';
import 'package:operations_web/features/support/data/support_ticket_repository.dart';
import 'package:operations_web/features/support/constants/support_risk_conversion_strings.dart';
import 'package:operations_web/features/support/dialogs/support_resolution_dialog.dart';
import 'package:operations_web/features/support/dialogs/support_ticket_detail_dialog.dart';
import 'package:operations_web/features/support/models/support_ticket.dart';
import 'package:operations_web/features/support/screens/support_home_screen.dart';
import 'package:operations_web/features/support/widgets/support_order_context.dart';
import 'package:operations_web/features/support/widgets/support_work_theme.dart';
import 'package:operations_web/features/support_orders/models/support_order.dart';
import 'package:operations_web/features/support_reviews/twin/review_hud_theme.dart';

void main() {
  testWidgets(
    'missing delivery ticket links the order to evidence and recovery',
    (tester) async {
      final now = DateTime(2026, 12, 8);
      final ticket = SupportTicket(
        id: 'missing-delivery-ticket',
        orderId: 'delivered-order',
        requesterId: 'customer',
        subject: SupportIssue.recipientDidNotReceive.subject,
        message: 'Người nhận vẫn chưa có hàng.',
        status: SupportTicketStatus.open,
        priority: SupportTicketPriority.high,
        createdAt: now,
        updatedAt: now,
      );
      final repository = _MissingDeliveryOrderContext();
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SupportOrderContext(
              orderId: ticket.orderId!,
              ticket: ticket,
              repository: repository,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(repository.requestedOrderId, ticket.orderId);
      expect(find.text('Bằng chứng và truy thu'), findsOneWidget);
      expect(find.text('GH-TEST · Đã giao'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  for (final startsDark in [true, false]) {
    testWidgets(
      'work conversion uses matching colors from ${startsDark ? 'queue' : 'direct route'}',
      (tester) async {
        final repository = _ConversionRepository()
          ..update(SupportTicketStatus.inProgress, owner: 'staff');
        addTearDown(repository.changes.close);
        await tester.pumpWidget(
          MaterialApp(
            theme: startsDark ? reviewHudThemeData(ThemeData.light()) : null,
            home: Scaffold(
              body: SupportTicketDetailDialog(
                ticket: repository.ticket,
                currentUserId: 'staff',
                isAdmin: false,
                repository: repository,
                embedded: true,
                workQueue: true,
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        await tester.tap(find.byType(PopupMenuButton<VoidCallback>));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Chuyển báo cáo sự cố'));
        await tester.pumpAndSettle();

        final title = find.text(SupportRiskConversionStrings.heading);
        final dialog = find.ancestor(of: title, matching: find.byType(Dialog));
        final theme = Theme.of(tester.element(title));
        expect(theme.brightness, Brightness.light);
        expect(
          tester.widget<Dialog>(dialog).backgroundColor ??
              theme.dialogTheme.backgroundColor,
          SupportWorkColors.panel,
        );
        final editable = find.descendant(
          of: find.byKey(const Key('support-risk-description')),
          matching: find.byType(TextField),
        );
        expect(
          tester.widget<TextField>(editable).style?.color,
          SupportWorkColors.text,
        );
        expect(
          tester.widget<TextField>(editable).decoration?.fillColor ??
              theme.inputDecorationTheme.fillColor,
          SupportWorkColors.bgPage,
        );

        final typeButton = find.byType(DropdownButton<RiskCategory>);
        final typeStyle = tester.widget<DropdownButton<RiskCategory>>(
          typeButton,
        );
        expect(typeStyle.dropdownColor, SupportWorkColors.panel);
        expect(typeStyle.focusColor, SupportWorkColors.bgPage);
        expect(typeStyle.style?.color, SupportWorkColors.text);
        await tester.ensureVisible(typeButton);
        await tester.tap(typeButton);
        await tester.pumpAndSettle();
        await tester.tap(find.text('Hàng hóa').last);
        await tester.pumpAndSettle();
        expect(find.text('Hàng hóa'), findsOneWidget);
      },
    );
  }

  for (final startsDark in [true, false]) {
    testWidgets(
      'work resolution uses a dark surface from ${startsDark ? 'queue' : 'direct route'}',
      (tester) async {
        final repository = _Repository()
          ..update(SupportTicketStatus.inProgress, owner: 'staff');
        addTearDown(repository.changes.close);
        await tester.pumpWidget(
          MaterialApp(
            theme: startsDark ? reviewHudThemeData(ThemeData.light()) : null,
            home: Scaffold(
              body: SupportTicketDetailDialog(
                ticket: repository.ticket,
                currentUserId: 'staff',
                isAdmin: false,
                repository: repository,
                embedded: true,
                workQueue: true,
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const Key('work-primary-finish')));
        await tester.pumpAndSettle();

        final dialog = find.descendant(
          of: find.byType(SupportResolutionDialog),
          matching: find.byType(Dialog),
        );
        final theme = Theme.of(tester.element(dialog));
        expect(theme.brightness, Brightness.light);
        expect(
          tester.widget<Dialog>(dialog).backgroundColor ??
              theme.dialogTheme.backgroundColor,
          SupportWorkColors.panel,
        );

        final input = find.byKey(const Key('support-resolution-field'));
        expect(
          tester.widget<TextField>(input).decoration!.fillColor ??
              theme.inputDecorationTheme.fillColor,
          SupportWorkColors.bgPage,
        );
        await tester.tap(find.text('Hủy'));
        await tester.pumpAndSettle();
        expect(repository.ticket.status, SupportTicketStatus.inProgress);
      },
    );
  }

  testWidgets('direct work case keeps dark collapsible lookup beside chat', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1200, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final repository = _Repository();
    addTearDown(repository.changes.close);
    final lookedUp = <String>[];
    final order = SupportOrder(
      id: 'looked-up-order',
      trackingCode: 'GH-TEST-001',
      status: 'delivering',
      pickupAddress: 'Điểm lấy hàng thử',
      deliveryAddress: 'Điểm giao hàng thử',
      createdAt: DateTime(2026),
      updatedAt: DateTime(2026),
    );
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SupportTicketDetailDialog(
            ticket: repository.ticket,
            currentUserId: 'staff',
            isAdmin: false,
            repository: repository,
            embedded: true,
            workQueue: true,
            defaultShowContext: true,
            orderLookup: (code) async {
              lookedUp.add(code);
              return code == order.trackingCode ? order : null;
            },
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    final title = find.text('Người yêu cầu');
    expect(Theme.of(tester.element(title.first)).brightness, Brightness.light);
    expect(find.text('Chưa gắn đơn'), findsOneWidget);

    final draft = find.byKey(const Key('support-case-message-field'));
    final field = find.byKey(const Key('support-work-lookup-code'));
    final submit = find.byKey(const Key('support-work-lookup-submit'));
    await tester.enterText(draft, 'Đang hỏi mã đơn');
    await tester.enterText(field, 'GH-KHONG-KHOP');
    await tester.tap(submit);
    await tester.pumpAndSettle();
    expect(find.text('Chưa tìm thấy đơn theo mã này.'), findsOneWidget);

    await tester.enterText(field, ' #gh-test-001 ');
    await tester.testTextInput.receiveAction(TextInputAction.search);
    await tester.pumpAndSettle();
    expect(lookedUp, ['GH-KHONG-KHOP', order.trackingCode]);
    expect(find.text('Chưa gắn đơn'), findsNothing);
    expect(find.text('Kết quả tra cứu ${order.trackingCode}'), findsOneWidget);
    expect(repository.ticket.orderId, isNull);
    expect(tester.widget<TextField>(draft).controller!.text, 'Đang hỏi mã đơn');

    final routeTitle = find.text('Thông tin đơn');
    final address = find.text(order.pickupAddress);
    expect(address, findsNothing);
    await tester.tap(routeTitle);
    await tester.pumpAndSettle();
    expect(address, findsOneWidget);
    expect(find.byType(Dialog), findsOneWidget);
    await tester.tap(find.byTooltip('Đóng').last);
    await tester.pumpAndSettle();
    expect(address, findsNothing);

    final toggle = find.byKey(const Key('support-work-case-context'));
    await tester.tap(toggle);
    await tester.pumpAndSettle();
    expect(field, findsNothing);
    expect(tester.widget<TextField>(draft).controller!.text, 'Đang hỏi mã đơn');

    tester.view.physicalSize = const Size(400, 800);
    await tester.pumpAndSettle();
    await tester.tap(toggle);
    await tester.pumpAndSettle();
    expect(find.text('Kết quả tra cứu ${order.trackingCode}'), findsOneWidget);

    await tester.tap(find.byTooltip('Xóa kết quả tra cứu'));
    await tester.pumpAndSettle();
    expect(find.text('Chưa gắn đơn'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'work processing is the entry point and switching to overview keeps its draft',
    (tester) async {
      tester.view.physicalSize = const Size(1440, 900);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final repository = _Repository()
        ..update(SupportTicketStatus.inProgress, owner: 'staff');
      addTearDown(repository.changes.close);

      await tester.pumpWidget(
        MaterialApp(
          home: SupportHomeScreen(
            workQueue: true,
            digitalTwin: true,
            repository: repository,
            currentUserId: 'staff',
          ),
        ),
      );
      await tester.pumpAndSettle();
      final overview = find.text('Toàn cảnh công việc');
      final overviewButton = find.text('Toàn cảnh');
      final processButton = find.text('Xử lý hồ sơ');
      final field = find.byKey(const Key('support-case-message-field'));
      const draft = 'Đang kiểm tra hành trình';
      // Mở thẳng vào chế độ Xử lý hồ sơ (không bị chắn bởi Toàn cảnh).
      expect(overview, findsNothing);
      expect(overviewButton, findsOneWidget);
      await tester.tap(find.byKey(const Key('support-work-scope')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('support-queue-mine')));
      await tester.pumpAndSettle();
      await tester.tap(find.text(repository.ticket.subject));
      await tester.pumpAndSettle();
      expect(
        find.byKey(const Key('support-work-lookup-panel')),
        findsOneWidget,
      );
      expect(field.hitTestable(), findsOneWidget);
      await tester.enterText(field, draft);
      await tester.tap(overviewButton);
      await tester.pumpAndSettle();
      expect(overview, findsOneWidget);
      expect(field, findsNothing);

      tester.view.physicalSize = const Size(540, 700);
      await tester.pumpAndSettle();
      expect(overview, findsOneWidget);
      await tester.tap(processButton);
      await tester.pumpAndSettle();
      expect(overview, findsNothing);
      expect(tester.widget<TextField>(field).controller!.text, draft);
      expect(
        find.byKey(const Key('work-primary-finish')).hitTestable(),
        findsOneWidget,
      );
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'work queue surfaces direct actions and quick replies while excluding monitoring cases',
    (tester) async {
      tester.view.physicalSize = const Size(1440, 900);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final repository = _MonitoringMixRepository();
      addTearDown(repository.changes.close);

      await tester.pumpWidget(
        MaterialApp(
          home: SupportHomeScreen(
            workQueue: true,
            digitalTwin: true,
            repository: repository,
            currentUserId: 'staff',
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Toàn bộ hồ sơ giám sát được tách riêng sang tab Giám sát, không hiển thị ở Công việc.
      expect(find.text('Giám sát: mất GPS khi đang giữ hàng'), findsNothing);
      expect(find.text('Giám sát: thu hồi phân công'), findsNothing);
      expect(find.text('Khách hỏi tiến độ giao hàng'), findsOneWidget);

      // Mở hồ sơ Công việc, bấm mẫu phản hồi nhanh và nút Nhận xử lý trực tiếp trên header.
      await tester.tap(find.text('Khách hỏi tiến độ giao hàng'));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('work-primary-accept')), findsOneWidget);
      expect(find.text('Liên hệ tài xế'), findsNothing);
      await tester.tap(find.byKey(const Key('support-reply-template-menu')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Liên hệ tài xế'));
      await tester.pumpAndSettle();
      final field = find.byKey(const Key('support-case-message-field'));
      expect(
        tester.widget<TextField>(field).controller!.text,
        contains('đối chiếu hành trình GPS'),
      );
      await tester.tap(find.byKey(const Key('work-primary-accept')));
      await tester.pumpAndSettle();
      expect(repository.acceptCalls, 1);
      expect(find.byKey(const Key('work-primary-finish')), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('work queue coalesces updates and recovers from a stream error', (
    tester,
  ) async {
    final repository = _Repository();
    addTearDown(repository.changes.close);
    await tester.pumpWidget(
      MaterialApp(
        home: SupportHomeScreen(
          workQueue: true,
          repository: repository,
          currentUserId: 'staff',
        ),
      ),
    );
    await tester.pumpAndSettle();
    final initialReads = repository.queueReads;
    repository.changes
      ..add(null)
      ..add(null)
      ..add(null);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 250));
    await tester.pumpAndSettle();
    expect(repository.queueReads, initialReads + 1);

    repository.changes.addError(StateError('offline'));
    await tester.pumpAndSettle();
    expect(find.text('Gián đoạn đồng bộ'), findsOneWidget);
    expect(find.text(repository.ticket.subject), findsOneWidget);
    await tester.tap(find.text('Thử lại'));
    await tester.runAsync(() => Future<void>.delayed(Duration.zero));
    await tester.pumpAndSettle();
    expect(find.text('Gián đoạn đồng bộ'), findsNothing);
    expect(find.text(repository.ticket.subject), findsOneWidget);
  });

  testWidgets('accept next opens the assigned case with a lookup pane', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1440, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final repository = _QueueRepository();
    addTearDown(repository.changes.close);
    await tester.pumpWidget(
      MaterialApp(
        home: SupportHomeScreen(
          workQueue: true,
          repository: repository,
          currentUserId: 'staff',
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('support-accept-next-ticket')));
    await tester.pumpAndSettle();
    expect(repository.acceptCalls, 1);
    final lookup = find.byKey(const Key('support-work-lookup-panel'));
    final field = find.byKey(const Key('support-case-message-field'));
    expect(lookup.hitTestable(), findsOneWidget);
    expect(field.hitTestable(), findsOneWidget);
    expect(
      tester.getTopLeft(lookup).dx,
      lessThan(tester.getTopLeft(field).dx),
    );
  });

  testWidgets(
    'work queue keeps chat open through acceptance, waiting and reply',
    (tester) async {
      tester.view.physicalSize = const Size(1440, 900);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final repository = _Repository();
      addTearDown(repository.changes.close);

      await tester.pumpWidget(
        MaterialApp(
          home: SupportHomeScreen(
            workQueue: true,
            repository: repository,
            currentUserId: 'staff',
          ),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text(repository.ticket.subject));
      await tester.pumpAndSettle();
      final scope = find.byKey(const Key('support-work-scope'));
      await tester.tap(find.byKey(const Key('work-primary-accept')));
      await tester.pumpAndSettle();
      final mine = find.byKey(const Key('support-queue-mine'));
      await tester.tap(scope);
      await tester.pumpAndSettle();
      await tester.tap(mine);
      await tester.pumpAndSettle();

      final field = find.byKey(const Key('support-case-message-field'));
      final wait = find.byKey(const Key('support-ticket-wait-action'));
      expect(wait, findsNothing);
      await tester.enterText(field, 'Bạn gửi giúp mình mã vận đơn.');
      await tester.tap(find.byKey(const Key('send-support-case-message')));
      await tester.pumpAndSettle();
      expect(wait.hitTestable(), findsOneWidget);
      await tester.tap(wait);
      await tester.pumpAndSettle();
      expect(repository.ticket.status, SupportTicketStatus.waitingCustomer);
      await tester.tap(scope);
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('support-queue-waiting')));
      await tester.pumpAndSettle();
      expect(find.text('Chờ người gửi'), findsWidgets);

      await tester.enterText(field, 'Bản nháp đang soạn');
      repository.replyAsRequester();
      await tester.pumpAndSettle();
      expect(find.text('Bản nháp đang soạn'), findsOneWidget);
      expect(find.text('Tiếp tục xử lý'), findsNothing);
      await tester.tap(scope);
      await tester.pumpAndSettle();
      await tester.tap(mine);
      await tester.pumpAndSettle();
      expect(find.text(repository.ticket.subject), findsNWidgets(2));
      expect(tester.takeException(), isNull);

      tester.view.physicalSize = const Size(540, 640);
      await tester.pumpAndSettle();
      expect(find.text('Bản nháp đang soạn'), findsOneWidget);
      await tester.tap(find.text('Về danh sách công việc'));
      await tester.pumpAndSettle();
      expect(find.text(repository.ticket.subject), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('quick reply keeps draft when claim succeeds but send fails', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1440, 660);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final repository = _Repository()..failSend = true;
    addTearDown(repository.changes.close);
    await tester.pumpWidget(
      MaterialApp(
        home: SupportHomeScreen(
          workQueue: true,
          repository: repository,
          currentUserId: 'staff',
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text(repository.ticket.subject));
    await tester.pumpAndSettle();

    final field = find.byKey(const Key('support-case-message-field'));
    final send = find.byKey(const Key('send-support-case-message'));
    final title = find.byKey(const Key('support-work-case-title'));
    final details = find.byKey(const Key('support-work-case-context'));
    final lookup = find.byKey(const Key('support-work-lookup-panel'));
    const draft = 'Mình đang kiểm tra tình trạng đơn.';
    expect(title.hitTestable(), findsOneWidget);
    expect(send.hitTestable(), findsOneWidget);
    expect(lookup, findsOneWidget);
    expect(find.text('Nhận và gửi'), findsOneWidget);
    await tester.enterText(field, draft);
    await tester.tap(details);
    await tester.pumpAndSettle();
    expect(lookup, findsNothing);
    await tester.tap(details);
    await tester.pumpAndSettle();
    expect(lookup, findsOneWidget);
    expect(tester.widget<TextField>(field).controller!.text, draft);
    await tester.tap(send);
    await tester.pumpAndSettle();
    expect(repository.acceptCalls, 1);
    expect(repository.ticket.assignedTo, 'staff');
    expect(find.text(draft), findsOneWidget);
    expect(find.text('Nhận và gửi'), findsNothing);

    repository.failSend = false;
    await tester.tap(send);
    await tester.pumpAndSettle();
    expect(repository.acceptCalls, 1);
    expect(repository.replies, [draft]);
    expect(tester.widget<TextField>(field).controller!.text, isEmpty);
  });

  testWidgets('quick reply never sends if another employee claims first', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1440, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final repository = _Repository()..claimConflict = true;
    addTearDown(repository.changes.close);
    await tester.pumpWidget(
      MaterialApp(
        home: SupportHomeScreen(
          workQueue: true,
          repository: repository,
          currentUserId: 'staff',
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text(repository.ticket.subject));
    await tester.pumpAndSettle();
    final field = find.byKey(const Key('support-case-message-field'));
    await tester.enterText(field, 'Mình đang kiểm tra.');
    await tester.tap(find.byKey(const Key('send-support-case-message')));
    await tester.pumpAndSettle();
    expect(repository.ticket.assignedTo, 'other');
    expect(repository.replies, isEmpty);
    expect(find.byType(SupportTicketDetailDialog), findsOneWidget);
    expect(field, findsNothing);
  });

  testWidgets('short viewport keeps chat usable at enlarged text scale', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(540, 640);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final repository = _Repository()
      ..update(SupportTicketStatus.inProgress, owner: 'staff');
    addTearDown(repository.changes.close);
    await tester.pumpWidget(
      MaterialApp(
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(
            context,
          ).copyWith(textScaler: const TextScaler.linear(1.6)),
          child: child!,
        ),
        home: Scaffold(
          body: SupportTicketDetailDialog(
            ticket: repository.ticket,
            currentUserId: 'staff',
            isAdmin: false,
            repository: repository,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('support-case-message-field')), findsOneWidget);
  });

  testWidgets('a resolved case remains available for read-only lookup', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1200, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final repository = _Repository();
    addTearDown(repository.changes.close);
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SupportTicketDetailDialog(
            ticket: repository.ticket,
            currentUserId: 'staff',
            isAdmin: false,
            repository: repository,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('accept-support-ticket')));
    await tester.pumpAndSettle();
    expect(find.byType(SupportTicketDetailDialog), findsOneWidget);
    expect(find.byKey(const Key('support-case-message-field')), findsOneWidget);
    await tester.tap(find.byKey(const Key('finish-support-ticket')));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const Key('support-resolution-field')),
      'Đã xác minh và hỗ trợ xong.',
    );
    await tester.tap(find.text('Xác nhận'));
    await tester.pumpAndSettle();
    expect(repository.ticket.status, SupportTicketStatus.resolved);
    expect(find.byType(SupportTicketDetailDialog), findsOneWidget);
    expect(find.byKey(const Key('support-case-message-field')), findsNothing);
    expect(find.text('Mở lại'), findsNothing);
    expect(find.byKey(const Key('finish-support-ticket')), findsNothing);
    expect(find.text('Đã xác minh và hỗ trợ xong.'), findsOneWidget);
  });

  testWidgets('remote ownership change disables reply without losing case', (
    tester,
  ) async {
    final repository = _Repository()
      ..update(SupportTicketStatus.inProgress, owner: 'staff');
    addTearDown(repository.changes.close);
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SupportTicketDetailDialog(
            ticket: repository.ticket,
            currentUserId: 'staff',
            isAdmin: false,
            repository: repository,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    repository.update(SupportTicketStatus.inProgress, owner: 'other');
    repository.changes.add(null);
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('support-case-message-field')), findsNothing);
    expect(find.byType(SupportTicketDetailDialog), findsOneWidget);
  });

  testWidgets('work queue stays layout-clean across 1440px, 1024px and 390px', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final repository = _Repository()
      ..update(SupportTicketStatus.inProgress, owner: 'staff');
    addTearDown(repository.changes.close);

    // 1440px: 3 cột song song (danh sách | chat | tra cứu)
    tester.view.physicalSize = const Size(1440, 900);
    await tester.pumpWidget(
      MaterialApp(
        home: SupportHomeScreen(
          workQueue: true,
          digitalTwin: true,
          repository: repository,
          currentUserId: 'staff',
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('support-work-scope')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('support-queue-mine')));
    await tester.pumpAndSettle();
    await tester.tap(find.text(repository.ticket.subject));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('support-work-lookup-panel')), findsOneWidget);
    expect(find.byKey(const Key('support-case-message-field')), findsOneWidget);
    expect(tester.takeException(), isNull);

    // 1024px: cột tra cứu chuyển thành lớp phủ khi bấm mở
    tester.view.physicalSize = const Size(1024, 768);
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('support-work-lookup-panel')), findsNothing);
    await tester.tap(find.byKey(const Key('support-work-case-context')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('support-work-lookup-panel')), findsOneWidget);
    expect(tester.takeException(), isNull);

    // 390px: chỉ còn khung chat (ẩn danh sách)
    tester.view.physicalSize = const Size(390, 844);
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('compact-work-detail')), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('filters work queue by category and requester role', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1440, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    final orderTicket = SupportTicket(
      id: 'ticket-order',
      requesterId: 'cust-1',
      requesterRole: 'customer',
      orderId: 'order-1',
      trackingCode: 'GH-001',
      subject: 'Hỏi giờ giao hàng',
      message: 'Khi nào giao?',
      status: SupportTicketStatus.open,
      priority: SupportTicketPriority.normal,
      createdAt: DateTime(2026),
      updatedAt: DateTime(2026),
    );
    final appealTicket = SupportTicket(
      id: 'ticket-appeal',
      requesterId: 'drv-1',
      requesterRole: 'driver',
      orderId: 'order-2',
      trackingCode: 'GH-002',
      subject: 'Kháng cáo truy thu hàng hóa',
      message: 'Tôi đã giao đủ hàng.',
      status: SupportTicketStatus.open,
      priority: SupportTicketPriority.high,
      createdAt: DateTime(2026),
      updatedAt: DateTime(2026),
    );
    final generalTicket = SupportTicket(
      id: 'ticket-general',
      requesterId: 'cust-2',
      requesterRole: 'customer',
      subject: 'Hỏi cách xuất hóa đơn',
      message: 'Hướng dẫn giúp mình.',
      status: SupportTicketStatus.open,
      priority: SupportTicketPriority.normal,
      createdAt: DateTime(2026),
      updatedAt: DateTime(2026),
    );
    final repository = _MultiTicketRepository([
      orderTicket,
      appealTicket,
      generalTicket,
    ]);

    await tester.pumpWidget(
      MaterialApp(
        home: SupportHomeScreen(
          workQueue: true,
          repository: repository,
          currentUserId: 'staff',
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Hỏi giờ giao hàng'), findsOneWidget);
    expect(find.text('Kháng cáo truy thu hàng hóa'), findsOneWidget);
    expect(find.text('Hỏi cách xuất hóa đơn'), findsOneWidget);

    // Thanh danh mục hiển thị trực tiếp bên trên, không cần mở dropdown
    expect(find.byKey(const Key('support-work-category-bar')), findsOneWidget);
    await tester.tap(find.byKey(const Key('support-work-category-appeal')));
    await tester.pumpAndSettle();
    expect(find.text('Kháng cáo truy thu hàng hóa'), findsOneWidget);
    expect(find.text('Hỏi giờ giao hàng'), findsNothing);
    expect(find.text('Hỏi cách xuất hóa đơn'), findsNothing);

    // Lọc trực tiếp sang Hỗ trợ chung
    await tester.tap(find.byKey(const Key('support-work-category-general')));
    await tester.pumpAndSettle();
    expect(find.text('Hỏi cách xuất hóa đơn'), findsOneWidget);
    expect(find.text('Hỏi giờ giao hàng'), findsNothing);
    expect(find.text('Kháng cáo truy thu hàng hóa'), findsNothing);

    // Về tất cả danh mục và lọc theo Từ tài xế trong Lọc thêm
    await tester.tap(find.byKey(const Key('support-work-category-all')));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Lọc thêm'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Từ tài xế · 1'));
    await tester.pumpAndSettle();
    expect(find.text('Kháng cáo truy thu hàng hóa'), findsOneWidget);
    expect(find.text('Hỏi giờ giao hàng'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('driver appeal ticket surfaces prominent Xử lý kháng cáo card in center workbench', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1440, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    final appealTicket = SupportTicket(
      id: 'ticket-driver-appeal',
      requesterId: 'drv-1',
      requesterRole: 'driver',
      requesterName: 'dat m',
      orderId: 'order-appeal-1',
      trackingCode: 'GH-10644',
      subject: 'Kháng cáo truy thu hàng hóa',
      message: 'Ảnh minh chứng kháng cáo',
      status: SupportTicketStatus.inProgress,
      assignedTo: 'staff',
      priority: SupportTicketPriority.high,
      createdAt: DateTime(2026),
      updatedAt: DateTime(2026),
    );
    final repository = _AppealTicketRepository([appealTicket]);

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SupportTicketDetailDialog(
            ticket: appealTicket,
            currentUserId: 'staff',
            isAdmin: false,
            repository: repository,
            embedded: true,
            workQueue: true,
            defaultShowContext: true,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    // Thẻ hành động Kháng cáo hiện trực tiếp ngay trong bàn xử lý trung tâm
    expect(find.byKey(const Key('goods-recovery-action-card')), findsOneWidget);
    expect(find.text('Hồ sơ kháng cáo truy thu'), findsOneWidget);
    expect(find.text('Xử lý kháng cáo'), findsOneWidget);

    // Bàn xử lý nằm bên trái/giữa, khung chat thu gọn nằm bên phải
    final lookupRect = tester.getRect(
      find.byKey(const Key('support-work-lookup-panel')),
    );
    final chatRect = tester.getRect(find.byKey(const ValueKey('work-chat-slot')));
    expect(lookupRect.left, lessThan(chatRect.left));
    expect(chatRect.width, lessThanOrEqualTo(410));
    expect(tester.takeException(), isNull);
  });
}

class _MultiTicketRepository extends _Repository {
  _MultiTicketRepository(this.items);

  final List<SupportTicket> items;

  @override
  Future<List<SupportTicket>> fetchTickets() async => items;

  @override
  Future<SupportTicket> fetchTicket(String id) async =>
      items.firstWhere((item) => item.id == id);
}

class _AppealTicketRepository extends _MultiTicketRepository
    implements SupportOrderContextRepository {
  _AppealTicketRepository(super.items);

  @override
  Future<SupportOrderContextData> fetch(String orderId) async =>
      SupportOrderContextData(
        order: RiskOrderSummary(
          id: orderId,
          trackingCode: 'GH-10644',
          status: 'delivered',
          pickupAddress: 'Điểm lấy',
          deliveryAddress: 'Điểm giao',
        ),
      );
}

class _MissingDeliveryOrderContext implements SupportOrderContextRepository {
  String? requestedOrderId;

  @override
  Future<SupportOrderContextData> fetch(String orderId) async {
    requestedOrderId = orderId;
    return SupportOrderContextData(
      order: RiskOrderSummary(
        id: orderId,
        trackingCode: 'GH-TEST',
        status: 'delivered',
        pickupAddress: 'Điểm lấy',
        deliveryAddress: 'Điểm giao',
      ),
    );
  }
}

class _Repository
    implements
        SupportTicketRepository,
        SupportTicketCommandRepository,
        SupportTicketConversationRepository,
        SupportTicketDetailRepository,
        SupportTicketChangesRepository {
  final changes = StreamController<void>.broadcast();
  final replies = <String>[];
  int queueReads = 0;
  int acceptCalls = 0;
  bool failSend = false;
  bool claimConflict = false;
  SupportTicket ticket = SupportTicket(
    id: 'ticket',
    requesterId: 'customer',
    subject: 'Hỗ trợ giao hàng',
    message: 'Tôi cần hỗ trợ.',
    status: SupportTicketStatus.open,
    priority: SupportTicketPriority.normal,
    createdAt: DateTime(2026),
    updatedAt: DateTime(2026),
  );
  void update(SupportTicketStatus status, {String? owner, String? resolution}) {
    ticket = SupportTicket.fromJson({
      ...ticket.toJson(),
      'status': status.databaseValue,
      'assigned_to': owner ?? ticket.assignedTo,
      'resolution': resolution ?? ticket.resolution,
    });
  }

  void replyAsRequester() {
    ticket = SupportTicket.fromJson({
      ...ticket.toJson(),
      'status': SupportTicketStatus.inProgress.databaseValue,
      'last_message_role': 'customer',
    });
    changes.add(null);
  }

  @override
  Future<SupportTicket> fetchTicket(String id) async => ticket;
  @override
  Stream<void> watchTicket(String id) => changes.stream;
  @override
  Stream<void> watchTicketChanges() => changes.stream;
  @override
  Future<List<SupportTicket>> fetchTickets() async {
    queueReads++;
    return [ticket];
  }

  @override
  Future<void> acceptTicket(String id) async {
    acceptCalls++;
    if (claimConflict) {
      update(SupportTicketStatus.inProgress, owner: 'other');
      throw StateError('Claim conflict');
    }
    update(SupportTicketStatus.inProgress, owner: 'staff');
  }

  @override
  Future<void> takeOverTicket(String id) async {}
  @override
  Future<void> transitionTicket(
    String id,
    SupportTicketStatus status, {
    String? resolution,
  }) async => update(status, resolution: resolution);
  @override
  Future<void> updateStatus(String id, SupportTicketStatus status) async =>
      update(status);
  @override
  Future<void> createTicket(SupportTicketDraft draft, String actorId) async {}
  @override
  Future<List<CaseMessage>> fetchMessages(String id) async => [];
  @override
  Stream<List<CaseMessage>> watchMessages(String id) => const Stream.empty();
  @override
  Future<void> postMessage(
    String id,
    String body, {
    required CaseMessageVisibility visibility,
  }) async {
    if (visibility != CaseMessageVisibility.public) return;
    if (failSend) throw StateError('Send failed');
    replies.add(body);
    ticket = SupportTicket.fromJson({
      ...ticket.toJson(),
      'first_response_at': DateTime(2026).toIso8601String(),
      'last_message_role': 'support',
    });
  }
}

class _ConversionRepository extends _Repository
    implements SupportTicketRiskRepository {
  @override
  Future<String> convertToRisk(
    String ticketId, {
    required String category,
    required String severity,
    required String title,
    required String description,
    String? component,
  }) async => 'incident';
}

class _QueueRepository extends _Repository
    implements SupportTicketQueueRepository {
  @override
  Future<String?> acceptNextTicket() async {
    await acceptTicket(ticket.id);
    return ticket.id;
  }
}

class _MonitoringMixRepository extends _Repository {
  _MonitoringMixRepository() {
    ticket = SupportTicket.fromJson({
      'id': 'work-order-1',
      'order_id': 'order-0',
      'tracking_code': 'GH-9000',
      'requester_id': 'customer-0',
      'subject': 'Khách hỏi tiến độ giao hàng',
      'message': 'Đơn của tôi đang ở đâu?',
      'status': 'open',
      'priority': 'high',
      'response_due_at': DateTime(2020).toIso8601String(),
      'created_at': DateTime(2026, 11, 20).toIso8601String(),
      'updated_at': DateTime(2026, 11, 20).toIso8601String(),
    });
  }

  final _monitorHuman = SupportTicket.fromJson({
    'id': 'monitor-human',
    'order_id': 'order-1',
    'tracking_code': 'GH-9001',
    'requester_id': 'customer-1',
    'subject': 'Giám sát: mất GPS khi đang giữ hàng',
    'message': 'Cần CSKH xác minh tài xế đang giữ hàng.',
    'status': 'open',
    'priority': 'high',
    'response_due_at': DateTime(2020).toIso8601String(),
    'created_at': DateTime(2026, 11, 20).toIso8601String(),
    'updated_at': DateTime(2026, 11, 20).toIso8601String(),
  });

  final _autoNotice = SupportTicket.fromJson({
    'id': 'monitor-auto',
    'order_id': 'order-2',
    'tracking_code': 'GH-9002',
    'requester_id': 'customer-2',
    'subject': 'Giám sát: thu hồi phân công',
    'message':
        'Tài xế chưa xuất phát sau 10 phút.\n'
        'Chưa nhận hàng. Hệ thống thu hồi phân công và tìm tài xế thay thế. '
        'Không tính là lượt từ chối.',
    'last_message_body':
        'Tài xế chưa xuất phát sau 10 phút.\n'
        'Chưa nhận hàng. Hệ thống thu hồi phân công và tìm tài xế thay thế. '
        'Không tính là lượt từ chối.',
    'status': 'open',
    'last_message_role': 'system',
    'created_at': DateTime(2026, 11, 20).toIso8601String(),
    'updated_at': DateTime(2026, 11, 20).toIso8601String(),
  });

  @override
  Future<List<SupportTicket>> fetchTickets() async {
    queueReads++;
    return [ticket, _monitorHuman, _autoNotice];
  }
}
