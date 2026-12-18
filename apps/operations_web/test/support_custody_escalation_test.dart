import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:giaohang_domain/giaohang_domain.dart';
import 'package:operations_web/features/support_monitoring/constants/custody_strings.dart';
import 'package:operations_web/features/support_monitoring/models/custody_escalation.dart';
import 'package:operations_web/features/support_monitoring/models/monitoring_order_case.dart';
import 'package:operations_web/features/support_monitoring/widgets/custody_escalation_card.dart';
import 'package:operations_web/features/support_monitoring/widgets/custody_verdict_card.dart';

import 'support_monitoring_workflow_test.dart';

const _custodyBody = 'Mất GPS khi đã nhận hàng; CSKH cần liên hệ xác minh.';
final _detected = DateTime.utc(2026, 12, 15, 14, 23);

SupportTicket _driver([Map<String, dynamic> overrides = const {}]) =>
    monitoringTicket({
      'id': 'custody-driver',
      'requester_id': 'driver-1',
      'requester_role': 'driver',
      'order_id': 'order-gps',
      'tracking_code': 'GH-10668',
      'subject': 'Giám sát: mất GPS khi đang giữ hàng',
      'message': _custodyBody,
      'last_message_body': _custodyBody,
      'assigned_to': 'staff',
      'status': 'in_progress',
      'created_at': _detected.toIso8601String(),
      'updated_at': _detected.toIso8601String(),
      ...overrides,
    });

SupportTicket _customer([Map<String, dynamic> overrides = const {}]) =>
    _driver({
      'id': 'custody-customer',
      'requester_id': 'customer-1',
      'requester_role': 'customer',
      ...overrides,
    });

CaseMessage _note(String body, DateTime at, {String role = 'support'}) =>
    CaseMessage(
      id: 'm-${at.millisecondsSinceEpoch}-${body.hashCode}',
      caseId: 'custody-driver',
      senderId: 'staff',
      senderRole: role,
      visibility: CaseMessageVisibility.internal,
      body: body,
      createdAt: at,
    );

DateTime _at(int minute) => _detected.add(Duration(minutes: minute));

void main() {
  test('verdict notes round-trip and the latest one wins', () {
    final encoded = CustodyVerdictRecord.encode(
      CustodyVerdict.unreachable,
      'Gọi 2 lần không nghe máy',
    );
    expect(encoded, startsWith(CustodyStrings.verdictMarker));

    final latest = CustodyVerdictRecord.latest([
      _note(encoded, _at(20)),
      _note(CustodyVerdictRecord.encode(CustodyVerdict.safe, ''), _at(40)),
      _note('Ghi chú thường', _at(50)),
    ]);
    expect(latest?.verdict, CustodyVerdict.safe);
    expect(latest?.note, isEmpty);
    expect(CustodyVerdict.unreachable.allowsClosing, isFalse);
    expect(CustodyVerdict.suspected.allowsClosing, isTrue);

    // Tin công khai có cùng tiền tố không được coi là kết luận nội bộ.
    final public = CaseMessage(
      id: 'p',
      caseId: 'custody-driver',
      senderId: 'staff',
      senderRole: 'support',
      visibility: CaseMessageVisibility.public,
      body: encoded,
      createdAt: _at(5),
    );
    expect(CustodyVerdictRecord.latest([public]), isNull);
  });

  test('steps follow the approved 10 / 30 / 60 minute deadlines', () {
    final fresh = CustodyEscalation.build(
      driverTicket: _driver(),
      detectedAt: _detected,
      now: _at(4),
    );
    expect(fresh.steps.map((s) => s.minute), [0, 10, 30, 60]);
    expect(fresh.activeStep?.kind, CustodyStepKind.callDriver);
    expect(fresh.activeStep?.state, CustodyStepState.current);

    final lateCall = CustodyEscalation.build(
      driverTicket: _driver(),
      detectedAt: _detected,
      now: _at(12),
    );
    expect(lateCall.activeStep?.state, CustodyStepState.overdue);

    final called = CustodyEscalation.build(
      driverTicket: _driver(),
      customerTicket: _customer(),
      detectedAt: _detected,
      now: _at(33),
      driverMessages: [_note('Gọi tài xế: không nghe máy', _at(7))],
    );
    expect(called.steps[1].state, CustodyStepState.done);
    expect(called.driverContactedAt, _at(7));
    expect(called.activeStep?.kind, CustodyStepKind.notifyParties);
    expect(called.activeStep?.state, CustodyStepState.overdue);
    expect(called.steps[3].state, CustodyStepState.upcoming);
  });

  test('notify step needs both the customer reply and the Admin note', () {
    final customerOnly = CustodyEscalation.build(
      driverTicket: _driver({'first_response_at': _at(6).toIso8601String()}),
      customerTicket: _customer({
        'first_response_at': _at(20).toIso8601String(),
      }),
      detectedAt: _detected,
      now: _at(25),
    );
    expect(customerOnly.steps[2].state, CustodyStepState.current);
    expect(customerOnly.steps[2].result, CustodyStrings.customerOnly);

    final both = CustodyEscalation.build(
      driverTicket: _driver({'first_response_at': _at(6).toIso8601String()}),
      customerTicket: _customer({
        'first_response_at': _at(20).toIso8601String(),
      }),
      detectedAt: _detected,
      now: _at(65),
      driverMessages: [_note('${CustodyStrings.adminMarker} đã báo', _at(22))],
    );
    expect(both.steps[2].state, CustodyStepState.done);
    expect(both.activeStep?.kind, CustodyStepKind.recovery);
    expect(both.activeStep?.state, CustodyStepState.overdue);
  });

  test('server reminder markers are read from internal system messages', () {
    CaseMessage system(String body, DateTime at) => CaseMessage(
      id: 's-${at.millisecondsSinceEpoch}',
      caseId: 'custody-driver',
      senderId: 'driver-1',
      senderRole: 'system',
      visibility: CaseMessageVisibility.internal,
      body: body,
      createdAt: at,
    );
    final escalation = CustodyEscalation.build(
      driverTicket: _driver({'first_response_at': _at(6).toIso8601String()}),
      customerTicket: _customer(),
      detectedAt: _detected,
      now: _at(35),
      driverMessages: [
        system('${CustodyStrings.reminder30Marker} Chưa báo khách.', _at(31)),
      ],
    );
    expect(escalation.steps[2].remindedAt, _at(31));
    expect(escalation.steps[3].remindedAt, isNull);
    // Tin nhắc của hệ thống không được tính là CSKH đã liên hệ tài xế.
    expect(escalation.driverContactedAt!.isAtSameMomentAs(_at(6)), isTrue);
  });

  test('a safe verdict stops the remaining escalation steps', () {
    final safe = CustodyEscalation.build(
      driverTicket: _driver(),
      detectedAt: _detected,
      now: _at(45),
      driverMessages: [
        _note(CustodyVerdictRecord.encode(CustodyVerdict.safe, 'OK'), _at(8)),
      ],
    );
    expect(safe.resolvedSafe, isTrue);
    expect(safe.activeStep, isNull);
    expect(safe.steps[1].state, CustodyStepState.skipped);
    expect(safe.steps[2].state, CustodyStepState.skipped);
    expect(safe.steps[3].state, CustodyStepState.done);
  });

  test('order case exposes the custody driver and customer channels', () {
    final grouped = MonitoringOrderCase.groupTickets([_customer(), _driver()]);
    expect(grouped, hasLength(1));
    final orderCase = grouped.single;
    expect(orderCase.custodyDriverTicket?.id, 'custody-driver');
    expect(orderCase.custodyCustomerTicket?.id, 'custody-customer');
    expect(
      MonitoringOrderCase.classifyTicket(_driver()),
      MonitoringEventKind.lostGpsCustody,
    );
  });

  testWidgets('escalation card shows the overdue step with its actions', (
    tester,
  ) async {
    var openedCustomer = false;
    var recordedAdmin = false;
    final escalation = CustodyEscalation.build(
      driverTicket: _driver({'first_response_at': _at(6).toIso8601String()}),
      customerTicket: _customer(),
      detectedAt: _detected,
      now: _at(33),
    );
    await tester.binding.setSurfaceSize(const Size(900, 700));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SingleChildScrollView(
            child: CustodyEscalationCard(
              escalation: escalation,
              now: _at(33),
              onOpenCustomer: () => openedCustomer = true,
              onRecordAdmin: () => recordedAdmin = true,
            ),
          ),
        ),
      ),
    );

    expect(find.text('Báo khách và Admin'), findsOneWidget);
    expect(find.textContaining('quá hạn 3 phút'), findsOneWidget);
    await tester.tap(find.byKey(const Key('custody-open-customer')));
    await tester.tap(find.byKey(const Key('custody-record-admin')));
    expect(openedCustomer, isTrue);
    expect(recordedAdmin, isTrue);
    expect(tester.takeException(), isNull);
  });

  testWidgets('verdict card saves the chosen verdict and stays read-only '
      'without assignment', (tester) async {
    CustodyVerdict? saved;
    String? savedNote;
    await tester.binding.setSurfaceSize(const Size(900, 700));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    Future<void> pump({required bool canWrite}) => tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SingleChildScrollView(
            child: CustodyVerdictCard(
              key: ValueKey(canWrite),
              record: null,
              canWrite: canWrite,
              closed: false,
              onSave: (verdict, note) async {
                saved = verdict;
                savedNote = note;
              },
            ),
          ),
        ),
      ),
    );

    await pump(canWrite: false);
    expect(find.text(CustodyStrings.needAssignment), findsOneWidget);
    expect(find.byKey(const Key('custody-verdict-save')), findsNothing);

    await pump(canWrite: true);
    await tester.tap(find.byKey(const Key('custody-verdict-unreachable')));
    await tester.enterText(
      find.byKey(const Key('custody-verdict-note')),
      'Gọi 2 lần',
    );
    await tester.pump();
    await tester.tap(find.byKey(const Key('custody-verdict-save')));
    await tester.pumpAndSettle();
    expect(saved, CustodyVerdict.unreachable);
    expect(savedNote, 'Gọi 2 lần');
    expect(tester.takeException(), isNull);
  });
}
