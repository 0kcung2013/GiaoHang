import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:giaohang_mobile/core/models/notification_model.dart';
import 'package:giaohang_mobile/core/models/order_model.dart';
import 'package:giaohang_mobile/core/services/notification_service.dart';
import 'package:giaohang_mobile/features/driver/screens/navigation/widgets/driver_help_actions.dart';
import 'package:giaohang_mobile/features/notifications/controllers/support_chat_bubble_controller.dart';
import 'package:giaohang_mobile/features/notifications/widgets/in_app_notification_host.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  testWidgets(
    'Hides read CSKH history at launch and opens only the latest unread case',
    (tester) async {
      SharedPreferences.setMockInitialValues({
        SupportChatBubbleController.enabledPrefKey: true,
      });
      final stream = StreamController<NotificationModel>.broadcast();
      addTearDown(stream.close);
      final openedIds = <String?>[];
      final navKey = GlobalKey<NavigatorState>();

      await tester.pumpWidget(
        MaterialApp(
          navigatorKey: navKey,
          home: InAppNotificationHost(
            navigatorKey: navKey,
            incomingStream: stream.stream,
            initialUnreadMessages: [
              _message('old', ticketId: 'ticket-old', isRead: true),
            ],
            onOpenNotification: (ctx, notification) async {
              openedIds.add(
                notification.riskReportId ?? notification.supportTicketId,
              );
              await showModalBottomSheet<void>(
                context: ctx,
                builder: (_) => const SizedBox(
                  height: 260,
                  child: Center(child: Text('Khung trao đổi báo cáo')),
                ),
              );
              return true;
            },
            child: const Scaffold(body: Center(child: Text('Tab Đơn hàng'))),
          ),
        ),
      );

      expect(
        find.byKey(const Key('support-incoming-message-button')),
        findsNothing,
      );

      final bubble = find.byKey(const Key('support-incoming-message-button'));
      stream.add(
        NotificationModel(
          id: 'order-1',
          userId: 'driver-1',
          title: 'Đơn hàng mới gần bạn',
          body: 'Đơn GH-10614',
          type: NotificationTypes.orderUpdate,
          isRead: false,
          orderId: 'order-1',
          createdAt: DateTime(2026, 11, 30, 10, 46),
        ),
      );
      stream.add(_message('unlinked'));
      await tester.pumpAndSettle();
      expect(bubble, findsNothing);

      stream.add(_message('msg-1', ticketId: 'ticket-1', minute: 47));
      stream.add(_message('msg-2', reportId: 'report-1', minute: 48));
      stream.add(_message('msg-3', reportId: 'report-1', minute: 49));
      await tester.pumpAndSettle();

      expect(bubble, findsOneWidget);
      expect(find.text('3'), findsOneWidget);

      await tester.tap(bubble);
      await tester.pumpAndSettle();
      expect(find.text('Khung trao đổi báo cáo'), findsOneWidget);
      expect(openedIds, ['report-1']);
      expect(bubble, findsNothing);

      await tester.tapAt(const Offset(20, 20));
      await tester.pumpAndSettle();
      expect(find.text('Khung trao đổi báo cáo'), findsNothing);
      expect(bubble, findsOneWidget);
      expect(find.text('1'), findsOneWidget);

      await tester.tap(bubble);
      await tester.pumpAndSettle();
      expect(find.text('Khung trao đổi báo cáo'), findsOneWidget);
      expect(openedIds, ['report-1', 'ticket-1']);
      await tester.tapAt(const Offset(20, 20));
      await tester.pumpAndSettle();
      expect(bubble, findsNothing);
    },
  );

  testWidgets('Dragging the bubble away hides it until a new reply', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(375, 812);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    SharedPreferences.setMockInitialValues({
      SupportChatBubbleController.enabledPrefKey: true,
    });
    final stream = StreamController<NotificationModel>.broadcast();
    addTearDown(stream.close);

    final order = OrderModel(
      id: 'order-1',
      customerId: 'customer-1',
      driverId: 'driver-1',
      status: 'delivering',
      trackingCode: 'GH-10614',
      pickupAddress: 'Điểm lấy',
      pickupLat: 10.77,
      pickupLng: 106.70,
      deliveryAddress: 'Điểm giao',
      deliveryLat: 10.78,
      deliveryLng: 106.71,
      deliveryFee: 30000,
      serviceType: 'standard',
      paymentMethod: 'cash',
      createdAt: DateTime(2026, 11, 30),
      updatedAt: DateTime(2026, 11, 30),
    );

    await tester.pumpWidget(
      MaterialApp(
        home: InAppNotificationHost(
          incomingStream: stream.stream,
          child: Scaffold(
            body: Align(
              alignment: Alignment.topLeft,
              child: DriverHelpActions(order: order, collapsed: true),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    final bubble = find.byKey(const Key('support-incoming-message-button'));
    expect(bubble, findsNothing);

    final reply = _message('n1', reportId: 'report-99');
    stream.add(reply);
    await tester.pumpAndSettle();
    expect(bubble, findsOneWidget);
    final beforeDrag = tester.getTopLeft(bubble);

    // Drag circular icon to upper-left area and verify position is saved.
    await tester.drag(bubble, const Offset(-220, -260));
    await tester.pumpAndSettle();

    final afterDrag = tester.getTopLeft(bubble);
    expect(afterDrag.dx, lessThan(beforeDrag.dx - 150));
    expect(afterDrag.dy, lessThan(beforeDrag.dy - 150));

    final prefs = await SharedPreferences.getInstance();
    expect(
      prefs.getDouble(SupportChatBubbleController.dxPrefKey),
      closeTo(afterDrag.dx, 1.0),
    );
    expect(
      prefs.getDouble(SupportChatBubbleController.dyPrefKey),
      closeTo(afterDrag.dy, 1.0),
    );

    final currentCenter = tester.getCenter(bubble);
    final bottomHideZone = const Offset(187.5, 748);
    await tester.drag(bubble, bottomHideZone - currentCenter);
    await tester.pumpAndSettle();

    expect(bubble, findsNothing);
    final restoreTab = find.byKey(const Key('support-chat-bubble-restore-tab'));
    expect(restoreTab, findsNothing);
    expect(prefs.getBool(SupportChatBubbleController.enabledPrefKey), isFalse);

    await tester.tap(find.byKey(const Key('driver-help-menu-button')));
    await tester.pumpAndSettle();
    expect(find.text('Trao đổi với CSKH'), findsOneWidget);
    expect(find.byKey(const Key('driver-help-bubble-toggle')), findsNothing);
    expect(bubble, findsNothing);
    await tester.tapAt(const Offset(20, 20));
    await tester.pumpAndSettle();

    stream.add(reply);
    await tester.pumpAndSettle();
    expect(bubble, findsNothing);
    stream.add(_message('n2', reportId: 'report-99', minute: 51));
    await tester.pumpAndSettle();
    expect(bubble, findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'Restores unread replies at launch and keeps failed case opens retryable',
    (tester) async {
      final navKey = GlobalKey<NavigatorState>();
      final stream = StreamController<NotificationModel>.broadcast();
      addTearDown(stream.close);

      final router = GoRouter(
        navigatorKey: navKey,
        initialLocation: '/',
        routes: [GoRoute(path: '/', builder: (_, _) => const Scaffold())],
      );
      addTearDown(router.dispose);

      var opened = 0;
      await tester.pumpWidget(
        MaterialApp.router(
          routerConfig: router,
          builder: (context, child) => InAppNotificationHost(
            navigatorKey: navKey,
            incomingStream: stream.stream,
            initialUnreadMessages: [
              _message('initial', reportId: 'report-router'),
            ],
            onOpenNotification: (ctx, _) async {
              opened++;
              if (opened == 1) return false;
              await showModalBottomSheet<void>(
                context: ctx,
                builder: (_) => const SizedBox(
                  height: 180,
                  child: Center(child: Text('Chat trên router')),
                ),
              );
              return true;
            },
            child: child ?? const SizedBox.shrink(),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);

      final bubble = find.byKey(const Key('support-incoming-message-button'));
      expect(bubble, findsOneWidget);

      await tester.tap(bubble);
      await tester.pumpAndSettle();
      expect(opened, 1);
      expect(bubble, findsOneWidget);
      expect(find.text('Chat trên router'), findsNothing);

      await tester.tap(bubble);
      await tester.pumpAndSettle();
      expect(opened, 2);
      expect(find.text('Chat trên router'), findsOneWidget);

      stream.add(_message('pending', reportId: 'report-router', minute: 51));
      await tester.pumpAndSettle();
      expect(bubble, findsNothing);
      await tester.tapAt(const Offset(16, 16));
      await tester.pumpAndSettle();
      expect(bubble, findsOneWidget);

      stream.add(_message('pending', reportId: 'report-router', isRead: true));
      await tester.pumpAndSettle();
      expect(bubble, findsNothing);
      expect(tester.takeException(), isNull);
    },
  );
}

NotificationModel _message(
  String id, {
  String? reportId,
  String? ticketId,
  bool isRead = false,
  int minute = 50,
}) => NotificationModel(
  id: id,
  userId: 'driver-1',
  title: 'CSKH vừa phản hồi',
  body: 'Bạn kiểm tra lại nhé',
  type: ticketId == null
      ? NotificationTypes.riskReportMessage
      : NotificationTypes.supportTicketMessage,
  orderId: 'order-1',
  riskReportId: reportId,
  supportTicketId: ticketId,
  isRead: isRead,
  createdAt: DateTime(2026, 11, 30, 10, minute),
);
