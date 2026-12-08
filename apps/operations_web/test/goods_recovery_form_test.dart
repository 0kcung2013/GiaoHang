import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:giaohang_domain/giaohang_domain.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:operations_web/features/goods_recovery/goods_recovery_form.dart';
import 'package:operations_web/features/goods_recovery/goods_recovery_repository.dart';

void main() {
  testWidgets('previews 150% and saves the chosen lock at a narrow viewport', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 720);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final repository = _Repository();
    RecoveryRow? saved;
    final occurred = DateTime.now().subtract(const Duration(hours: 1));

    await tester.pumpWidget(
      MaterialApp(
        theme: ThemeData.dark(),
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(
            context,
          ).copyWith(textScaler: const TextScaler.linear(1.25)),
          child: child!,
        ),
        home: Scaffold(
          body: ListView(
            padding: const EdgeInsets.all(24),
            children: [
              GoodsRecoveryForm(
                repository: repository,
                order: 'order-id',
                data: {
                  'created_at': occurred.toIso8601String(),
                  'goods_value': 800000,
                  'custodians': [
                    <String, dynamic>{
                      'id': 'driver-id',
                      'name': 'Nguyễn Minh Tâm',
                    },
                  ],
                },
                saving: false,
                onSave: (value) async => saved = value,
              ),
            ],
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Mất hoặc giao sai hàng').last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Cố ý chiếm giữ hàng').last);
    await tester.pumpAndSettle();
    final loss = find.widgetWithText(
      TextFormField,
      'Thiệt hại đã xác minh (đ)',
    );
    await tester.enterText(loss, '800000');
    await tester.pumpAndSettle();
    expect(find.text(formatVnd(1200000)), findsOneWidget);

    FocusManager.instance.primaryFocus?.unfocus();
    await tester.pumpAndSettle();
    final week = find.widgetWithText(ChoiceChip, '7 ngày');
    await tester.ensureVisible(week);
    await tester.pumpAndSettle();
    await tester.tap(week);
    await tester.pumpAndSettle();
    final reason = find.widgetWithText(
      TextFormField,
      'Căn cứ kết luận và lý do chọn biện pháp',
    );
    await tester.ensureVisible(reason);
    await tester.enterText(reason, 'Đã đối chiếu bằng chứng và giải trình.');
    final submit = find.text('Lưu đề xuất');
    await tester.ensureVisible(submit);
    await tester.tap(submit);
    expect(saved?['p_loss'], 800000);
    expect(saved?['p_points'], 10);
    expect(saved?['p_measure'], 'lock');
    expect(saved?['p_days'], 7);
    expect(tester.takeException(), isNull);
  });
}

class _Repository extends GoodsRecoveryRepository {
  _Repository()
    : super(
        SupabaseClient(
          'https://example.invalid',
          'test-key',
          authOptions: const AuthClientOptions(autoRefreshToken: false),
        ),
      );
  @override
  Future<int> driverPoints(String order, String driver) async => 2;
}
