import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:giaohang_mobile/core/mobile_app_role.dart';
import 'package:giaohang_mobile/features/assistant/assistant_strings.dart';
import 'package:giaohang_mobile/features/assistant/data/assistant_service.dart';
import 'package:giaohang_mobile/features/assistant/models/assistant_models.dart';
import 'package:giaohang_mobile/features/assistant/screens/assistant_chat_screen.dart';
import 'package:giaohang_mobile/features/help_center/screens/help_center_screen.dart';

void main() {
  testWidgets('customer quick prompt renders order card and supports handoff', (
    tester,
  ) async {
    String? handedOffTicketId;
    String? handedOffSummary;
    final service = AssistantService(
      invoker: (body) async {
        if (body['action'] == 'handoff') {
          return {
            'ticket_id': 'ticket-ai-1',
            'subject': 'Yêu cầu hỗ trợ từ Trợ lý AI',
          };
        }
        return {
          'answer': 'Đơn GH-1001 đang trên đường giao đến người nhận.',
          'cards': [
            {
              'type': 'order',
              'title': 'Đơn GH-1001',
              'badge': 'Đang giao hàng',
              'badgeTone': 'info',
              'orderId': '11111111-1111-1111-1111-111111111111',
              'trackingCode': 'GH-1001',
              'rows': [
                {'label': 'Điểm lấy', 'value': '12 Nguyễn Huệ'},
                {'label': 'Điểm giao', 'value': '45 Lê Lợi'},
                {'label': 'Phí giao', 'value': '25.000 đ'},
              ],
            },
          ],
          'tools_used': ['get_order_status'],
          'needs_support': false,
          'provider': 'gemini',
        };
      },
    );

    await tester.pumpWidget(
      MaterialApp(
        home: AssistantChatScreen(
          role: MobileAppRole.customer,
          service: service,
          onOpenSupport: (summary, {ticketId}) {
            handedOffSummary = summary;
            handedOffTicketId = ticketId;
          },
        ),
      ),
    );

    expect(find.text(AssistantStrings.customerPrompts.first), findsOneWidget);
    await tester.tap(find.text(AssistantStrings.customerPrompts.first));
    await tester.pumpAndSettle();

    expect(find.text('Đơn GH-1001'), findsOneWidget);
    expect(find.text('Đang giao hàng'), findsOneWidget);
    expect(find.text('25.000 đ'), findsOneWidget);
    expect(find.byKey(const Key('assistant-quick-chip-bar')), findsOneWidget);
    expect(find.text(AssistantStrings.customerPrompts[1]), findsOneWidget);

    await tester.tap(find.text(AssistantStrings.handoffButton));
    await tester.pumpAndSettle();

    expect(handedOffTicketId, 'ticket-ai-1');
    expect(handedOffSummary, contains(AssistantStrings.customerPrompts.first));
  });

  testWidgets(
    'driver error state allows retry and fits narrow 320x568 viewport',
    (tester) async {
      tester.view.physicalSize = const Size(320, 568);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);

      var attempts = 0;
      final service = AssistantService(
        invoker: (body) async {
          attempts++;
          if (attempts == 1) {
            throw const AssistantServiceException('ASSISTANT_UNAVAILABLE');
          }
          return {
            'answer': 'Bạn đang bị tạm khóa nhận đơn mới còn 12 phút.',
            'cards': [
              {
                'type': 'lock',
                'title': 'Trạng thái nhận đơn',
                'badge': 'Đang tạm khóa',
                'badgeTone': 'warning',
                'rows': [
                  {'label': 'Còn lại', 'value': 'Khoảng 12 phút'},
                ],
              },
            ],
            'tools_used': ['get_driver_acceptance_lock'],
            'needs_support': false,
            'provider': 'fallback',
          };
        },
      );

      await tester.pumpWidget(
        MaterialApp(
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(
              context,
            ).copyWith(textScaler: const TextScaler.linear(1.4)),
            child: child!,
          ),
          home: AssistantChatScreen(
            role: MobileAppRole.driver,
            service: service,
          ),
        ),
      );

      await tester.enterText(
        find.byKey(const Key('assistant-input')),
        'Vì sao tôi bị khóa nhận đơn?',
      );
      await tester.pump();
      await tester.tap(find.byKey(const Key('assistant-send')));
      await tester.pumpAndSettle();

      expect(find.text(AssistantStrings.unavailable), findsOneWidget);
      expect(find.text(AssistantStrings.retry), findsOneWidget);

      await tester.tap(find.text(AssistantStrings.retry));
      await tester.pumpAndSettle();

      expect(find.text('Trạng thái nhận đơn'), findsOneWidget);
      expect(find.text('Đang tạm khóa'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('trip assistant uses the same order for chat and handoff', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(320, 640);
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    const order = AssistantSupportOrder(
      id: '11111111-1111-1111-1111-111111111111',
      trackingCode: 'GH-1001',
      statusLabel: '',
      pickupAddress: '',
      deliveryAddress: '',
    );
    final bodies = <Map<String, dynamic>>[];
    String? handedOffTicket;
    final service = AssistantService(
      invoker: (body) async {
        bodies.add(body);
        return switch (body['action']) {
          'chat' => {
            'answer': 'Kiểm tra lại điểm giao trước khi tiếp tục.',
            'issue_type': 'address_issue',
          },
          'handoff' => {'ticket_id': 'ticket-1'},
          _ => throw StateError('Unexpected assistant action'),
        };
      },
    );
    await tester.pumpWidget(
      MaterialApp(
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(
            context,
          ).copyWith(textScaler: const TextScaler.linear(1.6)),
          child: child!,
        ),
        home: AssistantChatScreen(
          role: MobileAppRole.driver,
          lockedSupportOrder: order,
          service: service,
          onOpenSupport: (_, {ticketId}) => handedOffTicket = ticketId,
        ),
      ),
    );

    expect(bodies, isEmpty);
    expect(find.text('Hỗ trợ đơn GH-1001'), findsOneWidget);
    expect(find.text(AssistantStrings.orderSupportChange), findsNothing);
    expect(
      find.byKey(const Key('assistant-clear-support-order')),
      findsNothing,
    );

    final prompt = find.text(AssistantStrings.currentOrderPrompts[1]);
    await tester.scrollUntilVisible(
      prompt,
      100,
      scrollable: find.descendant(
        of: find.byType(ListView),
        matching: find.byType(Scrollable),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(prompt);
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('assistant-order-handoff')));
    await tester.pumpAndSettle();

    expect(bodies.map((body) => body['action']), ['chat', 'handoff']);
    expect(bodies.map((body) => body['order_id']), [order.id, order.id]);
    expect(bodies.last['issue_type'], 'address_issue');
    expect(handedOffTicket, 'ticket-1');
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'order support flow: pick order, choose issue, packaged handoff',
    (tester) async {
      final bodies = <Map<String, dynamic>>[];
      String? handedOffId;
      final service = AssistantService(
        invoker: (body) async {
          bodies.add(body);
          switch (body['action']) {
            case 'list_active_orders':
              return {
                'orders': [
                  {
                    'id': '11111111-1111-1111-1111-111111111111',
                    'tracking_code': 'GH-1001',
                    'status_label': 'Đang giao hàng',
                    'pickup_address': '12 Nguyễn Huệ',
                    'delivery_address': '45 Lê Lợi',
                  },
                ],
                'issue_options': [
                  {
                    'id': 'receiver_refused',
                    'label': 'Người nhận từ chối nhận hàng',
                  },
                ],
              };
            case 'handoff':
              return {'ticket_id': 'ticket-9', 'subject': '[AI] x'};
            default:
              return {
                'answer': 'Đơn GH-1001 - hướng dẫn xử lý.',
                'cards': const [],
                'tools_used': const ['order_playbook'],
                'needs_support': true,
                'provider': 'playbook',
                'issue_type': 'receiver_refused',
                'issue_label': 'Người nhận từ chối nhận hàng',
              };
          }
        },
      );

      await tester.pumpWidget(
        MaterialApp(
          home: AssistantChatScreen(
            role: MobileAppRole.driver,
            service: service,
            onOpenSupport: (summary, {ticketId}) => handedOffId = ticketId,
          ),
        ),
      );

      final promptFinder = find.text(AssistantStrings.orderSupportPrompt);
      await tester.ensureVisible(promptFinder);
      await tester.pumpAndSettle();
      await tester.tap(promptFinder);
      await tester.pumpAndSettle();
      expect(bodies.map((b) => b['action']), contains('list_active_orders'));
      await tester.tap(find.byKey(const Key('assistant-order-GH-1001')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('assistant-support-order')), findsOneWidget);

      await tester.tap(find.text('Người nhận từ chối nhận hàng'));
      await tester.pumpAndSettle();

      final chat = bodies.firstWhere((b) => b['action'] == 'chat');
      expect(chat['order_id'], '11111111-1111-1111-1111-111111111111');
      expect(chat['issue_type'], 'receiver_refused');

      await tester.tap(find.byKey(const ValueKey('assistant-handoff-primary')));
      await tester.pumpAndSettle();

      final handoff = bodies.firstWhere((b) => b['action'] == 'handoff');
      expect(handoff['order_id'], '11111111-1111-1111-1111-111111111111');
      expect(handoff['issue_type'], 'receiver_refused');
      expect(handedOffId, 'ticket-9');
    },
  );

  testWidgets(
    'pinned picking_up order merges banner, filters chips, bypasses order_id on quick chip, and can exit',
    (tester) async {
      final bodies = <Map<String, dynamic>>[];
      final service = AssistantService(
        invoker: (body) async {
          bodies.add(body);
          if (body['action'] == 'list_active_orders') {
            return {
              'orders': [
                {
                  'id': '22222222-2222-2222-2222-222222222222',
                  'tracking_code': 'GH-10655',
                  'status': 'picking_up',
                  'status_label': 'Đang lấy hàng',
                  'pickup_address': 'Kho 2',
                  'delivery_address': 'Điểm giao mẫu',
                  'issue_options': [
                    {
                      'id': 'driver_delay',
                      'label': 'Tôi bị chậm / gặp sự cố trên đường',
                    },
                    {'id': 'address_issue', 'label': 'Sai hoặc thiếu địa chỉ'},
                  ],
                },
              ],
              'issue_options': [
                {
                  'id': 'receiver_refused',
                  'label': 'Người nhận từ chối nhận hàng',
                },
              ],
            };
          }
          return {
            'answer': 'Tài khoản của bạn hiện không bị khóa nhận đơn mới.',
            'cards': const [],
            'tools_used': const ['get_driver_acceptance_lock'],
            'needs_support': false,
            'provider': 'fallback',
          };
        },
      );

      await tester.pumpWidget(
        MaterialApp(
          home: AssistantChatScreen(
            role: MobileAppRole.driver,
            screenContext: 'driver_home',
            service: service,
          ),
        ),
      );

      expect(find.byKey(const Key('assistant-screen-context')), findsOneWidget);

      final promptFinder = find.text(AssistantStrings.orderSupportPrompt);
      await tester.ensureVisible(promptFinder);
      await tester.pumpAndSettle();
      await tester.tap(promptFinder);
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('assistant-order-GH-10655')));
      await tester.pumpAndSettle();

      // Merged single banner: screen-context hidden, support-order shows status.
      expect(find.byKey(const Key('assistant-screen-context')), findsNothing);
      expect(find.text('Hỗ trợ đơn GH-10655 · Đang lấy hàng'), findsOneWidget);
      // Uses status-filtered options (no receiver_refused on picking_up).
      expect(find.text('Tôi bị chậm / gặp sự cố trên đường'), findsOneWidget);
      expect(find.text('Người nhận từ chối nhận hàng'), findsNothing);

      // Tapping a general quick chip does NOT send order_id.
      await tester.tap(find.text('Vì sao tôi bị khóa nhận đơn?'));
      await tester.pumpAndSettle();
      final lockChat = bodies.lastWhere((b) => b['action'] == 'chat');
      expect(lockChat.containsKey('order_id'), isFalse);

      // Tapping X exits order support mode and restores screen context banner.
      await tester.tap(find.byKey(const Key('assistant-clear-support-order')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('assistant-support-order')), findsNothing);
      expect(find.byKey(const Key('assistant-screen-context')), findsOneWidget);
    },
  );

  testWidgets('HelpCenterScreen opens AI assistant for both roles', (
    tester,
  ) async {
    for (final role in MobileAppRole.values) {
      await tester.pumpWidget(
        MaterialApp(
          home: HelpCenterScreen(role: role, onChat: () {}),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('help-center-ai-assistant')), findsOneWidget);
    }
  });

  testWidgets(
    'screenContext displays banner, prioritizes chip, and forwards payload',
    (tester) async {
      String? sentContext;
      final service = AssistantService(
        invoker: (body) async {
          sentContext = body['screen_context']?.toString();
          return {
            'answer': 'Đơn GH-9999 đang lấy hàng.',
            'cards': const [],
            'tools_used': const ['get_order_status'],
            'needs_support': false,
            'provider': 'gemini',
          };
        },
      );

      await tester.pumpWidget(
        MaterialApp(
          home: AssistantChatScreen(
            role: MobileAppRole.customer,
            screenContext: 'tracking:GH-9999',
            service: service,
          ),
        ),
      );

      expect(find.byKey(const Key('assistant-screen-context')), findsOneWidget);
      expect(find.text('Ngữ cảnh: Theo dõi đơn GH-9999'), findsOneWidget);
      expect(find.text('Đơn GH-9999 đang ở đâu?'), findsOneWidget);

      await tester.tap(find.text('Đơn GH-9999 đang ở đâu?'));
      await tester.pumpAndSettle();

      expect(sentContext, 'tracking:GH-9999');
    },
  );
}
