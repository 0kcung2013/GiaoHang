import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:giaohang_mobile/core/mobile_app_role.dart';
import 'package:giaohang_mobile/features/assistant/assistant_strings.dart';
import 'package:giaohang_mobile/features/assistant/data/assistant_service.dart';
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
