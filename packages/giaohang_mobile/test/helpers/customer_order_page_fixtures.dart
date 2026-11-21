import 'package:giaohang_mobile/core/providers/customer_providers.dart';
import 'package:giaohang_mobile/features/customer/screens/order/data/customer_order_page_provider.dart';
import 'package:giaohang_mobile/features/customer/screens/order/utils/order_history_filter.dart';

final orderPageFixtureOverride = customerOrderPageProvider.overrideWith((
  ref,
  request,
) async {
  final all = await ref.watch(
    customerOrdersProvider(request.customerId).future,
  );
  final visible = filterCustomerOrders(
    all,
    history: request.history,
    query: request.query,
    filter: OrderHistoryFilter(
      period: request.period,
      status: request.status,
      start: request.start,
      end: request.end,
    ),
    now: DateTime.now(),
  );
  final page = request.page.clamp(
    0,
    ((visible.length - 1) / 5).floor().clamp(0, 1 << 30),
  );
  return CustomerOrderPage(
    orders: visible.skip(page * 5).take(5).toList(),
    total: visible.length,
    page: page,
  );
});
