import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:giaohang_domain/giaohang_domain.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../../core/models/customer_wallet.dart';
import '../../../core/services/customer_wallet_service.dart';
import '../screens/account/providers/customer_account_providers.dart';

final businessRepositoryProvider = Provider(
  (ref) => BusinessRepository(Supabase.instance.client),
);
final businessWorkspaceProvider = FutureProvider.autoDispose<BusinessWorkspace>(
  (ref) async {
    if (ref.watch(customerAccountUserIdProvider) == null) {
      return const BusinessWorkspace();
    }
    return ref.watch(businessRepositoryProvider).workspace();
  },
);

class BusinessRepository {
  BusinessRepository(this.client);
  final SupabaseClient client;

  Future<int> orderCount({
    required String ownerId,
    required DateTime start,
    required DateTime end,
  }) => client
      .from('orders')
      .count(CountOption.exact)
      .eq('business_owner_id', ownerId)
      .gte('created_at', start.toUtc().toIso8601String())
      .lt('created_at', end.toUtc().toIso8601String());

  /// Các đơn doanh nghiệp từ [start], chỉ gồm cột cần cho số liệu tổng quan.
  Future<List<Map<String, dynamic>>> recentOrders({
    required String ownerId,
    required DateTime start,
    int limit = 1000,
  }) async {
    final rows = await client
        .from('orders')
        .select('created_at,status,created_by_user_id')
        .eq('business_owner_id', ownerId)
        .gte('created_at', start.toUtc().toIso8601String())
        .order('created_at', ascending: false)
        .limit(limit);
    return (rows as List)
        .map((row) => Map<String, dynamic>.from(row as Map))
        .toList();
  }

  Future<CustomerWalletSummary> walletSummary() =>
      CustomerWalletService(client: client).getSummary();

  Future<void> chooseEmployee(bool enabled) async {
    await client.rpc(
      'choose_business_employee',
      params: {'p_enabled': enabled},
    );
  }

  Future<BusinessWorkspace> workspace() async => BusinessWorkspace.fromJson(
    Map<String, dynamic>.from(
      await client.rpc('get_business_workspace') as Map,
    ),
  );
  Future<void> membership(String action, {String? email, String? id}) async {
    await client.rpc(
      'business_membership_command',
      params: {'p_action': action, 'p_email': email, 'p_membership_id': id},
    );
  }

  Future<BusinessActivityPage> activity({
    required String ownerId,
    required String kind,
    required DateTime start,
    required DateTime end,
    String? actorId,
    int offset = 0,
  }) async {
    final result = Map<String, dynamic>.from(
      await client.rpc(
            'get_business_activity',
            params: {
              'p_owner_id': ownerId,
              'p_kind': kind,
              'p_start': start.toUtc().toIso8601String(),
              'p_end': end.toUtc().toIso8601String(),
              'p_actor_id': actorId,
              'p_offset': offset,
            },
          )
          as Map,
    );
    return BusinessActivityPage(
      (result['rows'] as List)
          .take(50)
          .map((e) => Map<String, dynamic>.from(e as Map))
          .toList(),
      result['has_more'] == true,
    );
  }
}

class BusinessActivityPage {
  const BusinessActivityPage(this.rows, this.hasMore);
  final List<Map<String, dynamic>> rows;
  final bool hasMore;
}
