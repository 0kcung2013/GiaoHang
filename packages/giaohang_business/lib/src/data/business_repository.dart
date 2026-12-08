import 'package:flutter/material.dart';
import 'package:giaohang_domain/giaohang_domain.dart';
import 'package:giaohang_reporting/giaohang_reporting.dart';
import 'package:giaohang_storage/giaohang_storage.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../business_sections.dart';
import 'business_analytics.dart';

part 'business_management_reads.dart';
part 'business_wallet.dart';

typedef BusinessRow = Map<String, dynamic>;
typedef BusinessPage = ({List<BusinessRow> rows, bool hasMore});
typedef BusinessOrderCounts = ({
  int total,
  Map<BusinessOrderPhase, int> byPhase,
});
typedef BusinessMoney = ({int cost, int cod});

enum BusinessActivity { orders, transactions, audit }

abstract interface class BusinessRepository {
  Future<BusinessWorkspace> workspace();
  Future<void> invite(String email);
  Future<void> revoke(String membershipId);
  Future<BusinessOrderCounts> orderCounts(DateTimeRange range);
  Future<BusinessMoney> money(DateTimeRange range);
  Future<List<BusinessOrderSample>> orderSamples(DateTimeRange range);
  Future<BusinessFinanceSnapshot> financeSnapshot(DateTimeRange range);
  Future<BusinessPage> orders(
    DateTimeRange? range, {
    BusinessOrderPhase? phase,
    String? actor,
    String? tracking,
    String? recipientName,
    String? recipientPhone,
    DateTime? attentionAt,
    int offset = 0,
  });
  Future<BusinessRow?> order(String id);
  Future<BusinessOrderMapData?> orderMap(String id);
  Future<BusinessOrderRecords> orderRecords(String id);
  Future<String> proofUrl(String path);
  Future<void> requestSupport(
    String id, {
    required String subject,
    required String message,
  });
  Future<BusinessRow?> memberProfile(String membershipId);
  Future<Map<String, BusinessReportAttributes>> reportAttributes(
    Set<String> orderIds,
  );
  Future<BusinessSettlement> settlement(BusinessFinanceSnapshot snapshot);
  Future<int> walletBalance();
  Future<BusinessWalletLimits> walletLimits();
  Future<BusinessWalletCheckout> createWalletTopup(int amount);
  Future<bool> walletTopupCompleted(String reference);
  Future<BusinessPage> financeRecords(
    BusinessActivity kind,
    DateTimeRange range, {
    String? query,
    String? type,
    String? orderId,
    int offset = 0,
  });
  Future<BusinessPage> activity(
    BusinessActivity kind,
    DateTimeRange range, {
    int offset = 0,
  });
}

class SupabaseBusinessRepository extends _BusinessManagementData
    implements BusinessRepository {
  SupabaseBusinessRepository(SupabaseClient client, String ownerId)
    : super(client, ownerId);
  static const _pageSize = 50;
  static const _orderColumns =
      'id,tracking_code,status,business_owner_id,created_at,created_by_user_id,pickup_address,'
      'delivery_address,recipient_name,recipient_phone,cod_collection_amount,'
      'delivery_fee,customer_platform_fee_amount,payment_method,payment_status,'
      'delivery_fee_payer,estimated_pickup_at,estimated_delivery_at,updated_at';

  PostgrestQueryBuilder get _orders => _client.from('orders');
  String get _ownerOrderScope =>
      'business_owner_id.eq.$_ownerId,and(business_owner_id.is.null,customer_id.eq.$_ownerId)';

  @override
  Future<BusinessWorkspace> workspace() async {
    final result = await _client.rpc('get_business_portal_workspace');
    final workspace = BusinessWorkspace.fromJson(_row(result));
    if (!workspace.isOwner || workspace.ownerId != _ownerId) {
      throw const AuthException('BUSINESS_OWNER_REQUIRED');
    }
    return workspace;
  }

  @override
  Future<void> invite(String email) => _membership('invite', email: email);

  @override
  Future<void> revoke(String membershipId) =>
      _membership('revoke', id: membershipId);

  Future<void> _membership(String action, {String? email, String? id}) async {
    await _client.rpc(
      'business_membership_command',
      params: {'p_action': action, 'p_email': email, 'p_membership_id': id},
    );
  }

  @override
  Future<BusinessOrderCounts> orderCounts(DateTimeRange range) async {
    final phases = BusinessOrderPhase.values
        .where((phase) => phase != BusinessOrderPhase.other)
        .toList();
    final counts = await Future.wait([
      _count(range),
      for (final phase in phases) _count(range, phase),
    ]);
    final byPhase = {
      for (final (index, phase) in phases.indexed) phase: counts[index + 1],
    };
    final other =
        counts.first - counts.skip(1).fold<int>(0, (sum, count) => sum + count);
    if (other > 0) byPhase[BusinessOrderPhase.other] = other;
    return (total: counts.first, byPhase: byPhase);
  }

  Future<int> _count(DateTimeRange range, [BusinessOrderPhase? phase]) {
    final query = _orders
        .count(CountOption.exact)
        .eq('business_owner_id', _ownerId)
        .gte('created_at', _start(range))
        .lt('created_at', _end(range));
    return phase == null ? query : query.inFilter('status', phase.codes);
  }

  @override
  Future<BusinessMoney> money(DateTimeRange range) async {
    final totals = await financeSnapshot(range);
    return (cost: totals.cost, cod: totals.cod);
  }

  @override
  Future<List<BusinessOrderSample>> orderSamples(DateTimeRange range) async {
    const pageSize = 500;
    const maxRows = 5000;
    final result = <BusinessOrderSample>[];
    String? afterId;
    while (true) {
      var query = _orders
          .select('id,created_at,status,created_by_user_id')
          .eq('business_owner_id', _ownerId)
          .gte('created_at', _start(range))
          .lt('created_at', _end(range));
      if (afterId != null) query = query.gt('id', afterId);
      final rows = await query.order('id', ascending: true).limit(pageSize);
      if (result.length + rows.length > maxRows) {
        throw const FormatException('BUSINESS_CHART_RANGE_TOO_LARGE');
      }
      for (final row in rows) {
        result.add(
          BusinessOrderSample(
            createdAt: DateTime.parse(row['created_at'] as String),
            status: row['status'] as String,
            creatorId: row['created_by_user_id'] as String?,
          ),
        );
      }
      if (rows.length < pageSize) return result;
      afterId = rows.last['id'] as String;
    }
  }

  @override
  Future<BusinessFinanceSnapshot> financeSnapshot(DateTimeRange range) async {
    final report = await SupabaseBusinessReportRepository(
      _client,
    ).fetch(_ownerId, range.start, _exclusiveEnd(range));
    // The shared report retains the owner's pre-workspace orders. The overview
    // and finance room cover only orders explicitly owned by this workspace.
    final reportOrders = report.orders;
    final owned = <String>{};
    const batchSize = 80;
    for (var start = 0; start < reportOrders.length; start += batchSize) {
      final ids = reportOrders
          .skip(start)
          .take(batchSize)
          .map((o) => o.id)
          .toList();
      final rows = await _orders
          .select('id')
          .eq('business_owner_id', _ownerId)
          .inFilter('id', ids);
      owned.addAll(rows.map((row) => row['id'] as String));
    }
    return BusinessFinanceSnapshot(
      reportOrders.where((order) => owned.contains(order.id)),
    );
  }

  @override
  Future<BusinessPage> orders(
    DateTimeRange? range, {
    BusinessOrderPhase? phase,
    String? actor,
    String? tracking,
    String? recipientName,
    String? recipientPhone,
    DateTime? attentionAt,
    int offset = 0,
  }) async {
    final rowsQuery = _orders.select(_orderColumns);
    final lookupHistory =
        range == null && attentionAt == null && tracking?.isNotEmpty == true;
    var query = lookupHistory
        ? rowsQuery.or(_ownerOrderScope)
        : rowsQuery.eq('business_owner_id', _ownerId);
    if (attentionAt != null) {
      final cutoff = attentionAt.toUtc().toIso8601String();
      query = query.or(
        'status.in.(return_approved,returning),'
        'and(status.eq.delivering,estimated_delivery_at.lt.$cutoff)',
      );
    } else if (range != null) {
      query = query
          .gte('created_at', _start(range))
          .lt('created_at', _end(range));
    }
    if (phase == BusinessOrderPhase.other) {
      query = query.not(
        'status',
        'in',
        '(${BusinessOrderPhase.knownCodes.join(',')})',
      );
    } else if (phase != null) {
      query = query.inFilter('status', phase.codes);
    }
    if (actor != null) query = query.eq('created_by_user_id', actor);
    for (final (column, value) in [
      ('tracking_code', tracking),
      ('recipient_name', recipientName),
      ('recipient_phone', recipientPhone),
    ]) {
      if (value != null && value.isNotEmpty) {
        query = query.ilike(column, '%${_literalPattern(value)}%');
      }
    }
    final rows = await query
        .order(
          attentionAt == null ? 'created_at' : 'updated_at',
          ascending: false,
        )
        .order('id', ascending: false)
        .range(offset, offset + _pageSize);
    return _page(rows);
  }

  @override
  Future<BusinessRow?> order(String id) => _orders
      .select(_orderColumns)
      .or(_ownerOrderScope)
      .eq('id', id)
      .maybeSingle();

  @override
  Future<BusinessPage> activity(
    BusinessActivity kind,
    DateTimeRange range, {
    int offset = 0,
  }) async {
    final result = _row(
      await _client.rpc(
        'get_business_activity',
        params: {
          'p_owner_id': _ownerId,
          'p_kind': kind.name,
          'p_start': _start(range),
          'p_end': _end(range),
          'p_offset': offset,
        },
      ),
    );
    return _page(result['rows'] as List, hasMore: result['has_more'] == true);
  }

  static BusinessRow _row(dynamic value) =>
      Map<String, dynamic>.from(value as Map);
  static BusinessPage _page(List rows, {bool? hasMore}) => (
    rows: rows.take(_pageSize).map(_row).toList(),
    hasMore: hasMore ?? rows.length > _pageSize,
  );
  static DateTime _exclusiveEnd(DateTimeRange range) =>
      DateTime(range.end.year, range.end.month, range.end.day + 1);
  static String _start(DateTimeRange range) =>
      businessReportBoundary(range.start).toIso8601String();
  static String _end(DateTimeRange range) =>
      businessReportBoundary(_exclusiveEnd(range)).toIso8601String();
}
