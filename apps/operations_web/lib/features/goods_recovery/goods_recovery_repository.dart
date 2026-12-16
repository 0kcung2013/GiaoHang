import 'package:supabase_flutter/supabase_flutter.dart';

import 'goods_recovery_strings.dart';

typedef RecoveryRow = Map<String, dynamic>;

enum GoodsRecoveryQueueFilter {
  pendingApproval(GoodsRecoveryStrings.pendingApproval, oldestFirst: true),
  approved(GoodsRecoveryStrings.approved),
  pendingAppeals(GoodsRecoveryStrings.pendingAppeals, oldestFirst: true),
  appealsForAdmin(GoodsRecoveryStrings.appealsForAdmin, oldestFirst: true),
  appealsForSupport(GoodsRecoveryStrings.appealsForSupport, oldestFirst: true),
  resolvedAppeals(GoodsRecoveryStrings.resolvedAppeals),
  mine(GoodsRecoveryStrings.mine),
  all(GoodsRecoveryStrings.all);

  const GoodsRecoveryQueueFilter(this.label, {this.oldestFirst = false});

  final String label;
  final bool oldestFirst;
}

class GoodsRecoveryRepository {
  GoodsRecoveryRepository(this.client);

  final SupabaseClient client;
  String? get userId => client.auth.currentUser?.id;

  Future<RecoveryRow> load(String order) async => RecoveryRow.from(
    await client.rpc('get_goods_recovery_context', params: {'p_order': order})
        as Map,
  );

  Future<int> driverPoints(String order, String driver) async =>
      await client.rpc(
            'get_goods_recovery_driver_points',
            params: {'p_order': order, 'p_driver': driver},
          )
          as int;

  Future<void> save(RecoveryRow parameters) async {
    await client.rpc('save_goods_recovery', params: parameters);
  }

  Future<void> change(
    RecoveryRow item,
    String action, [
    RecoveryRow values = const {},
  ]) async {
    final appealReview = action == 'appeal_review';
    await client.rpc(
      appealReview ? 'review_goods_recovery_appeal' : 'change_goods_recovery',
      params: {
        'p_order': item['order_id'],
        'p_version': item['version'],
        if (!appealReview) 'p_action': action,
        ...values,
      },
    );
  }

  Future<List<RecoveryRow>> queue({
    required GoodsRecoveryQueueFilter filter,
    required int offset,
    required int pageSize,
  }) async {
    final query = client
        .from('driver_goods_recoveries')
        .select(
          'id,order_id,tracking_code,driver_name,category,loss_amount,gross_amount,amount_due,amount_collected,points,measure,lock_days,appeal_state,appeal_reviewed_at,approved_at,occurred_at,updated_at',
        );
    final filtered = switch (filter) {
      GoodsRecoveryQueueFilter.pendingApproval => query.isFilter(
        'approved_at',
        null,
      ),
      GoodsRecoveryQueueFilter.approved => query.not('approved_at', 'is', null),
      GoodsRecoveryQueueFilter.pendingAppeals => query.eq(
        'appeal_state',
        'pending',
      ),
      GoodsRecoveryQueueFilter.appealsForAdmin =>
        query
            .eq('appeal_state', 'pending')
            .not('appeal_reviewed_at', 'is', null),
      GoodsRecoveryQueueFilter.appealsForSupport =>
        query
            .eq('appeal_state', 'pending')
            .isFilter('appeal_reviewed_at', null),
      GoodsRecoveryQueueFilter.resolvedAppeals => query.inFilter(
        'appeal_state',
        const ['upheld', 'reduced', 'revoked', 'withdrawn'],
      ),
      GoodsRecoveryQueueFilter.mine => query.eq('created_by', userId!),
      GoodsRecoveryQueueFilter.all => query,
    };
    return filtered
        .order('updated_at', ascending: filter.oldestFirst)
        .order('id')
        .range(offset, offset + pageSize);
  }

  Future<int> myAppeals() async => client
      .from('driver_goods_recoveries')
      .count()
      .eq('created_by', userId!)
      .eq('appeal_state', 'pending');

  Future<List<RecoveryRow>> unreadNotices(
    String user, {
    required int limit,
  }) async => client
      .from('notifications')
      .select('id,order_id,title,body')
      .eq('user_id', user)
      .eq('is_read', false)
      .not('goods_recovery_id', 'is', null)
      .order('created_at', ascending: false)
      .order('id')
      .limit(limit);

  Future<void> markNoticeRead(String user, String notice) async {
    await client
        .from('notifications')
        .update({'is_read': true})
        .eq('id', notice)
        .eq('user_id', user)
        .not('goods_recovery_id', 'is', null);
  }

  RealtimeChannel watchNotices(
    String user,
    void Function(RecoveryRow?) refresh,
  ) => client
      .channel(
        'admin-goods-recovery-notices:$user:${identityHashCode(refresh)}',
      )
      .onPostgresChanges(
        event: PostgresChangeEvent.all,
        schema: 'public',
        table: 'notifications',
        filter: PostgresChangeFilter(
          type: PostgresChangeFilterType.eq,
          column: 'user_id',
          value: user,
        ),
        callback: (change) {
          final row = change.newRecord;
          if (row.isEmpty || row['goods_recovery_id'] != null) {
            refresh(
              change.eventType == PostgresChangeEvent.insert ? row : null,
            );
          }
        },
      )
      .subscribe((status, _) {
        if (status == RealtimeSubscribeStatus.subscribed) refresh(null);
      });

  RealtimeChannel watch(
    String name,
    void Function() refresh, {
    String? order,
    String? creator,
  }) => client
      .channel('goods_recovery:$name')
      .onPostgresChanges(
        event: PostgresChangeEvent.all,
        schema: 'public',
        table: 'driver_goods_recoveries',
        filter: order != null || creator != null
            ? PostgresChangeFilter(
                type: PostgresChangeFilterType.eq,
                column: order == null ? 'created_by' : 'order_id',
                value: (order ?? creator)!,
              )
            : null,
        callback: (_) => refresh(),
      )
      .subscribe((status, _) {
        if (status == RealtimeSubscribeStatus.subscribed) refresh();
      });
}

String recoveryError(Object error) {
  final message = error is PostgrestException ? error.message : '';
  return switch (message) {
    'RECOVERY_CHANGED' => 'Hồ sơ vừa thay đổi. Hãy tải lại trước khi tiếp tục.',
    'RECOVERY_DRIVER_INVALID' => 'Kiểm tra lại tài xế đã giữ hàng.',
    'RECOVERY_LOSS_INVALID' =>
      'Kiểm tra thời điểm và giá trị thiệt hại so với giá trị hàng.',
    'RECOVERY_ALREADY_RECORDED' =>
      'Đơn này đã có khoản bồi hoàn được ghi từ hồ sơ đánh giá.',
    'RECOVERY_POINTS_EXPIRED' =>
      'Điểm đã hết hiệu lực. Hãy chọn lại biện pháp xử lý.',
    'RECOVERY_REDUCTION_INVALID' =>
      'Giảm ít nhất một trong ba mục tiền, điểm hoặc thời hạn.',
    'RECOVERY_APPEAL_REVIEW_REQUIRED' =>
      'CSKH cần đối chiếu bằng chứng và gửi đề xuất trước khi Admin duyệt.',
    'RECOVERY_APPEAL_REVIEW_INVALID' =>
      'Kiểm tra kết quả đề xuất và nhập căn cứ xử lý.',
    'RECOVERY_BALANCE_EMPTY' => 'Ví hiện chưa có số dư khả dụng để thu thêm.',
    'RECOVERY_ADVANCE_UNRECONCILED' =>
      'Khoản ứng lúc lấy hàng chưa được cấn trừ hoặc hoàn đủ. Đối soát sổ ví của đơn rồi duyệt lại.',
    'RECOVERY_SETTLEMENT_OPEN' =>
      'Hoàn tất xử lý đơn và đối soát tiền giữ của đơn trước khi duyệt truy thu.',
    'RECOVERY_NOT_ALLOWED' =>
      'Bạn không thể thực hiện thao tác ở trạng thái hiện tại.',
    _ => 'Không thể cập nhật hồ sơ. Vui lòng thử lại.',
  };
}
