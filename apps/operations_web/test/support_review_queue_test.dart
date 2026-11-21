import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:operations_web/features/support_reviews/review_decision_dialog.dart';
import 'package:operations_web/features/support_reviews/support_review_repository.dart';
import 'package:operations_web/features/support_reviews/support_reviews_screen.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'helpers/admin_test_fixtures.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(loadAdminTestFonts);

  testWidgets(
    'three star case renders and appeal tab refreshes the server scope',
    (tester) async {
      tester.view.physicalSize = const Size(1440, 900);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final repository = _QueueRepository();
      await tester.pumpWidget(
        MaterialApp(home: SupportReviewsScreen(repository: repository)),
      );
      await tester.pumpAndSettle();
      expect(find.text('3/5 sao · GH-1042'), findsOneWidget);
      await tester.tap(find.text('Kháng cáo · 1'));
      await tester.pumpAndSettle();
      expect(repository.lastScope, 'appeals');
      expect(find.text('Đang xem xét kháng cáo'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('charge preview shows the debt before committing the decision', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1280, 640);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    ReviewRow? saved;
    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) => Scaffold(
            body: TextButton(
              onPressed: () => showDialog<bool>(
                context: context,
                builder: (_) => ReviewDecisionDialog(
                  item: const {
                    'tracking_code': 'GH-1042',
                    'category': 'missing_goods',
                    'goods_value': 150000,
                    'direction': 'customer_to_driver',
                    'wallet': {'balance': 50000, 'held': 0, 'credited': 0},
                  },
                  save: (fields) async {
                    saved = fields;
                  },
                ),
              ),
              child: const Text('Mở kết luận'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Mở kết luận'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Kết quả'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Xác nhận phản ánh').last);
    await tester.pumpAndSettle();
    final responsibility = find.text('Đã xác minh tài xế chịu trách nhiệm');
    await tester.ensureVisible(responsibility);
    await tester.tap(responsibility);
    await tester.pumpAndSettle();
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Kết luận và căn cứ đã xác minh'),
      'Đã đối chiếu mốc và bằng chứng bàn giao.',
    );
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Điểm vi phạm (0 nếu miễn)'),
      '2',
    );
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Thiệt hại đã xác minh (₫)'),
      '150000',
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Xem bồi hoàn'));
    await tester.pumpAndSettle();
    expect(saved, isNull);
    expect(find.text('Ví khả dụng: 50.000 ₫ → -100.000 ₫'), findsOneWidget);
    await tester.tap(find.text('Xác nhận và lưu'));
    await tester.pumpAndSettle();
    expect(saved?['p_loss'], 150000);
    expect(saved?['p_balance'], 50000);
  });
}

class _QueueRepository extends SupportReviewRepository {
  _QueueRepository()
    : super(
        SupabaseClient(
          'https://example.invalid',
          'test-key',
          authOptions: const AuthClientOptions(autoRefreshToken: false),
        ),
      );

  String? lastScope;

  @override
  Future<ReviewPage> list(ReviewRow filters) async {
    lastScope = filters['p_scope'] as String;
    return (
      total: 1,
      scopes: const {'active': 1, 'appeals': 1},
      items: [
        {
          'review_id': 'review-1',
          'rating': 3,
          'tracking_code': 'GH-1042',
          'direction': 'customer_to_driver',
          'sender_name': 'Khách hàng',
          'recipient_name': 'Tài xế',
          'comment': 'Kiện hàng cần đối chiếu',
          'state': 'investigating',
          'category': 'missing_goods',
          if (lastScope == 'appeals') 'appeal_state': 'pending',
          'created_at': '2026-11-18T02:30:00Z',
        },
      ],
    );
  }
}
