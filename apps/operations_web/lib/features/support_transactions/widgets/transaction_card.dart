import 'package:flutter/material.dart';
import 'package:giaohang_design/giaohang_design.dart';

import '../../support/widgets/support_lookup_rows.dart';
import '../models/support_transaction.dart';
import '../utils/transaction_ui.dart';
import 'transaction_status.dart';

class TransactionCard extends StatelessWidget {
  const TransactionCard({
    required this.transaction,
    required this.onTap,
    super.key,
  });

  static const columns = [
    SupportLookupColumn('Mã giao dịch', flex: 4),
    SupportLookupColumn('Mã đơn', flex: 2),
    SupportLookupColumn('Số tiền', flex: 2, numeric: true),
    SupportLookupColumn('Trạng thái', flex: 3),
    SupportLookupColumn('Thời điểm', flex: 3),
  ];

  final SupportTransaction transaction;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final tx = transaction;
    return SupportLookupRow(
      columns: columns,
      onOpen: onTap,
      cells: [
        Text(
          tx.displayReference,
          style: AppTextStyles.mono,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
        ),
        Text(tx.trackingCode ?? '—', style: AppTextStyles.bodySmall),
        Text(
          TransactionUi.money(tx.amount),
          textAlign: TextAlign.end,
          style: AppTextStyles.labelMedium,
        ),
        TransactionStatus(tx.status),
        Text(TransactionUi.date(tx.createdAt), style: AppTextStyles.bodySmall),
      ],
    );
  }
}
