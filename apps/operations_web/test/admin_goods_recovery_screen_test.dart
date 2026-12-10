import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:operations_web/features/admin/screens/goods_recovery/admin_goods_recovery_screen.dart';
import 'package:operations_web/features/goods_recovery/admin_recovery_notice_bell.dart';
import 'package:operations_web/features/goods_recovery/goods_recovery_repository.dart';
import 'package:operations_web/features/goods_recovery/goods_recovery_strings.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

void main() {
  late _Repository repository;
  setUp(() => repository = _Repository());
  tearDown(() => repository.client.dispose());

  testWidgets('Admin opens approvals and appeals from separate tabs', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1280, 850);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(home: AdminGoodsRecoveryScreen(repository: repository)),
    );
    await tester.pumpAndSettle();
    expect(find.textContaining('GH-APPROVAL'), findsOneWidget);
    expect(find.textContaining('GH-APPEAL'), findsNothing);
    await tester.tap(find.textContaining('GH-APPROVAL'));
    await tester.pumpAndSettle();
    expect(repository.opened, ['approval']);
    expect(find.text('Duyệt truy thu'), findsOneWidget);
    await tester.tap(find.byTooltip(GoodsRecoveryStrings.close));
    await tester.pumpAndSettle();

    await tester.tap(find.text(GoodsRecoveryStrings.approved));
    await tester.pumpAndSettle();
    expect(find.textContaining('GH-APPROVED'), findsOneWidget);

    await tester.tap(find.text(GoodsRecoveryStrings.appealsTab));
    await tester.pumpAndSettle();
    expect(find.textContaining('GH-APPROVED'), findsNothing);
    expect(find.textContaining('GH-APPEAL'), findsOneWidget);
    expect(find.textContaining('GH-REVIEW'), findsOneWidget);
    expect(find.text('Kháng cáo chờ CSKH'), findsOneWidget);
    expect(find.textContaining('GH-NEW'), findsNothing);
    repository.signalNewAppeal();
    await tester.pumpAndSettle();
    expect(find.textContaining('GH-NEW'), findsOneWidget);
    await tester.tap(find.textContaining('GH-APPEAL'));
    await tester.pumpAndSettle();
    expect(repository.opened, ['approval', 'appeal']);
    expect(
      find.text('Tài xế đề nghị đối chiếu lại ảnh bàn giao.'),
      findsOneWidget,
    );
    expect(find.text('Duyệt kháng cáo'), findsOneWidget);
    await tester.tap(find.byTooltip(GoodsRecoveryStrings.close));
    await tester.pumpAndSettle();

    await tester.tap(find.text(GoodsRecoveryStrings.appealsForSupport));
    await tester.pumpAndSettle();
    expect(find.textContaining('GH-REVIEW'), findsOneWidget);
    await tester.tap(find.text(GoodsRecoveryStrings.resolvedAppeals));
    await tester.pumpAndSettle();
    expect(find.textContaining('GH-HISTORY'), findsOneWidget);
    tester.view.physicalSize = const Size(390, 640);
    await tester.pumpAndSettle();
    expect(find.text(GoodsRecoveryStrings.appealsTab), findsOneWidget);
    expect(find.textContaining('GH-HISTORY'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'Admin sees stored notices and opens a live appeal from the alert',
    (tester) async {
      repository.notices.add(
        _notice('submitted', 'Tài xế vừa gửi kháng cáo truy thu'),
      );
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            appBar: AppBar(
              actions: [AdminRecoveryNoticeBell(repository: repository)],
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      final bell = find.byTooltip(GoodsRecoveryStrings.appealNotices);
      expect(find.text('1'), findsOneWidget);
      await tester.tap(bell);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Tài xế vừa gửi kháng cáo truy thu'));
      await tester.pumpAndSettle();
      expect(repository.opened, ['appeal']);
      expect(repository.read, ['submitted']);
      await tester.tap(find.byTooltip(GoodsRecoveryStrings.close));
      await tester.pumpAndSettle();
      await tester.tap(bell);
      await tester.pumpAndSettle();
      expect(find.text(GoodsRecoveryStrings.noUnreadNotices), findsOneWidget);

      final ready = _notice('reviewed', 'Kháng cáo truy thu chờ Admin duyệt');
      repository.signalNotice(ready);
      await tester.pumpAndSettle();
      expect(find.text('Kháng cáo truy thu chờ Admin duyệt'), findsWidgets);
      expect(find.text(GoodsRecoveryStrings.noUnreadNotices), findsNothing);
      await tester.tap(
        find.descendant(
          of: find.byType(MenuItemButton),
          matching: find.text('Kháng cáo truy thu chờ Admin duyệt'),
        ),
      );
      await tester.pumpAndSettle();
      expect(repository.read, ['submitted', 'reviewed']);
      expect(repository.opened, ['appeal', 'appeal']);
      expect(tester.takeException(), isNull);
    },
  );
}

class _Repository extends GoodsRecoveryRepository {
  _Repository()
    : super(
        SupabaseClient(
          'https://example.invalid',
          'test-key',
          authOptions: const AuthClientOptions(autoRefreshToken: false),
          httpClient: MockClient((request) async {
            final params = request.url.queryParameters;
            final rows = request.url.path.endsWith('/driver_goods_recoveries')
                ? switch ((
                    params['approved_at'],
                    params['appeal_state'],
                    params['appeal_reviewed_at'],
                  )) {
                    ('is.null', _, _) => [_row('approval')],
                    ('not.is.null', _, _) => [_row('approved')],
                    (_, 'eq.pending', 'not.is.null') => [_row('appeal')],
                    (_, 'eq.pending', 'is.null') => [_row('review')],
                    (_, 'eq.pending', _) => [_row('review'), _row('appeal')],
                    (_, 'in.("upheld","reduced","revoked","withdrawn")', _) => [
                      _row('history'),
                    ],
                    _ => <RecoveryRow>[],
                  }
                : <RecoveryRow>[];
            return http.Response(
              jsonEncode(rows),
              200,
              request: request,
              headers: {'content-type': 'application/json; charset=utf-8'},
            );
          }),
        ),
      );

  final opened = <String>[];
  final notices = <RecoveryRow>[];
  final read = <String>[];
  final _queueRefreshers = <VoidCallback>[];
  bool _newAppeal = false;
  late ValueChanged<RecoveryRow?> _noticeRefresh;

  @override
  String get userId => 'admin';

  void signalNewAppeal() {
    _newAppeal = true;
    for (final refresh in _queueRefreshers) {
      refresh();
    }
  }

  void signalNotice(RecoveryRow notice) {
    notices.add(notice);
    _noticeRefresh(notice);
  }

  @override
  Future<List<RecoveryRow>> queue({
    required GoodsRecoveryQueueFilter filter,
    required int offset,
    required int pageSize,
  }) async {
    final rows = await super.queue(
      filter: filter,
      offset: offset,
      pageSize: pageSize,
    );
    return [
      ...rows,
      if (_newAppeal && filter == GoodsRecoveryQueueFilter.pendingAppeals)
        _row('new'),
    ];
  }

  @override
  Future<List<RecoveryRow>> unreadNotices(
    String user, {
    required int limit,
  }) async => notices.take(limit).toList();

  @override
  Future<void> markNoticeRead(String user, String notice) async {
    expect(user, 'admin');
    read.add(notice);
    notices.removeWhere((row) => row['id'] == notice);
  }

  @override
  RealtimeChannel watchNotices(
    String user,
    ValueChanged<RecoveryRow?> refresh,
  ) {
    _noticeRefresh = refresh;
    return client.channel('alerts');
  }

  @override
  RealtimeChannel watch(
    String name,
    void Function() refresh, {
    String? order,
    String? creator,
  }) {
    if (name.startsWith('queue:')) _queueRefreshers.add(refresh);
    return client.channel(name);
  }

  @override
  Future<RecoveryRow> load(String order) async {
    opened.add(order);
    return {
      'tracking_code': _row(order)['tracking_code'],
      'case': _row(order),
      'admin': true,
      'actor': 'admin',
      'goods_value': 50000,
      'settlement_final': true,
      'events': <RecoveryRow>[],
    };
  }
}

RecoveryRow _notice(String id, String title) => {
  'id': id,
  'order_id': 'appeal',
  'title': title,
  'body': 'Đơn GH-APPEAL',
  'is_read': false,
};

RecoveryRow _row(String id) => {
  'id': id,
  'order_id': id,
  'tracking_code': 'GH-${id.toUpperCase()}',
  'driver_name': 'Tài xế thử',
  'category': 'missing',
  'reason': 'Người nhận báo chưa có hàng.',
  'measure': 'warning',
  'loss_amount': 50000,
  'gross_amount': 50000,
  'covered_amount': 0,
  'amount_due': 50000,
  'amount_collected': 0,
  'amount_refunded': 0,
  'lock_days': 0,
  'points': 2,
  'appeal_proofs': <String>[],
  if (id != 'approval') 'approved_at': '2026-12-08T04:00:00Z',
  if (id == 'appeal' || id == 'review' || id == 'new')
    'appeal_state': 'pending',
  if (id == 'appeal') 'appeal_reviewed_at': '2026-12-08T04:20:00Z',
  if (id == 'appeal')
    'appeal_reason': 'Tài xế đề nghị đối chiếu lại ảnh bàn giao.',
  if (id == 'history') 'appeal_state': 'upheld',
};
