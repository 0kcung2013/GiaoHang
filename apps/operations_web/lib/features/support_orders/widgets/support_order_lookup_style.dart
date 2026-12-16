import 'package:flutter/material.dart';

import '../../support/widgets/support_work_theme.dart';
import '../utils/support_order_ui.dart';

/// Chỉ áp dụng cho Tra cứu đơn, kể cả khi mở chi tiết bằng showDialog.
class OrderLookupStyle extends InheritedTheme {
  const OrderLookupStyle({required super.child, super.key});

  static const blue = Color(0xFF1854C7);
  static const blueSoft = Color(0xFFEBF3FF);
  static const navy = Color(0xFF122744);
  static const green = Color(0xFF047354);
  static const red = Color(0xFFBC293B);
  static const amber = Color(0xFF97500B);

  static bool of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<OrderLookupStyle>() != null;

  @override
  Widget wrap(BuildContext context, Widget child) =>
      OrderLookupStyle(child: child);

  @override
  bool updateShouldNotify(OrderLookupStyle oldWidget) => false;

  static TextStyle number({double size = 14, Color color = navy}) =>
      SupportWorkText.sans(
        fontSize: size,
        fontWeight: FontWeight.w700,
        color: color,
      ).copyWith(fontFeatures: SupportWorkText.tabular);
}

class OrderStatusLabel extends StatelessWidget {
  const OrderStatusLabel(this.status, {super.key});
  final String status;

  @override
  Widget build(BuildContext context) {
    final tone = switch (status) {
      'delivered' || 'returned' => OrderLookupStyle.green,
      'cancelled' || 'risk_hold' => OrderLookupStyle.red,
      'assigned' ||
      'confirmed' ||
      'delivering' ||
      'picking_up' => OrderLookupStyle.blue,
      _ => OrderLookupStyle.amber,
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: Color.alphaBlend(tone.withValues(alpha: .09), Colors.white),
        borderRadius: BorderRadius.circular(6),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.circle, size: 6, color: tone),
          const SizedBox(width: 5),
          Flexible(
            child: Text(
              SupportOrderUi.statusLabel(status),
              style: SupportWorkText.sans(
                fontSize: 11.5,
                fontWeight: FontWeight.w700,
                color: tone,
                height: 1.25,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
