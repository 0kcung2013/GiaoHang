import 'package:flutter/material.dart';
import 'package:giaohang_design/giaohang_design.dart';
import 'package:giaohang_domain/giaohang_domain.dart';

import '../../../core/utils/order_date_formatter.dart';
import '../screens/widgets/driver_ui_tokens.dart';
import 'driver_violation_repository.dart';

String? driverRecoveryTime(Object? value) {
  final time = DateTime.tryParse('$value');
  return time == null ? null : formatOrderDateTime(time);
}

class DriverGoodsRecoverySummary extends StatelessWidget {
  const DriverGoodsRecoverySummary({super.key, required this.row});
  final ViolationRow row;

  @override
  Widget build(BuildContext context) {
    final data = row['recovery'] as Map;
    final paused = row['appeal_state'] == 'pending';
    final revoked = row['appeal_state'] == 'revoked';
    final due = data['amount_due'] as int;
    final collected = data['amount_collected'] as int;
    final refunded = data['amount_refunded'] as int? ?? 0;
    final covered = data['covered_amount'] as int;
    final gross = data['gross_amount'] as int;
    final loss = row['loss_amount'] as int? ?? gross;
    final initialDue = gross - covered;
    final lock = DateTime.tryParse('${data['locked_until']}');
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: AppSpacing.sm,
      children: [
        DecoratedBox(
          decoration: const BoxDecoration(
            color: DriverColors.bgLight,
            borderRadius: DriverRadius.lg,
          ),
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.md),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: AppSpacing.xs,
              children: [
                Text(
                  'Chi tiết các khoản tiền',
                  style: AppTextStyles.labelLarge,
                ),
                Text('Thiệt hại đã xác minh · ${formatVnd(loss)}'),
                if (gross > loss)
                  Text('Khoản bổ sung 50% · +${formatVnd(gross - loss)}'),
                Text('Tổng truy thu ban đầu · ${formatVnd(gross)}'),
                Text(
                  'Đã cấn trừ từ COD/sự cố · ${covered > 0 ? '−' : ''}${formatVnd(covered)}',
                ),
                if (due < initialDue)
                  Text(
                    'Đã giảm theo quyết định · −${formatVnd(initialDue - due)}',
                  ),
                const Divider(
                  height: AppSpacing.md,
                  color: DriverColors.border,
                ),
                Text(
                  'Phải thu thêm · ${formatVnd(due)}',
                  style: AppTextStyles.labelLarge,
                ),
                Text('Đã trừ thêm từ ví · ${formatVnd(collected + refunded)}'),
                if (refunded > 0)
                  Text('Đã hoàn vào ví · ${formatVnd(refunded)}'),
                Text(
                  '${paused ? 'Tạm dừng thu' : 'Còn phải thu'} · ${formatVnd(due - collected)}',
                ),
              ],
            ),
          ),
        ),
        if (!revoked)
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Icon(Icons.shield_outlined, size: 20),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: Text(
                  paused && (data['remaining_lock_seconds'] as int) > 0
                      ? 'Tạm dừng khóa nhận đơn khi xét kháng cáo'
                      : lock != null && lock.isAfter(DateTime.now())
                      ? 'Mở nhận đơn · ${driverRecoveryTime(lock.toIso8601String())} (GMT+7)'
                      : data['measure'] == 'lock'
                      ? 'Đã hết thời hạn khóa của hồ sơ này'
                      : goodsRecoveryMeasures[data['measure']] ?? '—',
                ),
              ),
            ],
          ),
        if (row['appeal_state'] == null)
          if (driverRecoveryTime(data['appeal_deadline'])
              case final String deadline)
            Text('Hạn kháng cáo · $deadline (GMT+7)'),
      ],
    );
  }
}
