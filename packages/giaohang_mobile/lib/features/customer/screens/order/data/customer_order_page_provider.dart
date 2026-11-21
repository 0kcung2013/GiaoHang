import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../../../../core/models/order_model.dart';
import '../../../../../core/providers/customer_providers.dart';
import '../utils/order_history_filter.dart';

typedef CustomerOrderPageRequest = ({
  String customerId,
  bool history,
  String query,
  int page,
  OrderPeriod period,
  OrderHistoryStatus status,
  DateTime? start,
  DateTime? end,
});

class CustomerOrderPage {
  const CustomerOrderPage({
    required this.orders,
    required this.total,
    required this.page,
  });
  final List<OrderModel> orders;
  final int total, page;
  static const pageSize = 5;
  int get pageCount => (total / pageSize).ceil().clamp(1, 1 << 30);
  factory CustomerOrderPage.fromJson(Map<String, dynamic> json) =>
      CustomerOrderPage(
        orders: (json['orders'] as List)
            .map(
              (row) =>
                  OrderModel.fromJson(Map<String, dynamic>.from(row as Map)),
            )
            .toList(),
        total: (json['total'] as num).toInt(),
        page: (json['page'] as num).toInt(),
      );
}

Map<String, dynamic> customerOrderPageParams(
  CustomerOrderPageRequest request, {
  DateTime? now,
}) {
  final today = calendarDay(now ?? DateTime.now());
  final from = switch (request.period) {
    OrderPeriod.all => null,
    OrderPeriod.today => today,
    OrderPeriod.week => DateTime(today.year, today.month, today.day - 6),
    OrderPeriod.month => DateTime(today.year, today.month),
    OrderPeriod.custom =>
      request.start == null ? null : calendarDay(request.start!),
  };
  final last = request.period == OrderPeriod.custom && request.end != null
      ? calendarDay(request.end!)
      : today;
  final until = DateTime(last.year, last.month, last.day + 1);
  return {
    'p_customer_id': request.customerId,
    'p_history': request.history,
    'p_query': request.query.trim(),
    'p_status': request.history ? request.status.name : 'all',
    'p_page': request.page,
    'p_from': request.history ? from?.toUtc().toIso8601String() : null,
    'p_until': request.history && from != null
        ? until.toUtc().toIso8601String()
        : null,
  };
}

final customerOrderPageProvider = FutureProvider.autoDispose
    .family<CustomerOrderPage, CustomerOrderPageRequest>((ref, request) async {
      ref.watch(customerOrderListRevisionProvider(request.customerId));
      final response = await Supabase.instance.client.rpc(
        'list_customer_order_page',
        params: customerOrderPageParams(request),
      );
      return CustomerOrderPage.fromJson(
        Map<String, dynamic>.from(response as Map),
      );
    });
