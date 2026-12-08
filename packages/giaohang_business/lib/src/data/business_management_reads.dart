part of 'business_repository.dart';

typedef BusinessOrderRecords = ({
  List<BusinessRow> timeline,
  List<BusinessRow> proofs,
  List<BusinessRow> tickets,
});

typedef BusinessOrderMapData = ({
  BusinessRow order,
  BusinessRow? returnStop,
  BusinessRow? driver,
});

const businessActiveMapStatuses = {
  'assigned',
  'picking_up',
  'delivering',
  'return_approved',
  'returning',
};

typedef BusinessReportAttributes = ({
  String creatorId,
  String status,
  String? paymentMethod,
});

typedef BusinessPendingCod = ({BusinessReportOrder order, int credited});

class BusinessSettlement {
  const BusinessSettlement({
    required this.credited,
    required this.pendingOrders,
  });

  final int credited;
  final List<BusinessPendingCod> pendingOrders;

  int get pending => pendingOrders.fold(
    0,
    (total, row) => total + row.order.cod - row.credited,
  );
}

String _literalPattern(String value) =>
    value.replaceAll(r'\', r'\\').replaceAll('%', r'\%').replaceAll('_', r'\_');

class _BusinessManagementData {
  _BusinessManagementData(this._client, this._ownerId);

  final SupabaseClient _client;
  final String _ownerId;
  late final _media = R2MediaClient.supabase(client: _client);

  Future<BusinessOrderMapData?> orderMap(String id) async {
    final order = await _client
        .from('orders')
        .select('id,status,pickup_lat,pickup_lng,delivery_lat,delivery_lng')
        .or(
          'business_owner_id.eq.$_ownerId,and(business_owner_id.is.null,customer_id.eq.$_ownerId)',
        )
        .eq('id', id)
        .maybeSingle();
    if (order == null) return null;
    final status = order['status'];
    final (returnStop, driver) = await (
      BusinessOrderPhase.returns.codes.contains(status)
          ? _client
                .from('order_returns')
                .select('destination_lat,destination_lng')
                .eq('order_id', id)
                .neq('status', 'cancelled')
                .order('created_at', ascending: false)
                .limit(1)
                .maybeSingle()
          : Future<BusinessRow?>.value(),
      businessActiveMapStatuses.contains(status)
          ? _mapDriver(id)
          : Future<BusinessRow?>.value(),
    ).wait;
    return (order: order, returnStop: returnStop, driver: driver);
  }

  Future<BusinessRow?> _mapDriver(String id) async {
    try {
      return await _client.rpc<BusinessRow?>(
        'get_public_driver_for_order',
        params: {'p_order_id': id},
      );
    } on PostgrestException {
      return null;
    }
  }

  Future<BusinessOrderRecords> orderRecords(String id) async {
    final (timeline, proofs, tickets) = await (
      _client
          .from('order_status_logs')
          .select('id,status,title,created_at')
          .eq('order_id', id)
          .order('created_at', ascending: false)
          .limit(100),
      _client
          .from('order_delivery_proofs')
          .select('id,stage,storage_path,captured_at')
          .eq('order_id', id)
          .order('captured_at', ascending: false),
      _client
          .from('support_tickets')
          .select('id,subject,status,created_at')
          .eq('requester_id', _ownerId)
          .eq('order_id', id)
          .order('created_at', ascending: false)
          .limit(20),
    ).wait;
    return (timeline: timeline, proofs: proofs, tickets: tickets);
  }

  Future<String> proofUrl(String path) => R2ObjectReference.isR2(path)
      ? _media.resolveUrl(path)
      : _client.storage.from('delivery-proofs').createSignedUrl(path, 300);

  Future<void> requestSupport(
    String id, {
    required String subject,
    required String message,
  }) async {
    await _client.from('support_tickets').insert({
      'requester_id': _ownerId,
      'created_by': _ownerId,
      'order_id': id,
      'subject': subject.trim(),
      'message': message.trim(),
      'priority': 'normal',
    });
  }

  Future<BusinessRow?> memberProfile(String membershipId) =>
      _client.rpc<BusinessRow?>(
        'get_business_portal_member',
        params: {'p_membership_id': membershipId},
      );

  Future<Map<String, BusinessReportAttributes>> reportAttributes(
    Set<String> orderIds,
  ) async {
    final ids = orderIds.toList();
    final attributes = <String, BusinessReportAttributes>{};
    for (var index = 0; index < ids.length; index += 80) {
      final rows = await _client
          .from('orders')
          .select('id,customer_id,created_by_user_id,status,payment_method')
          .inFilter('id', ids.skip(index).take(80).toList())
          .or(
            'business_owner_id.eq.$_ownerId,and(business_owner_id.is.null,customer_id.eq.$_ownerId)',
          );
      for (final row in rows) {
        attributes[row['id'] as String] = (
          creatorId:
              (row['created_by_user_id'] ?? row['customer_id']) as String,
          status: row['status'] as String,
          paymentMethod: row['payment_method'] as String?,
        );
      }
    }
    return attributes;
  }

  Future<BusinessSettlement> settlement(
    BusinessFinanceSnapshot snapshot,
  ) async {
    final codOrders = snapshot.orders.where(
      (order) => order.status == 'delivered' && order.cod > 0,
    );
    final credits = await _creditedCod(
      codOrders.map((order) => order.id).toList(),
    );
    var credited = 0;
    final pendingOrders = <BusinessPendingCod>[];
    for (final order in codOrders) {
      final amount = (credits[order.id] ?? 0).clamp(0, order.cod);
      credited += amount;
      if (amount < order.cod)
        pendingOrders.add((order: order, credited: amount));
    }
    pendingOrders.sort((a, b) {
      final byDate = a.order.eventAt.compareTo(b.order.eventAt);
      return byDate != 0 ? byDate : a.order.id.compareTo(b.order.id);
    });
    return BusinessSettlement(
      credited: credited,
      pendingOrders: List.unmodifiable(pendingOrders),
    );
  }

  Future<int> walletBalance() async {
    final summary = await _client.rpc('get_customer_wallet_summary').single();
    return (summary['available_balance'] as num).toInt();
  }

  Future<BusinessWalletLimits> walletLimits() async {
    final settings = BusinessSettings.fromJson(
      await _client.rpc<BusinessRow>('get_business_settings'),
    );
    return (minimum: settings.topupMin, maximum: settings.topupMax);
  }

  Future<BusinessWalletCheckout> createWalletTopup(int amount) async {
    try {
      final response = await _client.functions.invoke(
        'payos-create-wallet-topup',
        body: {'wallet': 'business', 'amount': amount},
      );
      final data = response.data;
      if (data is Map) {
        final url = Uri.tryParse('${data['payment_url']}');
        final expiry = DateTime.tryParse('${data['expires_at']}');
        final reference = data['txn_ref'];
        if (url != null &&
            url.scheme == 'https' &&
            url.host == 'pay.payos.vn' &&
            url.userInfo.isEmpty &&
            url.port == 443 &&
            expiry != null &&
            reference is String &&
            RegExp(r'^\d+$').hasMatch(reference)) {
          return (
            amount: amount,
            reference: reference,
            url: url,
            expiresAt: expiry,
          );
        }
      }
      throw const BusinessWalletException(
        'Liên kết thanh toán payOS không hợp lệ.',
      );
    } on FunctionException catch (error) {
      final details = error.details;
      throw BusinessWalletException(switch (details is Map
          ? details['error']
          : null) {
        'TOPUP_AMOUNT_INVALID' =>
          'Số tiền vượt hạn mức hiện tại. Hãy mở lại cửa sổ nạp tiền.',
        'BUSINESS_OWNER_REQUIRED' =>
          'Chỉ chủ doanh nghiệp có thể nạp tiền vào ví này.',
        _ => 'Chưa tạo được liên kết payOS. Hãy thử lại.',
      });
    }
  }

  Future<bool> walletTopupCompleted(String reference) async {
    final row = await _client
        .from('customer_wallet_transactions')
        .select('status')
        .eq('customer_id', _ownerId)
        .eq('transaction_type', 'payos_topup')
        .eq('idempotency_key', 'payos-business-topup:$reference')
        .maybeSingle();
    return row?['status'] == 'completed';
  }

  Future<Map<String, int>> _creditedCod(List<String> ids) async {
    final amounts = <String, int>{};
    for (var index = 0; index < ids.length; index += 80) {
      final batch = ids.skip(index).take(80).toList();
      for (var offset = 0; ; offset += 100) {
        final rows = await _client
            .from('customer_wallet_transactions')
            .select('id,order_id,available_delta')
            .eq('customer_id', _ownerId)
            .eq('transaction_type', 'delivery_credit')
            .eq('status', 'completed')
            .inFilter('order_id', batch)
            .order('id')
            .range(offset, offset + 99);
        for (final row in rows) {
          final id = row['order_id'] as String;
          amounts[id] =
              (amounts[id] ?? 0) + (row['available_delta'] as num).toInt();
        }
        if (rows.length < 100) break;
      }
    }
    return amounts;
  }

  Future<BusinessPage> financeRecords(
    BusinessActivity kind,
    DateTimeRange range, {
    String? query,
    String? type,
    String? orderId,
    int offset = 0,
  }) async {
    final result = await _client.rpc<BusinessRow>(
      'get_business_portal_records',
      params: {
        'p_kind': kind.name,
        'p_start': SupabaseBusinessRepository._start(range),
        'p_end': SupabaseBusinessRepository._end(range),
        'p_query': query,
        'p_type': type,
        'p_order_id': orderId,
        'p_offset': offset,
      },
    );
    return SupabaseBusinessRepository._page(
      result['rows'] as List,
      hasMore: result['has_more'] == true,
    );
  }
}
