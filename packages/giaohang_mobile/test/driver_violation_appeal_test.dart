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
}

class _AppealRepository extends DriverViolationRepository {
  _AppealRepository()
    : super(
        SupabaseClient(
          'https://example.invalid',
          'test-key',
          authOptions: const AuthClientOptions(autoRefreshToken: false),
        ),
      );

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
        if (submittedReason != null) 'appeal_state': 'pending',
        if (submittedReason != null) 'appeal_reason': submittedReason,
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
}
