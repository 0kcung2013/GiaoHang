import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:giaohang_mobile/features/driver/violations/driver_appeal_sheet.dart';
import 'package:giaohang_mobile/features/driver/violations/driver_violation_repository.dart';
import 'package:giaohang_mobile/features/driver/violations/driver_violations_screen.dart';
import 'package:giaohang_mobile/features/order_help/controllers/support_chat_attachment_draft.dart';
import 'package:image/image.dart' as img;
import 'package:image_picker/image_picker.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'helpers/utraffic_capture_fonts.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(prepareUtrafficCaptureFonts);

  testWidgets('appeal guide and five photos work on a small screen and retry', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(320, 568);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final repository = _AppealRepository(goodsRecovery: true)
      ..failImageAppealOnce = true;
    final image = Uint8List.fromList(
      img.encodePng(img.Image(width: 1, height: 1)),
    );
    var selectionSize = 6;
    var uploads = 0;
    final draft = SupportChatAttachmentDraft(
      contextId: 'order-1',
      prepareImage: (bytes) async => bytes,
      pickImages: () async => List.generate(
        selectionSize,
        (index) => XFile.fromData(image, name: 'minh-chung-$index.png'),
      ),
      uploadImage: (_, order) async {
        expect(order, 'order-1');
        return 'r2://media/users/driver-1/order-cargo/$order/support-chat/${++uploads}.jpg';
      },
    );
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Builder(
            builder: (context) {
              return TextButton(
                onPressed: () => showDriverAppeal(
                  context,
                  const {
                    'review_id': 'recovery-1',
                    'order_id': 'order-1',
                    'recovery': {'version': 1},
                  },
                  repository,
                  attachments: draft,
                ),
                child: const Text('Mở biểu mẫu'),
              );
            },
          ),
        ),
      ),
    );
    await tester.tap(find.text('Mở biểu mẫu'));
    await tester.pumpAndSettle();
    final guide = find.byTooltip('Hướng dẫn minh chứng');
    await tester.ensureVisible(guide);
    await tester.tap(guide);
    await tester.pumpAndSettle();
    expect(
      find.textContaining('tin nhắn xác nhận đã nhận hàng'),
      findsOneWidget,
    );
    expect(find.textContaining('niêm phong'), findsOneWidget);
    await tester.tap(find.text('Đã hiểu'));
    await tester.pumpAndSettle();

    final pick = find.text('Thêm ảnh từ thư viện');
    await tester.ensureVisible(pick);
    await tester.tap(pick);
    await tester.pumpAndSettle();
    expect(find.text('Chỉ còn chỗ cho 5 ảnh.'), findsOneWidget);
    expect(draft.images, isEmpty);
    selectionSize = 5;
    await tester.tap(pick);
    await tester.pumpAndSettle();
    expect(find.text('5/5 ảnh · Không bắt buộc'), findsOneWidget);
    final pickButton = find.ancestor(
      of: pick,
      matching: find.byWidgetPredicate((widget) => widget is OutlinedButton),
    );
    expect(tester.widget<OutlinedButton>(pickButton).onPressed, isNull);
    final remove = find.byTooltip('Bỏ ảnh 1');
    await tester.ensureVisible(remove);
    await tester.tap(remove);
    await tester.pumpAndSettle();
    expect(find.text('4/5 ảnh · Không bắt buộc'), findsOneWidget);
    selectionSize = 1;
    await tester.ensureVisible(pick);
    await tester.tap(pick);
    await tester.pumpAndSettle();

    await tester.enterText(
      find.byType(TextFormField),
      'Đối chiếu biên nhận bàn giao.',
    );
    final submit = find.widgetWithText(FilledButton, 'Gửi kháng cáo');
    await tester.ensureVisible(submit);
    await tester.pumpAndSettle();
    await tester.tap(submit);
    await tester.pumpAndSettle();
    expect(
      find.text('Chưa gửi được kháng cáo. Vui lòng thử lại.'),
      findsOneWidget,
    );
    expect(draft.images, hasLength(5));
    await tester.ensureVisible(submit);
    await tester.tap(submit);
    await tester.pumpAndSettle();
    expect(repository.submittedImages, hasLength(5));
    expect(repository.submittedReason, 'Đối chiếu biên nhận bàn giao.');
    expect(uploads, 5);
    expect(tester.takeException(), isNull);
  });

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
      expect(
        _amountBeside(Row, 'Thiệt hại đã xác minh', '800.000đ'),
        findsOneWidget,
      );
      expect(
        _amountBeside(Row, 'Khoản bổ sung 50%', '+400.000đ'),
        findsOneWidget,
      );
      expect(
        _amountBeside(Row, 'Đã cấn trừ từ COD/sự cố', '−800.000đ'),
        findsOneWidget,
      );
      expect(
        _amountBeside(Row, 'Truy thu theo quyết định', '400.000đ'),
        findsOneWidget,
      );
      expect(
        _amountBeside(Column, 'Đã trừ thêm từ ví', '300.000đ'),
        findsOneWidget,
      );
      expect(_amountBeside(Column, 'Tạm dừng thu', '100.000đ'), findsOneWidget);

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

  testWidgets('recovery appeal stays reachable on a small screen', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(320, 568);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          driverViolationRepositoryProvider.overrideWithValue(
            _AppealRepository(goodsRecovery: true),
          ),
        ],
        child: MaterialApp(
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(
              context,
            ).copyWith(textScaler: const TextScaler.linear(1.6)),
            child: child!,
          ),
          home: const DriverViolationsScreen(id: 'recovery-1'),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, 'Gửi kháng cáo'));
    await tester.pumpAndSettle();
    expect(find.byType(TextFormField), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}

Finder _amountBeside(Type layout, String label, String value) =>
    find.descendant(
      of: find
          .ancestor(of: find.text(label), matching: find.byType(layout))
          .first,
      matching: find.text(value),
    );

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
  List<String>? submittedImages;
  bool failImageAppealOnce = false;

  @override
  Future<void> appealWithImages(
    ViolationRow row, {
    required String reason,
    required List<String> proofs,
    required List<String> images,
  }) async {
    expect(row['review_id'], 'recovery-1');
    if (failImageAppealOnce) {
      failImageAppealOnce = false;
      throw StateError('Temporary failure');
    }
    submittedReason = reason;
    submittedProofs = proofs;
    submittedImages = images;
  }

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
