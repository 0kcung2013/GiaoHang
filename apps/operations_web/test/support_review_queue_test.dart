import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:operations_web/features/support_reviews/review_decision_dialog.dart';
import 'package:operations_web/features/support_reviews/support_review_repository.dart';
import 'package:operations_web/features/support_reviews/support_reviews_screen.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'helpers/admin_test_fixtures.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(loadAdminTestFonts);

  testWidgets(
    'three star case renders and appeal scope refreshes the server scope',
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
      expect(find.text('Mô hình 3D'), findsNothing);
      expect(find.byKey(const Key('review-view-switch')), findsNothing);
      expect(find.text('GH-1042'), findsOneWidget);
      expect(find.text('3★'), findsWidgets);
      await tester.tap(find.text('GH-1042'));
      await tester.pumpAndSettle();
      expect(find.text('Ghi chú & Lịch sử'), findsOneWidget);
      expect(find.text('Xem đơn'), findsOneWidget);
      await tester.tap(find.byTooltip('Đóng'));
      await tester.pumpAndSettle();
      expect(find.text('Ghi chú & Lịch sử'), findsNothing);
      expect(find.text('Chọn một hồ sơ đánh giá xấu để xử lý'), findsOneWidget);
      await tester.tap(find.byKey(const Key('support-review-scope')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Kháng cáo'));
      await tester.pumpAndSettle();
      expect(repository.lastScope, 'appeals');
      expect(find.text('Đang xem xét kháng cáo'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('completed review shows its audit reason in detail timeline', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1440, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    const reason = 'Đã đối chiếu mốc và bằng chứng bàn giao.';
    final detail = {
      ..._QueueRepository._review,
      'state': 'closed',
      'outcome': 'confirmed',
      'points': 2,
      'reason': reason,
      'events': [
        {
          'action': 'conclude',
          'actor_name': 'Chăm sóc khách hàng',
          'created_at': '2026-11-25T05:47:00Z',
          'detail': {
            'reason': reason,
            'from_state': 'investigating',
            'to_state': 'closed',
            'to_points': 2,
          },
        },
      ],
    };
    final repository = (await tester.runAsync(
      () async => _QueueRepository(detail: detail),
    ))!;
    addTearDown(repository.client.dispose);
    await tester.pumpWidget(
      MaterialApp(home: SupportReviewsScreen(repository: repository)),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('GH-1042'));
    await tester.pumpAndSettle();

    final timeline = find.text('Ghi chú & Lịch sử');
    await tester.ensureVisible(timeline);
    expect(tester.takeException(), isNull);
    expect(find.text('Lưu kết luận · Chăm sóc khách hàng'), findsOneWidget);
    expect(find.widgetWithText(SelectableText, reason), findsOneWidget);
    expect(find.text('Điểm: — → 2'), findsOneWidget);
    expect(find.text('Đang xác minh → Đã kết luận'), findsOneWidget);
  });

  testWidgets(
    'empty repository renders redesigned queue and detail empty states',
    (tester) async {
      tester.view.physicalSize = const Size(1440, 900);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final repository = _QueueRepository(empty: true);
      await tester.pumpWidget(
        MaterialApp(home: SupportReviewsScreen(repository: repository)),
      );
      await tester.pumpAndSettle();

      expect(find.text('Không có đánh giá phù hợp'), findsOneWidget);
      expect(find.text('Xóa bộ lọc'), findsOneWidget);
      expect(find.text('Chọn một hồ sơ đánh giá xấu để xử lý'), findsOneWidget);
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

  testWidgets(
    'Bad review case header opens demo simulated call and saves internal call log',
    (tester) async {
      tester.view.physicalSize = const Size(1440, 900);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final repository = _QueueRepository(
        detail: {
          ..._QueueRepository._review,
          'mine': true,
          'sender_name': 'Dat65',
          'sender_phone': '0987654321',
          'recipient_name': 'dat dat',
          'recipient_phone': '0909111222',
        },
      );
      await tester.pumpWidget(
        MaterialApp(home: SupportReviewsScreen(repository: repository)),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('GH-1042'));
      await tester.pumpAndSettle();

      expect(
        find.byKey(const Key('review-call-customer-button')),
        findsOneWidget,
      );
      expect(
        find.byKey(const Key('review-call-driver-button')),
        findsOneWidget,
      );
      expect(find.text('0987654321'), findsOneWidget);
      expect(find.text('0909111222'), findsOneWidget);

      await tester.tap(find.byKey(const Key('review-call-driver-button')));
      await tester.pump();
      expect(
        find.byKey(const Key('support-simulated-call-dialog')),
        findsOneWidget,
      );
      expect(find.text('Đang đổ chuông...'), findsOneWidget);

      // Bắt máy, kiểm tra Giữ máy + Bàn phím số DTMF, rồi kết thúc và lưu nhật ký.
      await tester.tap(find.byKey(const Key('simulated-call-connect-now')));
      await tester.pump();
      expect(find.textContaining('Đang kết nối'), findsOneWidget);

      await tester.tap(find.byKey(const Key('simulated-call-hold')));
      await tester.pump();
      expect(find.textContaining('Đang giữ máy'), findsOneWidget);

      await tester.tap(find.byKey(const Key('simulated-call-keypad-toggle')));
      await tester.pump();
      expect(find.byKey(const Key('simulated-call-keypad')), findsOneWidget);

      await tester.tap(find.byKey(const Key('simulated-call-hangup')));
      await tester.pumpAndSettle();
      await tester.enterText(
        find.byKey(const Key('simulated-call-note-field')),
        'Tài xế xác nhận đã giao tận tay lúc 09:35.',
      );
      await tester.tap(find.byKey(const Key('simulated-call-save-note')));
      await tester.pumpAndSettle();

      expect(
        find.byKey(const Key('support-simulated-call-dialog')),
        findsNothing,
      );
      expect(repository.lastUpdateAction, 'state');
      expect(repository.lastUpdateValues?['p_value'], 'investigating');
      expect(
        repository.lastUpdateValues?['p_reason'],
        contains('0909111222'),
      );
      expect(
        repository.lastUpdateValues?['p_reason'],
        contains('Tài xế xác nhận đã giao tận tay lúc 09:35.'),
      );
      expect(tester.takeException(), isNull);
    },
  );
}

class _QueueRepository extends SupportReviewRepository {
  _QueueRepository({this.detail = _review, this.empty = false})
    : super(
        SupabaseClient(
          'https://example.invalid',
          'test-key',
          authOptions: const AuthClientOptions(autoRefreshToken: false),
          httpClient: MockClient(
            (_) async => http.Response(
              '[]',
              200,
              headers: {'content-type': 'application/json'},
            ),
          ),
        ),
      );

  final ReviewRow detail;
  final bool empty;
  String? lastScope;
  String? lastUpdateAction;
  ReviewRow? lastUpdateValues;
  static const _review = {
    'review_id': 'review-1',
    'order_id': 'order-1',
    'rating': 3,
    'tracking_code': 'GH-1042',
    'direction': 'customer_to_driver',
    'sender_name': 'Khách hàng',
    'recipient_name': 'Tài xế',
    'comment': 'Kiện hàng cần đối chiếu',
    'state': 'investigating',
    'category': 'missing_goods',
    'created_at': '2026-11-18T02:30:00Z',
  };

  @override
  Future<ReviewRow?> fetch(String id) async => detail;

  @override
  Future<void> update(
    ReviewRow item,
    String action, [
    ReviewRow values = const {},
  ]) async {
    lastUpdateAction = action;
    lastUpdateValues = values;
  }

  @override
  Future<ReviewPage> list(ReviewRow filters) async {
    lastScope = filters['p_scope'] as String;
    if (empty) {
      return (
        total: 0,
        scopes: const {'active': 0, 'mine': 0, 'closed': 0, 'appeals': 0},
        items: const <ReviewRow>[],
      );
    }
    return (
      total: 1,
      scopes: const {'active': 1, 'mine': 1, 'closed': 0, 'appeals': 1},
      items: [
        {..._review, if (lastScope == 'appeals') 'appeal_state': 'pending'},
      ],
    );
  }
}
