import 'package:supabase_flutter/supabase_flutter.dart';

import '../delivery_coupon_strings.dart';

String deliveryCouponErrorMessage(Object? error, {required String fallback}) {
  if (error is! PostgrestException) return fallback;
  return switch ((error.code, error.message)) {
    ('PGRST202' || '42883', _) => DeliveryCouponStrings.serverNotReady,
    ('42501', _) => DeliveryCouponStrings.adminRequired,
    ('23505', _) => DeliveryCouponStrings.duplicate,
    ('PT409', 'COUPON_HAS_USAGE_HISTORY') => DeliveryCouponStrings.usedCoupon,
    ('PT409', 'COUPON_CHANGED') => DeliveryCouponStrings.changedCoupon,
    ('PT404', _) => DeliveryCouponStrings.missingCoupon,
    _ => fallback,
  };
}

class DeliveryCoupon {
  const DeliveryCoupon(this.data);

  final Map<String, dynamic> data;

  String get id => data['id'] as String;
  String get code => data['code'] as String;
  String get type => data['discount_type'] as String;
  int get value => data['discount_value'] as int;
  int? get maximum => data['maximum_discount'] as int?;
  int get minimum => data['minimum_delivery_fee'] as int;
  String get audience => data['audience'] as String;
  int get total => data['total_limit'] as int;
  int get perCustomer => data['per_customer_limit'] as int;
  int get used => data['used_count'] as int;
  int get reserved => data['reserved_count'] as int;
  int get spent => data['discount_total'] as int;
  bool get enabled => data['enabled'] as bool;
  bool get hasUsageHistory =>
      data['has_usage_history'] == true || used > 0 || reserved > 0;
  String get updatedAt => data['updated_at'] as String;
  DateTime get starts => DateTime.parse(data['starts_at'] as String);
  DateTime get ends => DateTime.parse(data['ends_at'] as String);
}

abstract interface class DeliveryCouponRepository {
  static const pageSize = 50;

  Future<List<DeliveryCoupon>> list(int page);
  Future<void> create(Map<String, dynamic> form);
  Future<void> update(DeliveryCoupon coupon, Map<String, dynamic> form);
  Future<void> delete(DeliveryCoupon coupon);
  Future<void> setEnabled(String id, bool enabled);
}

class SupabaseDeliveryCouponRepository implements DeliveryCouponRepository {
  SupabaseDeliveryCouponRepository([SupabaseClient? client])
    : _client = client ?? Supabase.instance.client;

  final SupabaseClient _client;

  @override
  Future<List<DeliveryCoupon>> list(int page) async {
    const pageSize = DeliveryCouponRepository.pageSize;
    final data =
        await _client.rpc(
              'list_delivery_coupons',
              params: {'p_limit': pageSize + 1, 'p_offset': page * pageSize},
            )
            as List<dynamic>;
    return data
        .map((item) => DeliveryCoupon(Map<String, dynamic>.from(item as Map)))
        .toList();
  }

  @override
  Future<void> create(Map<String, dynamic> form) async {
    await _client.rpc('create_delivery_coupon', params: form);
  }

  @override
  Future<void> update(DeliveryCoupon coupon, Map<String, dynamic> form) async {
    await _client.rpc(
      'update_delivery_coupon',
      params: {
        ...form,
        'p_coupon_id': coupon.id,
        'p_expected_updated_at': coupon.updatedAt,
      },
    );
  }

  @override
  Future<void> delete(DeliveryCoupon coupon) async {
    await _client.rpc(
      'delete_delivery_coupon',
      params: {
        'p_coupon_id': coupon.id,
        'p_expected_updated_at': coupon.updatedAt,
      },
    );
  }

  @override
  Future<void> setEnabled(String id, bool enabled) async {
    await _client.rpc(
      'set_delivery_coupon_enabled',
      params: {'p_coupon_id': id, 'p_enabled': enabled},
    );
  }
}
