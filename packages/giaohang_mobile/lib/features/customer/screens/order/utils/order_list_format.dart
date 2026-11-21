import '../../../../../core/models/order_model.dart';
import 'order_hub_strings.dart';

String orderListCode(OrderModel order) => order.trackingCode.trim().isNotEmpty
    ? order.trackingCode.trim()
    : '#${order.id.substring(0, order.id.length.clamp(0, 8))}';

String orderListPrice(num price) =>
    price <= 0 ? OrderHubStrings.noFee : orderMoney(price);

String orderMoney(num price) =>
    '${price.toStringAsFixed(0).replaceAllMapped(RegExp(r'(\d)(?=(\d{3})+(?!\d))'), (m) => '${m[1]}.')}đ';
