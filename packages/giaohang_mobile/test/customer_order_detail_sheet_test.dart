import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'package:giaohang_design/giaohang_design.dart';
import 'package:giaohang_domain/giaohang_domain.dart';
import 'package:giaohang_mobile/core/models/order_model.dart';
import 'package:giaohang_mobile/core/models/order_status_log_model.dart';
import 'package:giaohang_mobile/core/models/driver_order_cancellation_event.dart';
import 'package:giaohang_mobile/core/providers/customer_providers.dart';
import 'package:giaohang_mobile/core/services/customer_order_command_service.dart';
import 'package:giaohang_mobile/core/services/customer_order_service.dart';
import 'package:giaohang_mobile/core/services/realtime_service.dart';
import 'package:giaohang_mobile/core/utils/customer_order_feedback_window.dart';
import 'package:giaohang_mobile/features/customer/screens/order/dialogs/order_detail_sheet.dart';
import 'package:giaohang_mobile/features/customer/screens/order/dialogs/order_detail_strings.dart';
import 'package:giaohang_mobile/features/customer/screens/order/order_helpers.dart';
import 'package:giaohang_mobile/features/customer/screens/order/dialogs/widgets/order_cancel_section.dart';
import 'package:giaohang_mobile/features/customer/screens/order/dialogs/widgets/order_detail_activity.dart';
import 'package:giaohang_mobile/features/customer/screens/order/dialogs/widgets/order_detail_header.dart';
import 'package:giaohang_mobile/features/customer/screens/order/dialogs/widgets/order_tracking_action.dart';
import 'package:giaohang_mobile/features/customer/screens/order/widgets/order_card_image.dart';
import 'package:giaohang_mobile/features/order_help/data/customer_support_ticket_repository.dart';
import 'package:giaohang_mobile/features/order_help/order_help_strings.dart';
import 'package:giaohang_mobile/features/reviews/review_strings.dart';
import 'package:giaohang_mobile/features/risk_reports/data/participant_risk_report_query_repository.dart';
import 'package:giaohang_mobile/features/risk_reports/models/participant_risk_report_summary.dart';

void main() {
  testWidgets('copies the real order code and restores the copy action', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(320, 568);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final clipboard =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    final copiedValues = <Object?>[];
    clipboard.setMockMethodCallHandler(SystemChannels.platform, (call) async {
      if (call.method == 'Clipboard.setData') copiedValues.add(call.arguments);
      return null;
    });
    addTearDown(
      () => clipboard.setMockMethodCallHandler(SystemChannels.platform, null),
    );

    Future<void> showOrder(String trackingCode) => tester.pumpWidget(
      MaterialApp(
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(
            context,
          ).copyWith(textScaler: const TextScaler.linear(1.6)),
          child: child!,
        ),
        home: Scaffold(
          body: OrderDetailSummaryCard(
            order: _order(
              status: 'delivered',
            ).copyWith(trackingCode: trackingCode),
            status: OrderStatusView.fromStatus('delivered'),
          ),
        ),
      ),
    );

    await showOrder(' GH-10644 ');
    final action = find.byTooltip(OrderDetailStrings.copyOrderCode);
    expect(tester.getSize(action).shortestSide, greaterThanOrEqualTo(48));
    await tester.tap(action);
    await tester.pump();
    expect(copiedValues, [
      {'text': 'GH-10644'},
    ]);
    expect(find.byTooltip(OrderDetailStrings.orderCodeCopied), findsOneWidget);
    expect(find.byIcon(Icons.check_rounded), findsOneWidget);
    await tester.pump(const Duration(seconds: 2));
    expect(action, findsOneWidget);

    await showOrder('');
    expect(action, findsNothing);
    expect(tester.takeException(), isNull);
  });

  test('cancellation errors map to actionable customer messages', () {
    expect(
      OrderDetailStrings.cancellationFailureMessage(
        Exception('ORDER_ALREADY_PICKED_UP'),
      ),
      OrderDetailStrings.cancelInProgressFailure,
    );
    expect(
      OrderDetailStrings.cancellationFailureMessage(
        Exception('CUSTOMER_ID_MISMATCH'),
      ),
      OrderDetailStrings.cancelOwnershipFailure,
    );
    expect(
      OrderDetailStrings.cancellationFailureMessage(Exception('PGRST202')),
      OrderDetailStrings.cancelBackendUnavailableFailure,
    );
    expect(
      OrderDetailStrings.cancellationFailureMessage(Exception('42501')),
      OrderDetailStrings.cancelSessionFailure,
    );
    expect(
      OrderDetailStrings.cancellationFailureMessage(Exception('23505')),
      contains('giao dịch hoàn tiền'),
    );
    expect(
      OrderDetailStrings.cancellationFailureMessage(
        Exception('PostgrestException(code: 40P01, message: deadlock)'),
      ),
      contains('40P01'),
    );
  });

  testWidgets('order detail sheet uses white orange layout and cargo image', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final order = _order();

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          orderItemsProvider.overrideWith((ref, orderId) async => const []),
          orderStatusLogsProvider.overrideWith(
            (ref, orderId) async => const [],
          ),
          orderDeliveryProofsProvider.overrideWith(
            (ref, orderId) async => const [],
          ),
          assignedDriverProvider.overrideWith((ref, orderId) async => null),
        ],
        child: MaterialApp(
          home: Scaffold(
            body: Builder(
              builder: (context) {
                return TextButton(
                  onPressed: () => showOrderDetailSheet(
                    context: context,
                    customerId: order.customerId,
                    order: order,
                    supportRepository: const _EmptySupportRepository(),
                    riskRepository: const _EmptyRiskRepository(),
                  ),
                  child: const Text('Mở chi tiết'),
                );
              },
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.text('Mở chi tiết'));
    await tester.pumpAndSettle();

    final sheet = tester.widget<Container>(find.byKey(orderDetailSheetKey));
    final sheetDecoration = sheet.decoration as BoxDecoration;
    expect(sheetDecoration.color, AppColors.bgLight);

    final summary = tester.widget<Container>(find.byKey(orderDetailSummaryKey));
    final summaryDecoration = summary.decoration as BoxDecoration;
    expect(summaryDecoration.color, AppColors.bgCard);
    expect(summaryDecoration.color, isNot(AppColors.primary));
    expect(summaryDecoration.color, isNot(AppColors.bgDark));

    expect(find.text('Chi tiết đơn hàng'), findsOneWidget);
    expect(find.byKey(orderTrackingActionKey), findsOneWidget);
    expect(find.text('GH-2026-001'), findsOneWidget);
    expect(find.text('Đang giao'), findsOneWidget);
    expect(find.text(order.deliveryAddress), findsOneWidget);
    expect(find.text('Bánh kem sinh nhật'), findsNothing);
    final details = find.text(OrderDetailStrings.detailsGroup);
    await tester.ensureVisible(details);
    await tester.tap(details);
    await tester.pumpAndSettle();
    expect(find.text('Bánh kem sinh nhật'), findsOneWidget);
    expect(find.text('ĐỒ ĂN'), findsOneWidget);
    expect(find.byKey(orderCardImagePlaceholderKey), findsOneWidget);

    await tester.dragUntilVisible(
      find.text(OrderDetailStrings.routeTitle),
      find.byType(ListView),
      const Offset(0, -300),
    );
    await tester.pumpAndSettle();
    expect(find.text(OrderDetailStrings.routeTitle), findsOneWidget);

    await tester.dragUntilVisible(
      find.text(OrderDetailStrings.paymentTitle),
      find.byType(ListView),
      const Offset(0, -400),
    );
    await tester.pumpAndSettle();
    expect(find.text(OrderDetailStrings.paymentTitle), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'delivered order shows current feedback actions and keeps expired case history',
    (tester) async {
      tester.view.physicalSize = const Size(320, 568);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final now = DateTime.now();
      final base = _order(status: 'delivered').copyWith(driverId: 'driver-1');
      final ticket = SupportTicket(
        id: 'ticket-1',
        requesterId: base.customerId,
        orderId: base.id,
        subject: 'Hồ sơ đã gửi',
        message: 'CSKH đang xử lý.',
        status: SupportTicketStatus.open,
        priority: SupportTicketPriority.normal,
        createdAt: now,
        updatedAt: now,
      );

      Future<void> showOrder(DateTime deliveredAt) async {
        final order = base.copyWith(actualDeliveredAt: deliveredAt);
        await tester.pumpWidget(
          ProviderScope(
            key: ValueKey(deliveredAt),
            overrides: [
              orderByTrackingCodeProvider.overrideWith(
                (ref, code) async => order,
              ),
              trackedOrderRealtimeProvider.overrideWith(
                (ref, request) async {},
              ),
              orderReviewProvider.overrideWith((ref, id) async => null),
            ],
            child: MaterialApp(
              home: Scaffold(
                body: OrderDetailSheet(
                  customerId: order.customerId,
                  order: order,
                  supportRepository: _EmptySupportRepository([ticket]),
                  riskRepository: const _EmptyRiskRepository(),
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
      }

      await showOrder(now.subtract(const Duration(days: 6)));
      expect(find.text(OrderHelpStrings.reportChannel), findsOneWidget);
      expect(
        find.byKey(const Key('report-recipient-did-not-receive')),
        findsOneWidget,
      );
      expect(find.textContaining('Có thể phản hồi đến'), findsOneWidget);
      await tester.scrollUntilVisible(find.text(ReviewStrings.reviewNow), 100);
      expect(find.text(ReviewStrings.reviewNow), findsOneWidget);
      expect(find.text('Bánh kem sinh nhật'), findsNothing);

      await showOrder(now.subtract(const Duration(days: 7)));
      expect(find.text(ReviewStrings.reviewNow), findsNothing);
      expect(find.byKey(const Key('open-order-help')), findsNothing);
      expect(
        find.byKey(const Key('report-recipient-did-not-receive')),
        findsNothing,
      );
      expect(
        find.text(CustomerOrderFeedbackWindow.expiredMessage),
        findsOneWidget,
      );
      expect(find.text(ticket.subject), findsOneWidget);
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox());
      await tester.pumpAndSettle();
    },
  );

  testWidgets(
    'tracking action opens the selected order without typing its code',
    (tester) async {
      final order = _order();
      final router = GoRouter(
        initialLocation: '/customer-home?tab=orders',
        routes: [
          GoRoute(
            path: '/customer-home',
            builder: (context, state) {
              final code = state.uri.queryParameters['code'];
              return Scaffold(
                body: code == null
                    ? TextButton(
                        onPressed: () => showOrderDetailSheet(
                          context: context,
                          customerId: order.customerId,
                          order: order,
                          supportRepository: const _EmptySupportRepository(),
                          riskRepository: const _EmptyRiskRepository(),
                        ),
                        child: const Text('Mở chi tiết'),
                      )
                    : Text('Đang theo dõi $code'),
              );
            },
          ),
        ],
      );
      addTearDown(router.dispose);

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            orderItemsProvider.overrideWith((ref, orderId) async => const []),
            orderStatusLogsProvider.overrideWith(
              (ref, orderId) async => const [],
            ),
            orderDeliveryProofsProvider.overrideWith(
              (ref, orderId) async => const [],
            ),
            assignedDriverProvider.overrideWith((ref, orderId) async => null),
          ],
          child: MaterialApp.router(routerConfig: router),
        ),
      );

      await tester.tap(find.text('Mở chi tiết'));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(orderTrackingActionKey));
      await tester.pumpAndSettle();

      expect(
        router.routeInformationProvider.value.uri.queryParameters['tab'],
        'tracking',
      );
      expect(
        router.routeInformationProvider.value.uri.queryParameters['code'],
        order.trackingCode,
      );
      expect(find.text('Đang theo dõi ${order.trackingCode}'), findsOneWidget);
      expect(find.byKey(orderDetailSheetKey), findsNothing);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('timeline repairs cached mojibake log instances', (tester) async {
    const expectedTitle = 'Giao hàng thành công';
    const expectedDescription = 'Đơn hàng đã được giao thành công.';
    const brokenTitle = 'Giao h�ng th�nh c�ng';
    const brokenDescription = 'T�i x� đã giao h�ng th�nh c�ng.';
    final log = OrderStatusLogModel(
      id: 'log-1',
      orderId: 'order-12345678',
      status: 'delivered',
      title: brokenTitle,
      description: brokenDescription,
      createdAt: DateTime(2026, 7, 29, 15, 7),
    );

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          orderStatusLogsProvider.overrideWith((ref, orderId) async => [log]),
        ],
        child: MaterialApp(
          home: Scaffold(
            backgroundColor: AppColors.bgLight,
            body: SingleChildScrollView(
              padding: const EdgeInsets.all(AppSpacing.screenH),
              child: OrderDetailTimelineSection(order: _order()),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text(expectedTitle), findsOneWidget);
    expect(find.text(expectedDescription), findsOneWidget);
    expect(find.text(brokenTitle), findsNothing);
    expect(find.text(brokenDescription), findsNothing);
  });

  testWidgets(
    'delivering order keeps cancellation visible but disabled with a reason',
    (tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final order = _order();
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            orderItemsProvider.overrideWith((ref, orderId) async => const []),
            orderStatusLogsProvider.overrideWith(
              (ref, orderId) async => const [],
            ),
            orderDeliveryProofsProvider.overrideWith(
              (ref, orderId) async => const [],
            ),
            assignedDriverProvider.overrideWith((ref, orderId) async => null),
          ],
          child: MaterialApp(
            home: Scaffold(
              body: Builder(
                builder: (context) => TextButton(
                  onPressed: () => showOrderDetailSheet(
                    context: context,
                    customerId: order.customerId,
                    order: order,
                    supportRepository: const _EmptySupportRepository(),
                    riskRepository: const _EmptyRiskRepository(),
                  ),
                  child: const Text('Mở chi tiết'),
                ),
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.text('Mở chi tiết'));
      await tester.pumpAndSettle();
      await tester.dragUntilVisible(
        find.byKey(orderCancelButtonKey),
        find.byType(ListView),
        const Offset(0, -500),
      );
      await tester.drag(find.byType(ListView), const Offset(0, -120));
      await tester.pumpAndSettle();

      expect(find.text(OrderDetailStrings.cancelLockedDescription), findsOne);
      expect(find.text(OrderDetailStrings.cancelLockedAction), findsOne);
      final button = tester.widget<InkWell>(
        find.descendant(
          of: find.byKey(orderCancelButtonKey),
          matching: find.byType(InkWell),
        ),
      );
      expect(button.onTap, isNull);
    },
  );

  testWidgets(
    'confirming cancellation for an assigned order submits the cancellation',
    (tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      var cancellationCalls = 0;
      final client = SupabaseClient('http://localhost:54321', 'test-anon-key');
      client.auth.stopAutoRefresh();
      final service = CustomerOrderService(
        client: client,
        commandService: CustomerOrderCommandService(
          rpcInvoker: (functionName, params) async {
            expect(functionName, 'cancel_customer_order');
            cancellationCalls++;
            if (cancellationCalls == 1) {
              throw Exception('CUSTOMER_ROLE_REQUIRED');
            }
            return [
              {
                'order_id': params['p_order_id'],
                'driver_id': null,
                'tracking_code': '2026-001',
                'new_status': 'cancelled',
              },
            ];
          },
        ),
        realtimeService: _NoopRealtimeService(client),
      );
      final order = _order(status: 'assigned');

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            customerOrderServiceProvider.overrideWithValue(service),
            orderItemsProvider.overrideWith((ref, orderId) async => const []),
            orderStatusLogsProvider.overrideWith(
              (ref, orderId) async => const [],
            ),
            orderDeliveryProofsProvider.overrideWith(
              (ref, orderId) async => const [],
            ),
            assignedDriverProvider.overrideWith((ref, orderId) async => null),
          ],
          child: MaterialApp(
            home: Scaffold(
              body: OrderDetailSheet(
                customerId: order.customerId,
                order: order,
                supportRepository: const _EmptySupportRepository(),
                riskRepository: const _EmptyRiskRepository(),
              ),
            ),
          ),
        ),
      );

      await tester.pump(const Duration(milliseconds: 300));
      await tester.dragUntilVisible(
        find.byKey(orderCancelButtonKey),
        find.byType(ListView),
        const Offset(0, -500),
      );
      await tester.drag(find.byType(ListView), const Offset(0, -120));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(orderCancelButtonKey));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField), 'Changed plans');
      await tester.tap(find.byKey(orderCancelButtonKey));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));

      expect(cancellationCalls, 1);
      expect(
        find.textContaining(OrderDetailStrings.cancelSessionFailure),
        findsOne,
      );

      await tester.pumpAndSettle();
      await tester.ensureVisible(find.byKey(orderCancelButtonKey));
      await tester.tap(find.byKey(orderCancelButtonKey));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));

      expect(cancellationCalls, 2);
    },
  );
}

class _EmptySupportRepository implements ParticipantSupportTicketRepository {
  const _EmptySupportRepository([this.tickets = const []]);

  final List<SupportTicket> tickets;

  @override
  Future<SupportTicket> create(SupportTicketDraft draft) =>
      throw UnsupportedError('Not used by this test.');

  @override
  Future<List<SupportTicket>> fetchForOrder(String orderId) async => tickets;

  @override
  Stream<List<SupportTicket>> watchForOrder(String orderId) =>
      const Stream.empty();
}

class _EmptyRiskRepository implements ParticipantRiskReportQueryRepository {
  const _EmptyRiskRepository();

  @override
  Future<List<ParticipantRiskReportSummary>> fetchForOrder(
    String orderId,
  ) async => const [];

  @override
  Stream<List<ParticipantRiskReportSummary>> watchForOrder(String orderId) =>
      const Stream.empty();

  @override
  Future<ParticipantRiskReportSummary?> findActive(
    String orderId,
    RiskCategory category,
  ) async => null;

  @override
  Future<List<RiskReportEvent>> fetchEvents(String reportId) async => const [];
}

class _NoopRealtimeService extends RealtimeService {
  _NoopRealtimeService(SupabaseClient client) : super(client: client);

  @override
  Future<void> broadcastOrderCancelled(
    DriverOrderCancellationEvent event,
  ) async {}
}

OrderModel _order({String status = 'delivering'}) {
  final now = DateTime(2026, 7, 29, 10, 30);
  return OrderModel(
    id: 'order-12345678',
    customerId: 'customer-1',
    status: status,
    pickupAddress: '12 Nguyễn Trãi, Quận 1',
    pickupLat: 10.76,
    pickupLng: 106.66,
    deliveryAddress: '58 Lê Lợi, Quận 3',
    deliveryLat: 10.78,
    deliveryLng: 106.68,
    totalPrice: 85000,
    note: 'Gọi người nhận trước khi giao.',
    createdAt: now.subtract(const Duration(minutes: 8)),
    trackingCode: 'GH-2026-001',
    recipientName: 'Nguyễn Minh Anh',
    recipientPhone: '0901 234 567',
    itemName: 'Bánh kem sinh nhật',
    itemCategory: 'food',
    itemDescription: 'Giữ hộp thẳng và giao nhẹ tay',
    deliveryFee: 85000,
    serviceType: 'standard',
    paymentMethod: 'cash',
    updatedAt: now,
  );
}
