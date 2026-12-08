import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../business_format.dart';
import '../business_sections.dart';
import '../data/business_repository.dart';
import 'business_charts.dart';
import 'business_record_list.dart';

class BusinessPendingCodList extends StatelessWidget {
  const BusinessPendingCodList({super.key, required this.totals});

  final BusinessSettlement totals;

  @override
  Widget build(BuildContext context) {
    final orders = totals.pendingOrders;
    const pageSize = 50;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        BusinessChartTitle(
          'Đơn chờ ghi có COD',
          note: '${orders.length} đơn · ${businessCurrency(totals.pending)}',
        ),
        const SizedBox(height: 10),
        BusinessRecordList(
          key: const ValueKey('business-pending-cod-records'),
          loadPage: (offset) async => (
            rows: [
              for (final row in orders.skip(offset).take(pageSize))
                {
                  'id': row.order.id,
                  'code': row.order.code,
                  'delivered_at': row.order.eventAt.toIso8601String(),
                  'cod': row.order.cod,
                  'credited': row.credited,
                  'pending': row.order.cod - row.credited,
                },
            ],
            hasMore: offset + pageSize < orders.length,
          ),
          emptyMessage: 'Không có đơn chờ ghi có COD trong kỳ.',
          headers: const [
            (text: 'Mã vận đơn', width: 2),
            (text: 'Thời điểm giao', width: 3),
            (text: 'COD phải thu', width: 2),
            (text: 'Đã ghi có', width: 2),
            (text: 'Còn chờ', width: 2),
          ],
          cells: (row) => [
            (text: businessValue(row['code']), width: 2),
            (text: businessWhen(row['delivered_at']), width: 3),
            (text: businessCurrency(row['cod']), width: 2),
            (text: businessCurrency(row['credited']), width: 2),
            (text: businessCurrency(row['pending']), width: 2),
          ],
          open: (row) =>
              context.push('${BusinessSection.orders.path}/${row['id']}'),
        ),
      ],
    );
  }
}
