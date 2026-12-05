import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:operations_web/features/discounts/data/delivery_coupon_repository.dart';
import 'package:operations_web/features/discounts/screens/delivery_coupons_screen.dart';
import 'package:operations_web/features/support/widgets/support_workspace_theme.dart';
import 'package:operations_web/features/support_reviews/twin/review_hud_theme.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

void main() {
  Future<void> chooseAction(WidgetTester tester, String label) async {
    await tester.tap(find.byTooltip('Thao tác'));
    await tester.pumpAndSettle();
    await tester.tap(find.text(label).last);
    await tester.pumpAndSettle();
  }

  testWidgets(
    'creates, pauses, edits and confirms deletion of an unused coupon',
    (tester) async {
      final repository = _Repository();
      tester.view.physicalSize = const Size(1200, 860);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(body: DeliveryCouponsScreen(repository: repository)),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Chưa có mã giảm giá.'), findsOneWidget);
      await tester.tap(find.text('Tạo mã'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextFormField).first, 'giao5k');
      await tester.tap(find.widgetWithText(FilledButton, 'Tạo mã').last);
      await tester.pumpAndSettle();
      expect(repository.coupon?['code'], 'GIAO5K');
      expect(repository.coupon?['discount_value'], 5000);
      expect(find.text('GIAO5K'), findsOneWidget);
      await chooseAction(tester, 'Tạm dừng');
      expect(repository.coupon?['enabled'], false);

      await chooseAction(tester, 'Chỉnh sửa');
      final form = find.byType(AlertDialog);
      expect(
        find.descendant(of: form, matching: find.text('GIAO5K')),
        findsOneWidget,
      );
      await tester.enterText(find.byType(TextFormField).first, 'giao8k');
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Mức giảm (đ)'),
        '8000',
      );
      await tester.tap(find.text('Lưu thay đổi'));
      await tester.pumpAndSettle();
      expect(find.text('GIAO8K'), findsOneWidget);
      expect(repository.coupon?['discount_value'], 8000);
      expect(repository.coupon?['enabled'], false);

      await chooseAction(tester, 'Xóa mã');
      expect(find.text('Xóa mã GIAO8K?'), findsOneWidget);
      await tester.tap(find.text('Hủy'));
      await tester.pumpAndSettle();
      expect(find.text('GIAO8K'), findsOneWidget);
      await chooseAction(tester, 'Xóa mã');
      await tester.tap(find.widgetWithText(FilledButton, 'Xóa mã'));
      await tester.pumpAndSettle();
      expect(repository.coupon, isNull);
      expect(find.text('Chưa có mã giảm giá.'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('explains a missing migration and keeps the coupon draft', (
    tester,
  ) async {
    final repository = _Repository(
      failure: const PostgrestException(
        message: 'Could not find the function in the schema cache',
        code: 'PGRST202',
      ),
    );
    tester.view.physicalSize = const Size(1200, 860);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(body: DeliveryCouponsScreen(repository: repository)),
      ),
    );
    await tester.pumpAndSettle();
    const error = 'Máy chủ chưa được cập nhật tính năng Mã giảm giá.';
    expect(find.text(error), findsOneWidget);

    await tester.tap(find.text('Tạo mã'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextFormField).first, 'GIAM5000');
    await tester.tap(find.widgetWithText(FilledButton, 'Tạo mã').last);
    await tester.pumpAndSettle();

    final dialog = find.byType(AlertDialog);
    expect(
      find.descendant(of: dialog, matching: find.text(error)),
      findsOneWidget,
    );
    expect(
      find.descendant(of: dialog, matching: find.text('GIAM5000')),
      findsOneWidget,
    );
    expect(repository.coupon, isNull);
  });

  testWidgets('coupon actions are legible in the Admin workspace theme', (
    tester,
  ) async {
    final repository = _Repository();
    await repository.create({
      'p_code': 'GIAO5K',
      'p_discount_type': 'fixed',
      'p_discount_value': 5000,
      'p_total_limit': 100,
      'p_starts_at': '2020-01-01T00:00:00Z',
      'p_ends_at': '2099-01-01T00:00:00Z',
    });
    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) => Theme(
            data: reviewHudThemeData(supportWorkspaceTheme(context)),
            child: Scaffold(
              body: DeliveryCouponsScreen(repository: repository),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Thao tác'));
    await tester.pumpAndSettle();

    for (final label in ['Chỉnh sửa', 'Tạm dừng', 'Xóa mã']) {
      final finder = find.text(label);
      final context = tester.element(finder);
      final foreground =
          tester.widget<Text>(finder).style?.color ??
          DefaultTextStyle.of(context).style.color!;
      final background = context
          .findAncestorWidgetOfExactType<Material>()!
          .color!;
      final luminances = [
        foreground.computeLuminance(),
        background.computeLuminance(),
      ]..sort();
      expect(
        (luminances.last + 0.05) / (luminances.first + 0.05),
        greaterThanOrEqualTo(4.5),
        reason: label,
      );
    }
  });

  testWidgets(
    'keeps long coupon cells readable and protects history on compact screens',
    (tester) async {
      final repository = _Repository();
      const code = 'RAT-DAI-012345678901234567890123';
      await repository.create({
        'p_code': code,
        'p_discount_type': 'percent',
        'p_discount_value': 99,
        'p_maximum_discount': 10000000,
        'p_total_limit': 1000000,
        'p_starts_at': '2020-01-01T00:00:00Z',
        'p_ends_at': '2099-01-01T00:00:00Z',
      });
      repository.coupon!['has_usage_history'] = true;
      tester.view.physicalSize = const Size(1080, 520);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(body: DeliveryCouponsScreen(repository: repository)),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.byType(Table), findsOneWidget);
      expect(find.text(code), findsOneWidget);
      expect(tester.takeException(), isNull);

      tester.view.physicalSize = const Size(360, 640);
      tester.platformDispatcher.textScaleFactorTestValue = 1.6;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      await tester.pumpAndSettle();
      expect(find.byType(Card), findsOneWidget);
      await tester.tap(find.byTooltip('Thao tác'));
      await tester.pumpAndSettle();
      for (final label in ['Chỉnh sửa', 'Xóa mã']) {
        final entry = find.ancestor(
          of: find.text(label),
          matching: find.byWidgetPredicate((w) => w is PopupMenuItem),
        );
        expect((tester.widget(entry) as PopupMenuItem).enabled, false);
      }
      expect(
        find.text('Mã đã phát sinh lượt dùng và được giữ để đối soát.'),
        findsOneWidget,
      );
      expect(tester.takeException(), isNull);
    },
  );
}

class _Repository implements DeliveryCouponRepository {
  _Repository({this.failure});

  final PostgrestException? failure;
  Map<String, dynamic>? coupon;

  @override
  Future<void> create(Map<String, dynamic> form) async {
    if (failure case final error?) throw error;
    coupon = {
      for (final entry in form.entries) entry.key.substring(2): entry.value,
      'id': 'coupon-1',
      'enabled': true,
      'used_count': 0,
      'reserved_count': 0,
      'discount_total': 0,
      'updated_at': '2026-12-02T07:50:32.001234+00:00',
    };
  }

  @override
  Future<void> update(
    DeliveryCoupon original,
    Map<String, dynamic> form,
  ) async {
    expect(original.updatedAt, coupon?['updated_at']);
    coupon!.addAll({
      for (final entry in form.entries) entry.key.substring(2): entry.value,
      'updated_at': '2026-12-02T07:50:32.004321+00:00',
    });
  }

  @override
  Future<void> delete(DeliveryCoupon original) async {
    expect(original.id, coupon?['id']);
    expect(original.updatedAt, coupon?['updated_at']);
    coupon = null;
  }

  @override
  Future<List<DeliveryCoupon>> list(int page) async {
    if (failure case final error?) throw error;
    return [if (coupon case final saved?) DeliveryCoupon(saved)];
  }

  @override
  Future<void> setEnabled(String id, bool enabled) async {
    expect(id, 'coupon-1');
    coupon!['enabled'] = enabled;
  }
}
