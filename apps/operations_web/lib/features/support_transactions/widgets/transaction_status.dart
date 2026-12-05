import 'package:flutter/material.dart';
import 'package:giaohang_design/giaohang_design.dart';

import '../utils/transaction_ui.dart';
import 'transaction_hud.dart';

class TransactionStatus extends StatelessWidget {
  const TransactionStatus(this.status, {super.key});
  final String status;
  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final color = isDark
        ? transactionStatusHudColor(status)
        : TransactionUi.statusColor(status);
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.sm,
        vertical: 2,
      ),
      decoration: BoxDecoration(
        color: color.withValues(alpha: isDark ? 0.16 : 0.10),
        borderRadius: AppRadius.sm,
        border: isDark
            ? Border.all(color: color.withValues(alpha: 0.45))
            : null,
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            switch (status) {
              'completed' || 'refunded' => Icons.check_circle_outline_rounded,
              'failed' || 'expired' => Icons.error_outline_rounded,
              _ => Icons.schedule_rounded,
            },
            size: 14,
            color: color,
          ),
          const SizedBox(width: 4),
          Flexible(
            child: Text(
              TransactionUi.status(status),
              style: AppTextStyles.labelSmall.copyWith(
                color: color,
                fontSize: isDark ? 10.5 : null,
                fontWeight: isDark ? FontWeight.w700 : null,
                letterSpacing: isDark ? 0 : null,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
