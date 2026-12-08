import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:giaohang_mobile/features/driver/violations/driver_violation_repository.dart';
import 'package:giaohang_mobile/features/driver/violations/driver_violations_screen.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'helpers/utraffic_capture_fonts.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(prepareUtrafficCaptureFonts);

  testWidgets('driver can appeal without another photo on a short viewport', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 690);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final repository = _AppealRepository();
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          driverViolationRepositoryProvider.overrideWithValue(repository),
        ],
        child: MaterialApp(
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(
              context,
            ).copyWith(textScaler: const TextScaler.linear(1.6)),
            child: child!,
          ),
          home: const DriverViolationsScreen(id: 'review-1'),
        ),
      ),
    );
    await tester.pumpAndSettle();
    final action = find.widgetWithText(FilledButton, 'Gửi kháng cáo');
    await tester.ensureVisible(action);
    await tester.tap(action);
    await tester.pumpAndSettle();
    final field = find.widgetWithText(TextFormField, 'Lý do cần xem lại');
    await tester.enterText(
      field,
      'Vui lòng kiểm tra bằng chứng giao hàng đã lưu.',
    );
    final submit = action.last;
    await tester.ensureVisible(submit);
    await tester.tap(submit);
    await tester.pumpAndSettle();
    expect(
      repository.submittedReason,
      'Vui lòng kiểm tra bằng chứng giao hàng đã lưu.',
    );
    expect(repository.submittedProofs, isEmpty);
    expect(find.text('Đang xem xét kháng cáo'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'driver sees partial collection and can withdraw a goods appeal',
    (tester) async {
      tester.view.physicalSize = const Size(390, 690);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final repository = _AppealRepository(goodsRecovery: true)
        ..submittedReason = 'Đề nghị đối chiếu biên bản bàn giao.';
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            driverViolationRepositoryProvider.overrideWithValue(repository),
          ],
          child: const MaterialApp(
            home: DriverViolationsScreen(id: 'recovery-1'),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Thiệt hại đã xác minh · 800.000đ'), findsOneWidget);
      expect(find.text('Khoản bổ sung 50% · +400.000đ'), findsOneWidget);
      expect(find.text('Đã cấn trừ từ COD/sự cố · −800.000đ'), findsOneWidget);
      expect(find.text('Phải thu thêm · 400.000đ'), findsOneWidget);
      expect(find.text('Đã trừ thêm từ ví · 300.000đ'), findsOneWidget);
      expect(find.text('Tạm dừng thu · 100.000đ'), findsOneWidget);

      final withdraw = find.text('Rút kháng cáo');
      await tester.ensureVisible(withdraw);
      await tester.pumpAndSettle();
      await tester.tap(withdraw);
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(FilledButton, 'Rút kháng cáo'));
      await tester.pumpAndSettle();
      expect(repository.withdrawn, isTrue);
      expect(find.text('Đã rút kháng cáo'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );
}

class _AppealRepository extends DriverViolationRepository {
  _AppealRepository({this.goodsRecovery = false})
    : super(
        SupabaseClient(
          'https://example.invalid',
          'test-key',
          authOptions: const AuthClientOptions(autoRefreshToken: false),
        ),
      );

  final bool goodsRecovery;
  bool withdrawn = false;
  String? submittedReason;
  List<String>? submittedProofs;

  @override
  Future<({List<ViolationRow> items, int points, int total})> fetch({
    String? id,
    int offset = 0,
  }) async => (
    points: 2,
    total: 1,
    items: [
      {
        'review_id': 'review-1',
        'tracking_code': 'GH-1042',
        'active': true,
        'points': 2,
        'reason': 'Đã xác minh phản ánh về tình trạng kiện hàng.',
        'can_appeal': submittedReason == null,
        'expires_at': '2026-12-02T09:30:00Z',
        if (submittedReason != null)
          'appeal_state': withdrawn ? 'withdrawn' : 'pending',
        if (submittedReason != null) 'appeal_reason': submittedReason,
        if (goodsRecovery)
          'recovery': <String, dynamic>{
            'category': 'appropriation',
            'measure': 'lock',
            'gross_amount': 1200000,
            'amount_due': 400000,
            'amount_collected': 300000,
            'amount_refunded': 0,
            'covered_amount': 800000,
            'remaining_lock_seconds': 3600,
          },
        if (goodsRecovery) 'loss_amount': 800000,
      },
    ],
  );

  @override
  Future<void> appeal({
    required String id,
    required String reason,
    required List<String> proofs,
  }) async {
    submittedReason = reason;
    submittedProofs = proofs;
  }

  @override
  Future<void> changeRecovery(
    ViolationRow row,
    String action, {
    String? reason,
    List<String> proofs = const [],
  }) async {
    expect(action, 'withdraw');
    withdrawn = true;
  }
}
