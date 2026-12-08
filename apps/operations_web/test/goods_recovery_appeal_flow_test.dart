import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:operations_web/features/goods_recovery/goods_recovery_case_panel.dart';
import 'package:operations_web/features/goods_recovery/goods_recovery_repository.dart';

void main() {
  testWidgets(
    'support submits evidence and admin then approves the proposed refund',
    (tester) async {
      tester.view.physicalSize = const Size(430, 840);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final commands = <(String, RecoveryRow)>[];
      Future<void> change(String action, RecoveryRow values) async =>
          commands.add((action, values));

      Future<void> open({required bool admin, RecoveryRow? proposal}) =>
          tester.pumpWidget(
            MaterialApp(
              home: Scaffold(
                body: ListView(
                  padding: const EdgeInsets.all(20),
                  children: [
                    GoodsRecoveryCasePanel(
                      edit: null,
                      busy: false,
                      change: change,
                      data: {
                        'admin': admin,
                        'actor': admin ? 'admin' : 'support',
                        'case': <String, dynamic>{
                          'approved_at': '2026-12-08T04:00:00Z',
                          'appeal_state': 'pending',
                          'appeal_reason':
                              'Đề nghị kiểm tra biên bản đã bàn giao.',
                          'appeal_at': '2026-12-08T04:10:00Z',
                          'appeal_proofs': <String>[],
                          if (proposal != null)
                            'appeal_reviewed_at': '2026-12-08T04:20:00Z',
                          'created_by': 'support',
                          'driver_name': 'Tài xế thử',
                          'category': 'missing',
                          'reason': 'Báo cáo thiếu hàng.',
                          'gross_amount': 300000,
                          'loss_amount': 300000,
                          'covered_amount': 0,
                          'amount_due': 300000,
                          'amount_collected': 300000,
                          'amount_refunded': 0,
                          'points': 2,
                          'lock_days': 0,
                          'measure': 'warning',
                        },
                        'events': [
                          if (proposal != null)
                            <String, dynamic>{
                              'action': 'appeal_review',
                              'detail': proposal,
                            },
                        ],
                      },
                    ),
                  ],
                ),
              ),
            ),
          );

      await open(admin: true);
      await tester.pumpAndSettle();
      expect(find.text('Duyệt kháng cáo'), findsNothing);

      await open(admin: false);
      await tester.pumpAndSettle();
      final review = find.text('Xử lý kháng cáo');
      await tester.ensureVisible(review);
      await tester.pumpAndSettle();
      await tester.tap(review);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Giữ nguyên quyết định').last);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Hủy quyết định truy thu').last);
      await tester.pumpAndSettle();
      final note = find.widgetWithText(TextFormField, 'Lý do quyết định');
      await tester.enterText(note, 'Biên bản xác nhận đã bàn giao đủ hàng.');
      await tester.tap(find.text('Gửi Admin duyệt'));
      await tester.pumpAndSettle();
      expect(commands.single.$1, 'appeal_review');
      expect(commands.single.$2['p_outcome'], 'revoked');

      await open(
        admin: true,
        proposal: {
          'outcome': 'revoked',
          'reason': commands.single.$2['p_reason'],
        },
      );
      await tester.pumpAndSettle();
      final approve = find.text('Duyệt kháng cáo');
      await tester.ensureVisible(approve);
      await tester.pumpAndSettle();
      await tester.tap(approve);
      await tester.pumpAndSettle();
      expect(
        find.text('Biên bản xác nhận đã bàn giao đủ hàng.').last,
        findsOneWidget,
      );
      await tester.tap(find.text('Lưu kết quả'));
      await tester.pumpAndSettle();
      expect(commands.last.$1, 'revoked');
      expect(tester.takeException(), isNull);
    },
  );
}
