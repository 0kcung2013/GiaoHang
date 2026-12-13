import 'package:giaohang_mobile/core/models/order_model.dart';
import 'package:giaohang_mobile/features/driver/cancellation/data/driver_cancellation_repository.dart';
import 'package:giaohang_mobile/features/driver/screens/navigation/data/driver_delivery_arrival_repository.dart';
import 'package:giaohang_mobile/features/driver/screens/navigation/utils/driver_delivery_arrival_strings.dart';
import 'package:giaohang_mobile/features/risk_reports/data/risk_report_repository.dart';
import 'package:giaohang_mobile/features/risk_reports/widgets/risk_report_sheet.dart';
import 'package:giaohang_mobile/features/risk_reports/utils/risk_report_strings.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:giaohang_domain/giaohang_domain.dart';

void main() {
  testWidgets(
    'driver contact report clearly includes a return request and requires call evidence',
    (tester) async {
      final repository = _FakeRepository();
      await _pumpLauncher(
        tester,
        repository: repository,
        role: RiskReporterRole.driver,
        initialCategory: RiskCategory.contactIssue,
        initialMessageIds: const ['selected-driver-message'],
      );
      await tester.tap(find.text('Mở báo cáo'));
      await tester.pumpAndSettle();
      expect(find.text(RiskReportStrings.recipientReturnTitle), findsOneWidget);
      expect(find.text('Thêm ảnh cuộc gọi'), findsOneWidget);
      await tester.enterText(
        find.byType(TextField),
        'Khách không nghe máy sau ba lần gọi.',
      );
      await tester.tap(find.text(RiskReportStrings.sendRecipientReturn));
      await tester.pumpAndSettle();
      expect(find.text('Xác nhận yêu cầu'), findsNothing);
      expect(repository.submitCalls, 0);
      expect(find.textContaining('Thêm ảnh lịch sử'), findsOneWidget);
      await tester.ensureVisible(find.text(RiskReportStrings.otherIncident));
      await tester.tap(find.text(RiskReportStrings.otherIncident));
      await tester.pumpAndSettle();
      expect(find.text(RiskReportStrings.driverIncidentTitle), findsOneWidget);
      expect(find.text('Khách không nghe máy sau ba lần gọi.'), findsOneWidget);
      expect(find.text('Thêm ảnh'), findsOneWidget);
      expect(find.text('Thêm ảnh cuộc gọi'), findsNothing);
      expect(find.text('Xác nhận báo cáo'), findsNothing);
      await tester.tap(find.text(RiskReportStrings.sendIncident));
      await tester.pumpAndSettle();
      expect(repository.submitCalls, 1);
      expect(repository.lastDraft?.category, RiskCategory.other);
      expect(repository.lastDraft?.messageIds, ['selected-driver-message']);
      expect(
        repository.lastDraft?.description,
        'Khách không nghe máy sau ba lần gọi.',
      );
    },
  );
  testWidgets('completes three steps and shows the report reference', (
    tester,
  ) async {
    final repository = _FakeRepository();
    await _pumpLauncher(
      tester,
      repository: repository,
      initialMessageIds: const ['selected-customer-message'],
    );

    await tester.tap(find.text('Mở báo cáo'));
    await tester.pumpAndSettle();
    expect(find.text('Báo cáo sự cố'), findsOneWidget);
    expect(find.text('Chọn vấn đề'), findsOneWidget);

    await tester.ensureVisible(find.text('Vấn đề an toàn'));
    await tester.tap(find.text('Vấn đề an toàn'));
    await tester.tap(find.text('Tiếp tục'));
    await tester.pumpAndSettle();
    expect(find.text('Thêm thông tin'), findsOneWidget);
    expect(find.text('Thêm ảnh'), findsOneWidget);
    expect(find.text('Gửi vị trí hiện tại'), findsOneWidget);
    expect(find.text('Chọn tin nhắn liên quan'), findsNothing);

    await tester.enterText(
      find.byType(TextField),
      'Khu vực giao hàng không an toàn.',
    );
    await tester.ensureVisible(find.text('Tiếp tục'));
    await tester.tap(find.text('Tiếp tục'));
    await tester.pumpAndSettle();
    expect(find.text('Xác nhận báo cáo'), findsOneWidget);
    expect(find.text('Khu vực giao hàng không an toàn.'), findsOneWidget);

    await tester.ensureVisible(find.text('Gửi cho CSKH'));
    await tester.tap(find.text('Gửi cho CSKH'));
    await tester.pumpAndSettle();
    expect(repository.submitCalls, 1);
    expect(repository.lastDraft?.messageIds, ['selected-customer-message']);
    expect(find.text('Mã báo cáo: report-123'), findsOneWidget);
  });

  testWidgets('back keeps selected reason and description', (tester) async {
    await _pumpLauncher(tester, repository: _FakeRepository());
    await tester.tap(find.text('Mở báo cáo'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Vấn đề an toàn'));
    await tester.tap(find.text('Vấn đề an toàn'));
    await tester.tap(find.text('Tiếp tục'));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byType(TextField),
      'Khu vực giao hàng không an toàn.',
    );
    await tester.tap(find.text('Quay lại'));
    await tester.pumpAndSettle();

    final selected = tester.widget<Semantics>(
      find.byKey(const ValueKey('risk-option-safety')),
    );
    expect(selected.properties.selected, isTrue);
    await tester.tap(find.text('Tiếp tục'));
    await tester.pumpAndSettle();
    expect(find.text('Khu vực giao hàng không an toàn.'), findsOneWidget);
  });

  testWidgets('fits a compact screen with large text', (tester) async {
    tester.view.physicalSize = const Size(375, 667);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await _pumpLauncher(
      tester,
      repository: _FakeRepository(),
      textScaler: const TextScaler.linear(1.6),
    );
    await tester.tap(find.text('Mở báo cáo'));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(find.text('Báo cáo sự cố'), findsOneWidget);
  });

  testWidgets('driver delivery report shows elapsed and remaining wait time out of 10 minutes', (
    tester,
  ) async {
    final serverNow = DateTime.utc(2026, 12, 10, 10, 3, 20);
    final arrivedAt = DateTime.utc(2026, 12, 10, 10, 0, 0);
    final deliveryArrivalRepo = DriverDeliveryArrivalRepository(
      invoke: (_, _) async => {
        'delivery_arrived_at': arrivedAt.toIso8601String(),
        'server_now': serverNow.toIso8601String(),
        'can_report_recipient': false,
      },
    );

    await _pumpLauncher(
      tester,
      repository: _FakeRepository(),
      role: RiskReporterRole.driver,
      initialCategory: RiskCategory.contactIssue,
      deliveryArrivalRepository: deliveryArrivalRepo,
    );
    await tester.tap(find.text('Mở báo cáo'));
    await tester.pumpAndSettle();

    expect(find.text(RiskReportStrings.deliveryWaitTitle), findsOneWidget);
    expect(find.text('Đã chờ 03:20 / 10:00'), findsOneWidget);
    expect(find.text('Còn 06:40'), findsOneWidget);
  });

  testWidgets('driver delivery report shows ready state once 10 minutes have elapsed', (
    tester,
  ) async {
    final serverNow = DateTime.utc(2026, 12, 10, 10, 11, 0);
    final arrivedAt = DateTime.utc(2026, 12, 10, 10, 0, 0);
    final deliveryArrivalRepo = DriverDeliveryArrivalRepository(
      invoke: (_, _) async => {
        'delivery_arrived_at': arrivedAt.toIso8601String(),
        'server_now': serverNow.toIso8601String(),
        'can_report_recipient': true,
      },
    );

    await _pumpLauncher(
      tester,
      repository: _FakeRepository(),
      role: RiskReporterRole.driver,
      initialCategory: RiskCategory.contactIssue,
      deliveryArrivalRepository: deliveryArrivalRepo,
    );
    await tester.tap(find.text('Mở báo cáo'));
    await tester.pumpAndSettle();

    expect(find.text(RiskReportStrings.deliveryWaitTitle), findsOneWidget);
    expect(find.text('Đã chờ 10:00 / 10:00'), findsOneWidget);
    expect(find.text(RiskReportStrings.waitReadyBadge), findsOneWidget);
  });

  testWidgets('driver delivery report reminds driver to confirm arrival if not arrived yet', (
    tester,
  ) async {
    final serverNow = DateTime.utc(2026, 12, 10, 10, 0, 0);
    final deliveryArrivalRepo = DriverDeliveryArrivalRepository(
      invoke: (_, _) async => {
        'delivery_arrived_at': null,
        'server_now': serverNow.toIso8601String(),
        'can_report_recipient': false,
      },
    );

    await _pumpLauncher(
      tester,
      repository: _FakeRepository(),
      role: RiskReporterRole.driver,
      initialCategory: RiskCategory.contactIssue,
      deliveryArrivalRepository: deliveryArrivalRepo,
    );
    await tester.tap(find.text('Mở báo cáo'));
    await tester.pumpAndSettle();

    expect(find.text(DriverDeliveryArrivalStrings.arrivalRequired), findsOneWidget);
  });

  testWidgets('driver pickup report shows elapsed and remaining wait time out of 10 minutes', (
    tester,
  ) async {
    final serverNow = DateTime.utc(2026, 12, 10, 10, 4, 15);
    final arrivedAt = DateTime.utc(2026, 12, 10, 10, 0, 0);
    final cancellationRepo = DriverCancellationRepository(
      invoke: (_, _) async => {
        'status': 'picking_up',
        'pickup_confirmed': false,
        'pickup_arrived_at': arrivedAt.toIso8601String(),
        'server_now': serverNow.toIso8601String(),
      },
    );

    await _pumpLauncher(
      tester,
      repository: _FakeRepository(),
      role: RiskReporterRole.driver,
      order: _order.copyWith(status: 'picking_up', pickupArrivedAt: arrivedAt),
      cancellationRepository: cancellationRepo,
    );
    await tester.tap(find.text('Mở báo cáo'));
    await tester.pumpAndSettle();

    expect(find.text(RiskReportStrings.pickupWaitTitle), findsOneWidget);
    expect(find.text('Đã chờ 04:15 / 10:00'), findsOneWidget);
    expect(find.text('Còn 05:45'), findsOneWidget);
  });
}

Future<void> _pumpLauncher(
  WidgetTester tester, {
  required ParticipantRiskReportRepository repository,
  TextScaler textScaler = TextScaler.noScaling,
  RiskReporterRole role = RiskReporterRole.customer,
  RiskCategory? initialCategory,
  List<String> initialMessageIds = const [],
  OrderModel? order,
  DriverDeliveryArrivalRepository? deliveryArrivalRepository,
  DriverCancellationRepository? cancellationRepository,
}) async {
  await tester.pumpWidget(
    MaterialApp(
      home: MediaQuery(
        data: MediaQueryData(textScaler: textScaler),
        child: _Launcher(
          repository: repository,
          role: role,
          initialCategory: initialCategory,
          initialMessageIds: initialMessageIds,
          order: order ?? _order,
          deliveryArrivalRepository: deliveryArrivalRepository,
          cancellationRepository: cancellationRepository,
        ),
      ),
    ),
  );
}

class _Launcher extends StatefulWidget {
  const _Launcher({
    required this.repository,
    this.role = RiskReporterRole.customer,
    this.initialCategory,
    required this.initialMessageIds,
    required this.order,
    this.deliveryArrivalRepository,
    this.cancellationRepository,
  });

  final ParticipantRiskReportRepository repository;
  final RiskReporterRole role;
  final RiskCategory? initialCategory;
  final List<String> initialMessageIds;
  final OrderModel order;
  final DriverDeliveryArrivalRepository? deliveryArrivalRepository;
  final DriverCancellationRepository? cancellationRepository;

  @override
  State<_Launcher> createState() => _LauncherState();
}

class _LauncherState extends State<_Launcher> {
  RiskReportSubmissionResult? result;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Center(
        child: result == null
            ? TextButton(
                onPressed: () async {
                  final value = await showRiskReportSheet(
                    context,
                    order: widget.order,
                    role: widget.role,
                    initialCategory: widget.initialCategory,
                    initialMessageIds: widget.initialMessageIds,
                    initialLatitude: widget.role == RiskReporterRole.driver
                        ? 10.7
                        : null,
                    initialLongitude: widget.role == RiskReporterRole.driver
                        ? 106.6
                        : null,
                    repository: widget.repository,
                    deliveryArrivalRepository: widget.deliveryArrivalRepository,
                    cancellationRepository: widget.cancellationRepository,
                  );
                  if (mounted) setState(() => result = value);
                },
                child: const Text('Mở báo cáo'),
              )
            : Text('Mã báo cáo: ${result!.reportId}'),
      ),
    );
  }
}

class _FakeRepository implements ParticipantRiskReportRepository {
  int submitCalls = 0;
  ParticipantRiskReportDraft? lastDraft;

  @override
  Future<RiskReportSubmissionResult> submit(
    ParticipantRiskReportDraft draft, {
    RiskReportProgressCallback? onProgress,
  }) async {
    submitCalls += 1;
    lastDraft = draft;
    onProgress?.call(RiskReportSubmissionPhase.checkingDuplicate);
    onProgress?.call(RiskReportSubmissionPhase.processingImages);
    onProgress?.call(RiskReportSubmissionPhase.uploadingImages);
    onProgress?.call(RiskReportSubmissionPhase.sendingReport);
    return const RiskReportSubmissionResult(
      reportId: 'report-123',
      status: RiskStatus.open,
    );
  }
}

final _order = OrderModel(
  id: 'order-1',
  customerId: 'customer-1',
  driverId: 'driver-1',
  status: 'delivering',
  pickupAddress: 'Điểm lấy hàng',
  pickupLat: 10.7,
  pickupLng: 106.6,
  deliveryAddress: 'Điểm giao hàng',
  deliveryLat: 10.8,
  deliveryLng: 106.7,
  createdAt: DateTime(2026),
  trackingCode: 'GH123',
  deliveryFee: 30000,
  serviceType: 'standard',
  paymentMethod: 'cash',
  updatedAt: DateTime(2026),
);
