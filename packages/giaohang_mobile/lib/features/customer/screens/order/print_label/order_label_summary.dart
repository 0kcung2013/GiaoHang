import 'dart:math' as math;

import '../../../../../core/models/order_model.dart';

class OrderLabelSummary {
  const OrderLabelSummary({
    required this.code,
    required this.status,
    required this.amount,
  });

  factory OrderLabelSummary.fromOrder(OrderModel order) {
    final code = order.trackingCode.trim();
    return OrderLabelSummary(
      code: code.isEmpty
          ? '#${order.id.substring(0, math.min(order.id.length, 8))}'
          : code,
      status: order.status,
      amount: order.receiverCollectionAmount > 0
          ? order.receiverCollectionAmount
          : order.codCollectionAmount,
    );
  }

  final String code;
  final String status;
  final int amount;

  String get formattedAmount =>
      '${amount.toString().replaceAllMapped(RegExp(r'(\d)(?=(\d{3})+(?!\d))'), (match) => '${match[1]}.')} ₫';

  Uri scanLink(Uri appUri, {required String statusLabel}) {
    final fields = Uri(
      queryParameters: {'m': code, 's': statusLabel, 'c': '$amount'},
    );
    return appUri.resolve('tra-cuu.html').replace(fragment: fields.query);
  }
}
