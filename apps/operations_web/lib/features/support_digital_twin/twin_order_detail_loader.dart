import 'package:giaohang_domain/giaohang_domain.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../support_orders/data/support_order_contacts_loader.dart';
import '../support_orders/data/support_order_repository.dart';
import '../support_orders/data/support_order_selection.dart';
import '../support_orders/models/support_order.dart';
import '../support_orders/models/support_order_proof.dart';

/// Tải chi tiết một đơn hàng theo yêu cầu khi CSKH bấm vào đúng đơn trong
/// Trung tâm điều hành (chỉ đọc; không nạp PII vào snapshot tổng quan).
Future<Map<String, dynamic>?> loadTwinOrderDetail(
  SupabaseClient client,
  String orderId,
) async {
  final rawOrder = await client
      .from('orders')
      .select(supportOrderSelection)
      .eq('id', orderId)
      .maybeSingle();
  if (rawOrder == null) return null;

  final orderMap = Map<String, dynamic>.from(rawOrder);
  final repo = SupabaseSupportOrderRepository(client);

  final results = await Future.wait([
    SupabaseSupportOrderContactsLoader(
      client,
    ).fetch([orderId]).catchError((_) => const SupportOrderContacts.empty()),
    client
        .from('order_items')
        .select('name, quantity, price')
        .eq('order_id', orderId)
        .then((rows) => List<Map<String, dynamic>>.from(rows))
        .catchError((_) => <Map<String, dynamic>>[]),
    repo
        .fetchStatusLogs(orderId)
        .catchError((_) => const <SupportOrderStatusLog>[]),
    repo
        .fetchDeliveryProofs(orderId)
        .catchError((_) => const <SupportOrderProof>[]),
  ]);

  final contacts = results[0] as SupportOrderContacts;
  final items = results[1] as List<Map<String, dynamic>>;
  final logs = results[2] as List<SupportOrderStatusLog>;
  final proofs = results[3] as List<SupportOrderProof>;

  final enriched = contacts.enrichOrder(orderMap);
  final customer = enriched['customer'] as Map?;
  final driver = enriched['driver'] as Map?;

  final resolvedProofs = <Map<String, dynamic>>[];
  for (final proof in proofs) {
    final path = proof.storagePath.trim();
    if (path.isEmpty) continue;
    String? url;
    try {
      url = await repo.resolveDeliveryProofUrl(path);
    } catch (_) {
      url = null;
    }
    resolvedProofs.add({
      'stage': proof.stage,
      'captured_at': proof.capturedAt.toUtc().toIso8601String(),
      'url': url,
    });
  }

  String? itemImageUrl;
  final rawItemImg = enriched['item_image_url']?.toString().trim();
  if (rawItemImg != null && rawItemImg.isNotEmpty) {
    try {
      itemImageUrl = await repo.resolveDeliveryProofUrl(rawItemImg);
    } catch (_) {
      itemImageUrl = null;
    }
  }

  String? clean(Object? value) {
    final text = value?.toString().trim();
    if (text == null || text.isEmpty) return null;
    return repairUtf8Mojibake(text);
  }

  return {
    'id': enriched['id']?.toString(),
    'tracking_code': clean(enriched['tracking_code']),
    'status': clean(enriched['status']),
    'service_type': clean(enriched['service_type']),
    'pickup_address': clean(enriched['pickup_address']),
    'delivery_address': clean(enriched['delivery_address']),
    'created_at': enriched['created_at']?.toString(),
    'estimated_pickup_at': enriched['estimated_pickup_at']?.toString(),
    'estimated_delivery_at': enriched['estimated_delivery_at']?.toString(),
    'actual_picked_up_at': enriched['actual_picked_up_at']?.toString(),
    'actual_delivered_at': enriched['actual_delivered_at']?.toString(),
    'cancelled_at': enriched['cancelled_at']?.toString(),
    'customer_name': clean(customer?['full_name']),
    'customer_phone': clean(customer?['phone']),
    'recipient_name': clean(enriched['recipient_name']),
    'recipient_phone': clean(enriched['recipient_phone']),
    'driver_name': clean(driver?['full_name']),
    'driver_phone': clean(driver?['phone']),
    'item_name': clean(enriched['item_name']),
    'item_category': clean(enriched['item_category']),
    'item_description': clean(enriched['item_description']),
    'item_weight_kg': enriched['item_weight_kg'],
    'item_image_url': itemImageUrl,
    'note': clean(enriched['note']),
    'status_note': clean(enriched['status_note']),
    'total_price': enriched['total_price'],
    'delivery_fee': enriched['delivery_fee'],
    'goods_value': enriched['goods_value'],
    'cod_collection_amount': enriched['cod_collection_amount'],
    'receiver_collection_amount': enriched['receiver_collection_amount'],
    'payment_method': clean(enriched['payment_method']),
    'payment_status': clean(enriched['payment_status']),
    'delivery_fee_payer': clean(enriched['delivery_fee_payer']),
    'items': [
      for (final item in items)
        {
          'name': clean(item['name']) ?? 'Hàng hóa',
          'quantity': item['quantity'] ?? 1,
          'price': item['price'] ?? 0,
        },
    ],
    'logs': [
      for (final log in logs)
        {
          'status': log.status,
          'title': log.displayTitle,
          'description': log.displayDescription,
          'created_at': log.createdAt.toUtc().toIso8601String(),
        },
    ],
    'proofs': resolvedProofs,
  };
}

/// Tìm nhanh đơn hàng theo mã vận đơn trên toàn hệ thống (chỉ đọc, không trả PII).
Future<List<Map<String, dynamic>>> searchTwinOrders(
  SupabaseClient client,
  String rawQuery,
) async {
  final needle = rawQuery.trim();
  if (needle.length < 2) return const [];
  final rows = await client
      .from('orders')
      .select(
        'id, tracking_code, status, pickup_lat, pickup_lng, created_at, '
        'item_category, driver_id, estimated_delivery_at, actual_delivered_at',
      )
      .ilike('tracking_code', '%$needle%')
      .order('created_at', ascending: false)
      .limit(10);

  return [
    for (final raw in rows)
      () {
        final r = Map<String, dynamic>.from(raw);
        final driverId = r['driver_id']?.toString();
        final estimated = DateTime.tryParse(
          r['estimated_delivery_at']?.toString() ?? '',
        );
        final delivered = DateTime.tryParse(
          r['actual_delivered_at']?.toString() ?? '',
        );
        final late =
            estimated != null &&
            delivered != null &&
            delivered.isAfter(estimated);
        return {
          'id': r['id']?.toString(),
          'code': r['tracking_code']?.toString(),
          'status': r['status']?.toString(),
          'lat': (r['pickup_lat'] as num?)?.toDouble(),
          'lng': (r['pickup_lng'] as num?)?.toDouble(),
          'created_at': r['created_at']?.toString(),
          'item_category': r['item_category']?.toString(),
          'driver_code': driverId != null && driverId.length >= 4
              ? 'TX-${driverId.substring(0, 4).toUpperCase()}'
              : null,
          'late': late,
        };
      }(),
  ];
}
