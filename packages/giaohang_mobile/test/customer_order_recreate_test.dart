import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'package:giaohang_domain/giaohang_domain.dart';
import 'package:giaohang_mobile/core/models/order_finance.dart';
import 'package:giaohang_mobile/core/models/order_model.dart';
import 'package:giaohang_mobile/core/providers/business_settings_providers.dart';
import 'package:giaohang_mobile/core/providers/customer_providers.dart';
import 'package:giaohang_mobile/core/utils/delivery_eta_calculator.dart';
import 'package:giaohang_mobile/core/utils/delivery_fee_calculator.dart';
import 'package:giaohang_mobile/features/customer/screens/create_order/controllers/order_quote_controller.dart';
import 'package:giaohang_mobile/features/customer/screens/create_order/create_order_screen.dart';
import 'package:giaohang_mobile/features/customer/screens/create_order/models/order_recreate_draft.dart';
import 'package:giaohang_mobile/features/customer/screens/create_order/order_confirmation_screen.dart';
import 'package:giaohang_mobile/features/customer/screens/create_order/utils/order_form_data.dart';
import 'package:giaohang_mobile/features/customer/screens/create_order/utils/sender_contact_loader.dart';
import 'package:giaohang_mobile/features/customer/screens/create_order/widgets/order_cargo_sections.dart';
import 'package:giaohang_mobile/features/customer/screens/create_order/widgets/order_recreate_banner.dart';
import 'package:giaohang_mobile/features/customer/screens/order/dialogs/order_detail_sheet.dart';
import 'package:giaohang_mobile/features/customer/screens/order/dialogs/widgets/order_recreate_action.dart';
import 'package:giaohang_mobile/features/customer/screens/order/widgets/order_history_card.dart';
import 'package:giaohang_mobile/features/customer/screens/tracking/tracking_screen.dart';
import 'package:giaohang_mobile/features/order_help/data/customer_support_ticket_repository.dart';
import 'package:giaohang_mobile/features/risk_reports/data/participant_risk_report_query_repository.dart';
import 'package:giaohang_mobile/features/risk_reports/models/participant_risk_report_summary.dart';

OrderModel _sampleOrder({
  String id = 'order-cancelled-1',
  String customerId = 'customer-1',
  String status = 'cancelled',
  String trackingCode = 'GH-2026-999',
  double pickupLat = 10.7769,
  double pickupLng = 106.7009,
  double deliveryLat = 10.7905,
  double deliveryLng = 106.6820,
  String? recipientName = 'Nguyễn Văn A',
  String? recipientPhone = '0901234567',
  String? itemName = 'Hộp quà tặng',
  String? itemCategory = 'food',
  String? itemDescription = 'Dễ vỡ, để thẳng đứng',
  String? itemImageUrl = 'https://example.com/cargo.jpg',
  double? itemWeightKg = 1.5,
  CargoDetails? cargoDetails,
  double deliveryFee = 25000,
  DeliveryFeePayer deliveryFeePayer = DeliveryFeePayer.recipient,
  String paymentMethod = 'cash',
  int codCollectionAmount = 120000,
  int goodsValue = 0,
  String? note = 'Gọi trước 10 phút',
}) => OrderModel(
  id: id,
  customerId: customerId,
  status: status,
  pickupAddress: '12 Nguyễn Huệ, Quận 1',
  pickupLat: pickupLat,
  pickupLng: pickupLng,
  deliveryAddress: '85 Lê Văn Sỹ, Quận 3',
  deliveryLat: deliveryLat,
  deliveryLng: deliveryLng,
  createdAt: DateTime.utc(2026, 12, 1, 8, 30),
  updatedAt: DateTime.utc(2026, 12, 1, 9, 0),
  trackingCode: trackingCode,
  recipientName: recipientName,
  recipientPhone: recipientPhone,
  itemName: itemName,
  itemCategory: itemCategory,
  itemDescription: itemDescription,
  itemImageUrl: itemImageUrl,
  itemWeightKg: itemWeightKg,
  cargoDetails: cargoDetails,
  deliveryFee: deliveryFee,
  serviceType: 'standard',
  paymentMethod: paymentMethod,
  deliveryFeePayer: deliveryFeePayer,
  codCollectionAmount: codCollectionAmount,
  goodsValue: goodsValue,
  note: note,
);

DeliveryFeeEstimate _fakeEstimate({
  double deliveryFee = 30000,
  BusinessSettings? settings,
}) {
  final breakdown = DeliveryFeeBreakdown(
    baseFee: 15000,
    includedDistanceKm: 2,
    standardBillableKm: 2.2,
    standardDistanceFee: deliveryFee - 15000,
    longBillableKm: 0,
    longDistanceFee: 0,
    total: deliveryFee,
  );
  return DeliveryFeeEstimate(
    distanceMeters: 4200,
    durationSeconds: 780,
    deliveryFee: deliveryFee,
    totalPrice: deliveryFee,
    serviceType: 'standard',
    source: 'osrm',
    feeBreakdown: breakdown,
    eta: const DeliveryEtaEstimate(
      minMinutes: 20,
      maxMinutes: 28,
      baselineTravelMinutes: 15,
      calibratedTravelMinutes: 15,
      handlingMinutes: 5,
      rawRouteMinutes: 13,
      usedRouteDuration: true,
      isPeakHour: false,
      usedAiCorrection: false,
      aiModelVersion: null,
      rawAiTravelMinutes: null,
      aiTrafficMultiplier: null,
      aiDatasetLabel: '',
      aiDatasetScope: '',
      aiUsesRealtimeTraffic: false,
      aiFallbackReason: null,
      distanceMeters: 4200,
    ),
    settings: settings ?? BusinessSettings(),
  );
}

void main() {
  setUpAll(() async {
    SharedPreferences.setMockInitialValues({});
    await Supabase.initialize(
      url: 'https://example.supabase.co',
      anonKey: 'test-anon-key',
    );
  });

  group('canRecreateCustomerOrder & OrderRecreateDraft', () {
    test('only allows cancelled orders belonging to current customer', () {
      expect(
        canRecreateCustomerOrder(
          _sampleOrder(status: 'cancelled', customerId: 'c1'),
          currentCustomerId: 'c1',
        ),
        isTrue,
      );
      expect(
        canRecreateCustomerOrder(
          _sampleOrder(status: 'cancelled', customerId: 'c1'),
          currentCustomerId: 'c2',
        ),
        isFalse,
      );
      for (final status in [
        'pending',
        'confirmed',
        'assigned',
        'picking_up',
        'delivering',
        'delivered',
        'returned',
      ]) {
        expect(
          canRecreateCustomerOrder(
            _sampleOrder(status: status, customerId: 'c1'),
            currentCustomerId: 'c1',
          ),
          isFalse,
          reason: 'status $status must not be recreatable',
        );
      }
    });

    test('maps COD and prepaid cancelled orders cleanly', () {
      final codDraft = OrderRecreateDraft.fromCancelledOrder(_sampleOrder());
      expect(codDraft.displaySourceCode, 'GH-2026-999');
      expect(codDraft.previousDeliveryFee, 25000);
      expect(codDraft.itemWeightText, '1,5');
      expect(codDraft.collectCod, isTrue);
      expect(codDraft.codCollectionAmount, 120000);
      expect(codDraft.goodsValue, 0);
      expect(codDraft.preferredPaymentMethod, 'cash');
      expect(codDraft.existingItemImageUrl, 'https://example.com/cargo.jpg');
      expect(codDraft.firstIncompleteStep(null), isNull);

      final prepaidDraft = OrderRecreateDraft.fromCancelledOrder(
        _sampleOrder(
          deliveryFeePayer: DeliveryFeePayer.sender,
          paymentMethod: 'vnpay',
          codCollectionAmount: 0,
          goodsValue: 250000,
        ),
      );
      expect(prepaidDraft.collectCod, isFalse);
      expect(prepaidDraft.codCollectionAmount, 0);
      expect(prepaidDraft.goodsValue, 250000);
      expect(prepaidDraft.preferredPaymentMethod, 'vnpay');
      expect(prepaidDraft.firstIncompleteStep(null), isNull);
    });

    test(
      'detects first incomplete step for legacy/invalid cancelled orders',
      () {
        final missingLocation = OrderRecreateDraft.fromCancelledOrder(
          _sampleOrder(pickupLat: 0, pickupLng: 0),
        );
        expect(missingLocation.firstIncompleteStep(null), 0);

        final missingWeight = OrderRecreateDraft.fromCancelledOrder(
          _sampleOrder(itemWeightKg: null),
        );
        expect(missingWeight.firstIncompleteStep(null), 2);

        final missingPhoto = OrderRecreateDraft.fromCancelledOrder(
          _sampleOrder(itemImageUrl: null),
        );
        expect(missingPhoto.firstIncompleteStep(null), 2);

        final missingCod = OrderRecreateDraft.fromCancelledOrder(
          _sampleOrder(codCollectionAmount: 0),
        );
        expect(missingCod.firstIncompleteStep(null), 3);
      },
    );
  });

  group('Existing cargo photo reuse in CreateOrderPhotosSection', () {
    testWidgets(
      'validates with existing photo and requires photo once removed',
      (tester) async {
        final formKey = GlobalKey<FormState>();
        String? existingUrl = 'r2://media/users/customer-1/order-cargo/old.jpg';

        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: StatefulBuilder(
                builder: (context, setState) => Form(
                  key: formKey,
                  child: CreateOrderPhotosSection(
                    image: null,
                    existingImageUrl: existingUrl,
                    onPickCamera: () {},
                    onPickGallery: () {},
                    onRemove: () => setState(() => existingUrl = null),
                  ),
                ),
              ),
            ),
          ),
        );

        expect(find.text('Ảnh từ đơn cũ'), findsOneWidget);
        expect(formKey.currentState!.validate(), isTrue);

        await tester.tap(find.byTooltip('Xoá ảnh'));
        await tester.pumpAndSettle();

        expect(find.text('Ảnh từ đơn cũ'), findsNothing);
        expect(find.text('Thêm ảnh kiện hàng'), findsOneWidget);
        expect(formKey.currentState!.validate(), isFalse);
        await tester.pump();
        expect(find.text('Thêm ảnh kiện hàng.'), findsOneWidget);
      },
    );
  });

  group('Cancelled order entry points', () {
    testWidgets(
      'OrderDetailSheet shows recreate button only on cancelled order and routes with draft',
      (tester) async {
        tester.view.physicalSize = const Size(390, 844);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.reset);

        OrderRecreateDraft? receivedDraft;
        final cancelledOrder = _sampleOrder(status: 'cancelled');
        final router = GoRouter(
          routes: [
            GoRoute(
              path: '/',
              builder: (context, _) => Scaffold(
                body: TextButton(
                  onPressed: () => showOrderDetailSheet(
                    context: context,
                    customerId: cancelledOrder.customerId,
                    order: cancelledOrder,
                    supportRepository: const _EmptySupportRepository(),
                    riskRepository: const _EmptyRiskRepository(),
                  ),
                  child: const Text('Mở đơn hủy'),
                ),
              ),
            ),
            GoRoute(
              path: '/customer/create-order',
              builder: (_, state) {
                receivedDraft = state.extra as OrderRecreateDraft?;
                return const Scaffold(body: Text('Create Order Target'));
              },
            ),
          ],
        );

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
              orderByTrackingCodeProvider.overrideWith(
                (ref, code) async => cancelledOrder,
              ),
              trackedOrderRealtimeProvider.overrideWith((ref, req) async {}),
            ],
            child: MaterialApp.router(routerConfig: router),
          ),
        );

        await tester.tap(find.text('Mở đơn hủy'));
        await tester.pumpAndSettle();

        expect(find.byKey(orderRecreateActionKey), findsOneWidget);
        expect(find.text('Tạo lại đơn này'), findsOneWidget);

        await tester.tap(find.byKey(orderRecreateActionKey));
        await tester.pumpAndSettle();

        expect(find.text('Create Order Target'), findsOneWidget);
        expect(receivedDraft, isNotNull);
        expect(receivedDraft!.sourceOrderId, cancelledOrder.id);
        expect(receivedDraft!.recipientName, 'Nguyễn Văn A');
      },
    );

    testWidgets(
      'OrderHistoryCard shows recreate button only on cancelled order',
      (tester) async {
        var recreated = false;
        final cancelled = _sampleOrder(id: 'c1', status: 'cancelled');
        final delivered = _sampleOrder(id: 'd1', status: 'delivered');

        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: ListView(
                children: [
                  OrderHistoryCard(
                    order: cancelled,
                    onTap: () {},
                    onRecreate: () => recreated = true,
                  ),
                  OrderHistoryCard(
                    order: delivered,
                    onTap: () {},
                    onRecreate: () {},
                  ),
                ],
              ),
            ),
          ),
        );

        expect(find.byKey(const Key('history-recreate-c1')), findsOneWidget);
        expect(find.byKey(const Key('history-recreate-d1')), findsNothing);

        await tester.tap(find.byKey(const Key('history-recreate-c1')));
        await tester.pump();
        expect(recreated, isTrue);
      },
    );

    testWidgets(
      'TrackingScreen shows recreate CTA only for owner of cancelled order',
      (tester) async {
        tester.view.physicalSize = const Size(390, 844);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.reset);

        OrderRecreateDraft? receivedDraft;
        final cancelled = _sampleOrder(
          customerId: 'owner-1',
          trackingCode: 'GH-TRACK-1',
        );
        final router = GoRouter(
          routes: [
            GoRoute(
              path: '/',
              builder: (_, _) => const Scaffold(
                body: TrackingScreen(initialTrackingCode: 'GH-TRACK-1'),
              ),
            ),
            GoRoute(
              path: '/customer/create-order',
              builder: (_, state) {
                receivedDraft = state.extra as OrderRecreateDraft?;
                return const Scaffold(body: Text('Recreate From Tracking'));
              },
            ),
          ],
        );

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              trackingCurrentCustomerIdProvider.overrideWithValue('owner-1'),
              orderByTrackingCodeProvider.overrideWith(
                (ref, code) async => cancelled,
              ),
              trackedOrderRealtimeProvider.overrideWith((ref, req) async {}),
              orderStatusLogsProvider.overrideWith(
                (ref, orderId) async => const [],
              ),
            ],
            child: MaterialApp.router(routerConfig: router),
          ),
        );
        await tester.pumpAndSettle();

        final button = find.byKey(const Key('tracking-recreate-order-button'));
        expect(button, findsOneWidget);
        await tester.ensureVisible(button);
        await tester.tap(button);
        await tester.pumpAndSettle();

        expect(find.text('Recreate From Tracking'), findsOneWidget);
        expect(receivedDraft?.sourceTrackingCode, 'GH-TRACK-1');
      },
    );
  });

  group('Review-first recreate & edit confirmation flow', () {
    testWidgets(
      'opens confirmation directly, allows editing details, and returns to confirmation with updates',
      (tester) async {
        tester.view.physicalSize = const Size(390, 844);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.reset);

        final draft = OrderRecreateDraft.fromCancelledOrder(
          _sampleOrder(deliveryFee: 25000),
        );
        final quoteController = OrderQuoteController(
          estimator:
              ({
                required pickupLat,
                required pickupLng,
                required deliveryLat,
                required deliveryLng,
                required serviceType,
              }) async => _fakeEstimate(deliveryFee: 30000),
        );

        final router = GoRouter(
          initialLocation: '/customer/create-order',
          routes: [
            GoRoute(
              path: '/customer/create-order',
              builder: (_, _) => CreateOrderScreen(
                initialDraft: draft,
                quoteController: quoteController,
                senderContactLoader: (_) async => const SenderContactData(
                  name: 'Chủ shop Minh',
                  phone: '0912345678',
                ),
              ),
              routes: [
                GoRoute(
                  path: 'confirm',
                  builder: (_, state) => OrderConfirmationScreen(
                    formData: state.extra as OrderFormData,
                  ),
                ),
              ],
            ),
          ],
        );

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              businessSettingsProvider.overrideWith(
                (ref) => Stream.value(BusinessSettings()),
              ),
            ],
            child: MaterialApp.router(routerConfig: router),
          ),
        );
        await tester.pumpAndSettle();

        // Lands directly on review confirmation screen with recreate banner and fee delta.
        expect(find.text('Xác nhận tạo lại đơn'), findsOneWidget);
        expect(find.byKey(orderRecreateBannerKey), findsOneWidget);
        expect(find.textContaining('GH-2026-999'), findsOneWidget);
        expect(
          find.text('Phí giao cập nhật: 25.000đ → 30.000đ'),
          findsOneWidget,
        );
        // Scroll contacts card well into view (above bottom submit bar) and tap "Chỉnh sửa".
        final editContacts = find.byKey(
          const Key('confirm-edit-contacts-button'),
        );
        await tester.scrollUntilVisible(
          editContacts,
          200,
          scrollable: find.byType(Scrollable).first,
        );
        await tester.ensureVisible(editContacts);
        await tester.pumpAndSettle();
        expect(find.text('Nguyễn Văn A'), findsOneWidget);
        await tester.tap(editContacts);
        await tester.pumpAndSettle();

        // Opens Step 2 prefilled in edit mode.
        expect(find.text('Chỉnh sửa thông tin'), findsOneWidget);
        expect(find.text('Lưu & Xem lại đơn'), findsOneWidget);

        // Edit recipient name.
        final recipientField = find.widgetWithText(
          TextFormField,
          'Nguyễn Văn A',
        );
        expect(recipientField, findsOneWidget);
        await tester.enterText(recipientField, 'Trần Thị B');
        await tester.pump();

        // Save & return straight to confirmation screen.
        await tester.tap(find.text('Lưu & Xem lại đơn'));
        await tester.pumpAndSettle();

        expect(find.text('Xác nhận tạo lại đơn'), findsOneWidget);
        await tester.scrollUntilVisible(
          find.text('Trần Thị B'),
          250,
          scrollable: find.byType(Scrollable).first,
        );
        expect(find.text('Trần Thị B'), findsOneWidget);
        expect(find.text('Nguyễn Văn A'), findsNothing);
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets('incomplete legacy order lands on missing step with notice', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);

      final legacyDraft = OrderRecreateDraft.fromCancelledOrder(
        _sampleOrder(itemWeightKg: null),
      );
      final quoteController = OrderQuoteController(
        estimator:
            ({
              required pickupLat,
              required pickupLng,
              required deliveryLat,
              required deliveryLng,
              required serviceType,
            }) async => _fakeEstimate(deliveryFee: 25000),
      );

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            businessSettingsProvider.overrideWith(
              (ref) => Stream.value(BusinessSettings()),
            ),
          ],
          child: MaterialApp(
            home: CreateOrderScreen(
              initialDraft: legacyDraft,
              quoteController: quoteController,
              senderContactLoader: (_) async => const SenderContactData(
                name: 'Chủ shop Minh',
                phone: '0912345678',
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(
        find.textContaining('Đơn cũ thiếu một số thông tin kiện hàng'),
        findsOneWidget,
      );
      expect(find.text('Ảnh từ đơn cũ'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });
}

class _EmptySupportRepository implements ParticipantSupportTicketRepository {
  const _EmptySupportRepository();

  @override
  Future<SupportTicket> create(SupportTicketDraft draft) =>
      throw UnsupportedError('Not used by this test.');

  @override
  Future<List<SupportTicket>> fetchForOrder(String orderId) async => const [];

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
