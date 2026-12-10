import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:giaohang_mobile/core/models/notification_model.dart';
import 'package:giaohang_mobile/features/driver/violations/driver_goods_recovery_notice_sheet.dart';
import 'package:giaohang_mobile/features/driver/violations/driver_goods_recovery_notices.dart';

void main() {
  testWidgets(
    'the unread recovery is replayed after restart until acknowledged',
    (tester) async {
      final key = GlobalKey<NavigatorState>();
      final unread = [_notice('decision-1')];
      final acknowledged = <String>[];
      DriverGoodsRecoveryNotices start() => DriverGoodsRecoveryNotices(
        navigatorKey: key,
        loadUnread: (user) async =>
            unread.where((item) => item.userId == user).toList(),
        loadCase: (_) async => _case,
        acknowledge: (ids, user) async {
          expect(user, 'driver-1');
          acknowledged.addAll(ids);
          unread.removeWhere((item) => ids.contains(item.id));
        },
        openCase: (_) {},
      )..setUser('driver-1');

      await _showApp(tester, key);
      final beforeRestart = start();
      await tester.pumpAndSettle();
      expect(find.text('Thông báo truy thu'), findsOneWidget);
      expect(find.text('Đơn GH-10644'), findsOneWidget);
      expect(find.text('50.000đ'), findsOneWidget);
      expect(find.text('0đ'), findsOneWidget);
      expect(find.textContaining('Hạn kháng cáo'), findsOneWidget);
      expect(acknowledged, isEmpty);
      expect(tester.takeException(), isNull);

      beforeRestart.dispose();
      await tester.pumpAndSettle();
      expect(find.byType(DriverGoodsRecoveryNoticeSheet), findsNothing);
      expect(acknowledged, isEmpty);

      final afterRestart = start();
      await tester.pumpAndSettle();
      expect(find.text('Đã duyệt truy thu hàng hóa'), findsOneWidget);
      await tester.tap(find.text('Đã xem'));
      await tester.pumpAndSettle();
      expect(acknowledged, ['decision-1']);
      afterRestart.dispose();
      final afterReading = start();
      await tester.pumpAndSettle();
      expect(find.byType(DriverGoodsRecoveryNoticeSheet), findsNothing);
      afterReading.dispose();
    },
  );

  testWidgets('Realtime opens one form and navigates to the matching case', (
    tester,
  ) async {
    final key = GlobalKey<NavigatorState>();
    final opened = <String>[];
    final acknowledged = <String>[];
    final notices = DriverGoodsRecoveryNotices(
      navigatorKey: key,
      loadUnread: (_) async => [],
      loadCase: (_) async => throw StateError('Hồ sơ tạm thời không tải được'),
      acknowledge: (ids, _) async => acknowledged.addAll(ids),
      openCase: opened.add,
    );
    await _showApp(tester, key);
    notices.setUser('driver-1');
    await tester.pumpAndSettle();
    notices.receive(_notice('other-user', user: 'driver-2'));
    await tester.pumpAndSettle();
    expect(find.byType(DriverGoodsRecoveryNoticeSheet), findsNothing);

    final notice = _notice('realtime');
    notices.receive(notice);
    notices.receive(notice);
    await tester.pumpAndSettle();
    expect(find.byType(DriverGoodsRecoveryNoticeSheet), findsOneWidget);
    expect(find.text(notice.body), findsOneWidget);
    expect(acknowledged, isEmpty);
    await tester.tap(find.text('Xem hồ sơ truy thu'));
    await tester.pumpAndSettle();
    expect(opened, ['recovery-1']);
    expect(acknowledged, ['realtime']);
    expect(find.byType(DriverGoodsRecoveryNoticeSheet), findsNothing);
    notices.dispose();
  });

  testWidgets('resume refresh catches missed events and groups one recovery', (
    tester,
  ) async {
    final key = GlobalKey<NavigatorState>();
    final unread = <NotificationModel>[];
    final acknowledged = <String>[];
    final notices = DriverGoodsRecoveryNotices(
      navigatorKey: key,
      loadUnread: (_) async => unread,
      loadCase: (_) async => _case,
      acknowledge: (ids, _) async => acknowledged.addAll(ids),
      openCase: (_) {},
    );
    await _showApp(tester, key);
    notices.setUser('driver-1');
    await tester.pumpAndSettle();
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
    unread.addAll([
      _notice('initial'),
      _notice('updated', minutes: 1, title: 'Đã thu thêm từ ví tài xế'),
    ]);
    await notices.refresh();
    expect(find.byType(DriverGoodsRecoveryNoticeSheet), findsNothing);

    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await notices.refresh();
    await tester.pumpAndSettle();
    expect(find.text('Đã thu thêm từ ví tài xế'), findsOneWidget);
    await tester.tap(find.text('Đã xem'));
    await tester.pumpAndSettle();
    expect(acknowledged, ['initial', 'updated']);
    expect(find.byType(DriverGoodsRecoveryNoticeSheet), findsNothing);
    notices.dispose();
  });
}

Future<void> _showApp(
  WidgetTester tester,
  GlobalKey<NavigatorState> key,
) async {
  tester.view.physicalSize = const Size(320, 568);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
  await tester.pumpWidget(
    MaterialApp(
      navigatorKey: key,
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(
          context,
        ).copyWith(textScaler: const TextScaler.linear(1.6)),
        child: child!,
      ),
      home: const Scaffold(body: Text('Trang chủ tài xế')),
    ),
  );
}

NotificationModel _notice(
  String id, {
  String user = 'driver-1',
  int minutes = 0,
  String title = 'Đã duyệt truy thu hàng hóa',
}) => NotificationModel(
  id: id,
  userId: user,
  title: title,
  body: 'Đơn GH-10644 · Đã trừ 50.000 đ · Còn phải thu 0 đ.',
  type: 'system',
  isRead: false,
  goodsRecoveryId: 'recovery-1',
  createdAt: DateTime.utc(2026, 12, 8, 13, minutes),
);

const _case = <String, dynamic>{
  'tracking_code': 'GH-10644',
  'active': true,
  'points': 3,
  'reason': 'Mất hoặc giao sai hàng',
  'can_appeal': true,
  'loss_amount': 50000,
  'recovery': {
    'amount_collected': 50000,
    'amount_due': 50000,
    'appeal_deadline': '2026-12-15T13:38:00Z',
  },
};
