import 'dart:io';

import 'package:giaohang_mobile/core/models/order_model.dart';
import 'package:giaohang_mobile/features/driver/screens/navigation/driver_navigation_screen.dart';
import 'package:giaohang_mobile/features/driver/screens/navigation/models/driver_delivery_workflow.dart';
import 'package:giaohang_mobile/features/driver/screens/navigation/widgets/driver_delivery_workflow_panel.dart';
import 'package:giaohang_mobile/features/driver/screens/navigation/widgets/driver_navigation_arrival_bar.dart';
import 'package:giaohang_mobile/features/driver/widgets/driver_swipe_action.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('driver navigation library compiles with contact actions', () {
    expect(
      DriverNavigationScreen(order: _order(status: 'delivered')),
      isA<DriverNavigationScreen>(),
    );
  });

  test('active navigation always wires the contact action', () {
    final screenSource = File(
      'lib/features/driver/screens/navigation/driver_navigation_screen.dart',
    ).readAsStringSync();
    final contactSource = File(
      'lib/features/driver/screens/navigation/'
      'driver_navigation_contact_actions.dart',
    ).readAsStringSync();
    final deliveryActionsSource = File(
      'lib/features/driver/screens/navigation/'
      'driver_navigation_delivery_actions.dart',
    ).readAsStringSync();

    expect(screenSource, contains('onContact: _openActiveOrderContact,'));
    expect(
      contactSource,
      isNot(contains('if (!_arrivedAtTarget || _pickupConfirmed) return;')),
    );
    expect(contactSource, contains('if (!workflow.allowsContactChat) return;'));
    expect(contactSource, isNot(contains('OrderContactStage.delivery')));
    expect(contactSource, contains('showCallContactPickerSheet('));
    expect(deliveryActionsSource, contains('_currentOrder = deliveredOrder;'));
    expect(
      deliveryActionsSource,
      isNot(contains('Navigator.of(context).pop(true)')),
    );
  });

  group('DriverDeliveryWorkflow', () {
    test('maps the active order statuses to four explicit stages', () {
      final assigned = DriverDeliveryWorkflow.fromStatus('assigned');
      final pickup = DriverDeliveryWorkflow.fromStatus('picking_up');
      final awaitingDeliveryStart = DriverDeliveryWorkflow.fromStatus(
        'picking_up',
        pickupConfirmed: true,
      );
      final delivery = DriverDeliveryWorkflow.fromStatus('delivering');
      final delivered = DriverDeliveryWorkflow.fromStatus('delivered');

      expect(assigned.stepIndex, 0);
      expect(assigned.action, DriverDeliveryAction.confirmPickupArrival);
      expect(pickup.stepIndex, 1);
      expect(pickup.action, DriverDeliveryAction.confirmPickup);
      expect(awaitingDeliveryStart.stepIndex, 2);
      expect(awaitingDeliveryStart.action, DriverDeliveryAction.startDelivery);
      expect(assigned.primaryLabel, 'Đã đến điểm lấy hàng');
      expect(pickup.primaryLabel, 'Đã lấy hàng');
      expect(awaitingDeliveryStart.primaryLabel, pickup.primaryLabel);
      expect(delivery.primaryLabel, 'Đã giao hàng');
      expect(delivery.stepIndex, 2);
      expect(delivery.action, DriverDeliveryAction.confirmDelivery);
      expect(delivered.stepIndex, 3);
      expect(delivered.action, DriverDeliveryAction.none);
    });

    test('maps contact roles and channels to the active delivery leg', () {
      final assigned = DriverDeliveryWorkflow.fromStatus('assigned');
      final pickup = DriverDeliveryWorkflow.fromStatus('picking_up');
      final awaitingDeliveryStart = DriverDeliveryWorkflow.fromStatus(
        'picking_up',
        pickupConfirmed: true,
      );
      final delivery = DriverDeliveryWorkflow.fromStatus('delivering');
      final delivered = DriverDeliveryWorkflow.fromStatus('delivered');

      expect(assigned.contactRoleLabel, 'Người gửi');
      expect(pickup.contactRoleLabel, 'Người gửi');
      expect(awaitingDeliveryStart.contactRoleLabel, 'Người nhận');
      expect(delivery.contactRoleLabel, 'Người nhận');
      // The call target changes by leg, but chat stays with the sender.
      for (final leg in [assigned, pickup, awaitingDeliveryStart, delivery]) {
        expect(leg.allowsContactChat, isTrue);
        expect(leg.chatContactLabel, 'Nhắn người gửi');
      }
      expect(delivered.allowsContactChat, isFalse);
      expect(delivered.chatContactLabel, isNull);
      expect(delivered.contactActionTooltip, 'Liên hệ đơn hàng');
      expect(delivered.callContactLabel, 'Gọi');
    });

    test('handoff swipes stay locked until the driver arrives', () {
      final assigned = DriverDeliveryWorkflow.fromStatus('assigned');
      final pickup = DriverDeliveryWorkflow.fromStatus('picking_up');
      final delivery = DriverDeliveryWorkflow.fromStatus('delivering');

      expect(assigned.canPerform(arrivedAtTarget: false), isFalse);
      expect(assigned.canPerform(arrivedAtTarget: true), isTrue);
      expect(pickup.canPerform(arrivedAtTarget: false), isFalse);
      expect(pickup.canPerform(arrivedAtTarget: true), isTrue);
      expect(delivery.canPerform(arrivedAtTarget: false), isFalse);
      expect(delivery.canPerform(arrivedAtTarget: true), isTrue);
    });

    test('requires proof photos only for pickup and delivery handoffs', () {
      expect(
        DriverDeliveryAction.confirmPickupArrival.requiresProofPhoto,
        isFalse,
      );
      expect(DriverDeliveryAction.confirmPickup.requiresProofPhoto, isTrue);
      expect(DriverDeliveryAction.startDelivery.requiresProofPhoto, isFalse);
      expect(DriverDeliveryAction.confirmDelivery.requiresProofPhoto, isTrue);
      expect(DriverDeliveryAction.none.requiresProofPhoto, isFalse);

      expect(
        DriverDeliveryAction.confirmPickup.advancesOrderStatusImmediately,
        isTrue,
      );
      expect(
        DriverDeliveryAction.startDelivery.advancesOrderStatusImmediately,
        isTrue,
      );
    });

    test('simulation continues through the 100 m arrival zone', () {
      expect(
        DriverDeliveryWorkflow.canSimulateMovement(
          status: 'assigned',
          pickupConfirmed: false,
          arrivedAtTarget: false,
        ),
        isTrue,
      );
      expect(
        DriverDeliveryWorkflow.canSimulateMovement(
          status: 'picking_up',
          pickupConfirmed: false,
          arrivedAtTarget: true,
        ),
        isTrue,
      );
      expect(
        DriverDeliveryWorkflow.canSimulateMovement(
          status: 'picking_up',
          pickupConfirmed: true,
          arrivedAtTarget: true,
        ),
        isFalse,
      );
      expect(
        DriverDeliveryWorkflow.canSimulateMovement(
          status: 'delivering',
          pickupConfirmed: false,
          arrivedAtTarget: false,
        ),
        isTrue,
      );
      expect(
        DriverDeliveryWorkflow.canSimulateMovement(
          status: 'delivering',
          pickupConfirmed: true,
          arrivedAtTarget: false,
        ),
        isTrue,
        reason: 'A pickup flag from the previous leg must not stop delivery',
      );
    });
  });

  testWidgets('pickup swipe stays locked before the driver arrives', (
    tester,
  ) async {
    var actionCount = 0;
    final order = _order(status: 'picking_up');

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Center(
            child: SizedBox(
              width: 390,
              height: 600,
              child: DriverDeliveryWorkflowPanel(
                order: order,
                arrivedAtTarget: false,
                isLoading: false,
                onPrimaryAction: () => actionCount++,
              ),
            ),
          ),
        ),
      ),
    );

    expect(find.text('Đến trong 100 m để xác nhận'), findsOneWidget);
    expect(find.byType(DriverSwipeAction), findsOneWidget);
    expect(find.textContaining('Đến trong phạm vi 100 m'), findsOneWidget);

    final swipe = tester.widget<DriverSwipeAction>(
      find.byType(DriverSwipeAction),
    );
    expect(swipe.onCompleted, isNull);
    expect(actionCount, 0);
  });

  testWidgets('active navigation bar blocks swipe before arrival', (
    tester,
  ) async {
    var actionCount = 0;
    var contactCount = 0;

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Align(
            alignment: Alignment.bottomCenter,
            child: SizedBox(
              width: 390,
              child: DriverNavigationArrivalBar(
                order: _order(status: 'picking_up'),
                arrivedAtTarget: false,
                pickupConfirmed: false,
                isLoading: false,
                remainingDistanceMeters: 783,
                remainingDurationSeconds: 180,
                onPrimaryAction: () => actionCount++,
                onContact: () => contactCount++,
              ),
            ),
          ),
        ),
      ),
    );

    final swipe = find.byKey(const Key('driver-navigation-primary-action'));
    expect(find.text('Đến trong 100 m để xác nhận'), findsOneWidget);
    expect(swipe, findsOneWidget);
    expect(find.text('Liên hệ'), findsOneWidget);
    expect(find.byTooltip('Liên hệ đơn hàng'), findsOneWidget);

    await tester.tap(find.byTooltip('Liên hệ đơn hàng'));
    expect(contactCount, 1);

    await _completeSwipe(tester, swipe);
    expect(actionCount, 0);
  });

  testWidgets('delivery navigation exposes the generic contact action', (
    tester,
  ) async {
    var contactCount = 0;

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Align(
            alignment: Alignment.bottomCenter,
            child: SizedBox(
              width: 390,
              child: DriverNavigationArrivalBar(
                order: _order(status: 'delivering'),
                arrivedAtTarget: false,
                pickupConfirmed: false,
                isLoading: false,
                onPrimaryAction: () {},
                onContact: () => contactCount++,
              ),
            ),
          ),
        ),
      ),
    );

    expect(find.text('Liên hệ'), findsOneWidget);
    expect(find.byTooltip('Liên hệ đơn hàng'), findsOneWidget);

    await tester.tap(find.byTooltip('Liên hệ đơn hàng'));
    expect(contactCount, 1);
  });

  testWidgets('contact action fits a 375px screen with large text', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(375, 700));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    await tester.pumpWidget(
      MaterialApp(
        home: MediaQuery(
          data: const MediaQueryData(
            size: Size(375, 700),
            textScaler: TextScaler.linear(1.6),
          ),
          child: Scaffold(
            body: Align(
              alignment: Alignment.bottomCenter,
              child: DriverNavigationArrivalBar(
                order: _order(status: 'delivering'),
                arrivedAtTarget: false,
                pickupConfirmed: false,
                isLoading: false,
                onPrimaryAction: () {},
                onContact: () {},
              ),
            ),
          ),
        ),
      ),
    );

    expect(tester.takeException(), isNull);
    expect(find.text('Liên hệ'), findsOneWidget);
  });

  testWidgets('completed order keeps the contact action available', (
    tester,
  ) async {
    var contactCount = 0;

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Align(
            alignment: Alignment.bottomCenter,
            child: SizedBox(
              width: 390,
              child: DriverNavigationArrivalBar(
                order: _order(status: 'delivered'),
                arrivedAtTarget: true,
                pickupConfirmed: false,
                isLoading: false,
                onPrimaryAction: null,
                onContact: () => contactCount++,
              ),
            ),
          ),
        ),
      ),
    );

    expect(find.text('Liên hệ'), findsOneWidget);
    await tester.tap(find.byTooltip('Liên hệ đơn hàng'));
    expect(contactCount, 1);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'restored pickup retries the same pickup action without a new step',
    (tester) async {
      var actionCount = 0;

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Center(
              child: SizedBox(
                width: 390,
                height: 600,
                child: DriverDeliveryWorkflowPanel(
                  order: _order(status: 'picking_up'),
                  pickupConfirmed: true,
                  arrivedAtTarget: true,
                  isLoading: false,
                  onPrimaryAction: () => actionCount++,
                ),
              ),
            ),
          ),
        ),
      );

      expect(find.text('Đã lấy hàng'), findsWidgets);
      expect(find.text('Gạt để bắt đầu giao'), findsNothing);

      final swipe = tester.widget<DriverSwipeAction>(
        find.byType(DriverSwipeAction),
      );
      expect(swipe.onCompleted, isNotNull);
      swipe.onCompleted!.call();
      expect(actionCount, 1);
    },
  );
}

Future<void> _completeSwipe(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder);
  await tester.pumpAndSettle();
  final rect = tester.getRect(finder);
  final gesture = await tester.startGesture(
    Offset(rect.left + 24, rect.center.dy),
  );
  await gesture.moveTo(Offset(rect.right - 24, rect.center.dy));
  await gesture.up();
  await tester.pumpAndSettle();
}

OrderModel _order({required String status}) {
  final now = DateTime(2026, 7, 29, 10);
  return OrderModel(
    id: 'order-1',
    customerId: 'customer-1',
    driverId: 'driver-1',
    status: status,
    pickupAddress: '12 Nguyễn Huệ, Quận 1',
    pickupLat: 10.773,
    pickupLng: 106.703,
    deliveryAddress: '25 Lê Lợi, Quận 1',
    deliveryLat: 10.776,
    deliveryLng: 106.701,
    recipientName: 'Nguyễn Văn A',
    recipientPhone: '0900000000',
    createdAt: now,
    trackingCode: 'GH-TEST',
    deliveryFee: 30000,
    serviceType: 'standard',
    paymentMethod: 'cash',
    updatedAt: now,
  );
}
