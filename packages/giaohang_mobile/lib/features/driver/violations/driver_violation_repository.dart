import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:giaohang_domain/giaohang_domain.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

typedef ViolationRow = Map<String, dynamic>;

final driverViolationRepositoryProvider = Provider<DriverViolationRepository>(
  (_) => DriverViolationRepository(Supabase.instance.client),
);

class DriverViolationRepository {
  DriverViolationRepository(this._client);

  final SupabaseClient _client;

  Future<({List<ViolationRow> items, int points, int total})> fetch({
    String? id,
    int offset = 0,
  }) async {
    final response =
        await _client.rpc(
              'list_my_review_violations',
              params: {'p_review': ?id, 'p_offset': offset},
            )
            as Map;
    return (
      items: violationRows(response['items']),
      points: response['active_points'] as int,
      total: response['total'] as int,
    );
  }

  Future<void> appeal({
    required String id,
    required String reason,
    required List<String> proofs,
  }) async {
    await _client.rpc(
      'submit_review_appeal',
      params: {'p_review': id, 'p_reason': reason, 'p_proofs': proofs},
    );
  }

  Future<void> changeRecovery(
    ViolationRow row,
    String action, {
    String? reason,
    List<String> proofs = const [],
  }) async {
    final recovery = row['recovery'] as Map;
    await _client.rpc(
      'change_goods_recovery',
      params: {
        'p_order': row['order_id'],
        'p_version': recovery['version'],
        'p_action': action,
        'p_reason': ?reason,
        'p_proofs': proofs,
      },
    );
  }

  Future<void> appealWithImages(
    ViolationRow row, {
    required String reason,
    required List<String> proofs,
    required List<String> images,
  }) async {
    final recovery = row['recovery'] as Map?;
    await _client.rpc(
      'submit_driver_appeal_with_images',
      params: {
        'p_case': row['review_id'],
        'p_recovery_version': recovery?['version'],
        'p_reason': reason,
        'p_proofs': proofs,
        'p_images': images,
      },
    );
  }

  RealtimeChannel? watchRecoveries(void Function() refresh) {
    final user = _client.auth.currentUser?.id;
    if (user == null) return null;
    return _client
        .channel('driver-violations:$user:${identityHashCode(refresh)}')
        .onPostgresChanges(
          event: PostgresChangeEvent.all,
          schema: 'public',
          table: 'driver_goods_recoveries',
          filter: PostgresChangeFilter(
            type: PostgresChangeFilterType.eq,
            column: 'driver_id',
            value: user,
          ),
          callback: (_) => refresh(),
        )
        .subscribe((status, _) {
          if (status == RealtimeSubscribeStatus.subscribed) refresh();
        });
  }

  Future<void> stopWatching(RealtimeChannel channel) async {
    await _client.removeChannel(channel);
  }
}

List<ViolationRow> violationRows(Object? value) => [
  for (final row in (value as List? ?? const [])) ViolationRow.from(row as Map),
];

const driverViolationsTitle = 'Điểm vi phạm';
const driverViolationsPath = '/driver-violations';
const driverViolationsTabIndex = 6;

String proofStageLabel(Object? stage) => switch (stage) {
  'pickup' => 'Ảnh lấy hàng',
  'delivery' => 'Ảnh giao hàng',
  _ => switch ((
    pickupProofPhotoNumber(stage?.toString()),
    deliveryProofPhotoNumber(stage?.toString()),
  )) {
    (final int number, _) => 'Ảnh lấy hàng $number',
    (_, final int number) => 'Ảnh giao hàng $number',
    _ => 'Ảnh trả hàng',
  },
};

String violationStatus(ViolationRow row) => switch (row['appeal_state']) {
  'pending' => 'Đang xem xét kháng cáo',
  'upheld' => 'Giữ nguyên vi phạm',
  'revoked' => 'Đã gỡ vi phạm',
  'withdrawn' || 'reduced' => goodsRecoveryAppealLabel(row['appeal_state'])!,
  _ => row['active'] == true ? 'Đã xác nhận' : 'Đã hết hiệu lực',
};
