import 'package:flutter/material.dart';
import 'package:giaohang_design/giaohang_design.dart';

import '../../support/widgets/support_lookup_rows.dart';
import '../models/support_order.dart';
import '../utils/support_order_ui.dart';

class SupportOrderCard extends StatelessWidget {
  const SupportOrderCard({required this.order, required this.onTap, super.key});

  static const columns = [
    SupportLookupColumn('Mã đơn', flex: 2),
    SupportLookupColumn('Lấy → Giao', flex: 5),
    SupportLookupColumn('Tài xế', flex: 2),
    SupportLookupColumn('Trạng thái', flex: 2),
    SupportLookupColumn('Cập nhật', flex: 2),
  ];

  final SupportOrder order;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => SupportLookupRow(
    columns: columns,
    onOpen: onTap,
    cells: [
      Text(order.trackingCode, style: AppTextStyles.mono),
      Text(
        '${order.pickupAddress} → ${order.deliveryAddress}',
        style: AppTextStyles.bodySmall,
        maxLines: 2,
        overflow: TextOverflow.ellipsis,
      ),
      Text(
        order.information.driver?.name ?? '—',
        style: AppTextStyles.bodySmall,
      ),
      Text(
        SupportOrderUi.statusLabel(order.status),
        style: AppTextStyles.labelSmall,
      ),
      Text(
        SupportOrderUi.formatDateTime(order.updatedAt),
        style: AppTextStyles.bodySmall,
      ),
    ],
  );
}
