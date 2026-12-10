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
    final recovery = row['recovery'] as Map;
    final money = _RecoveryAmounts(row);
    final expires = DateTime.tryParse('${row['expires_at']}');
    final points = row['active'] == true ? row['points'] ?? 0 : 0;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: AppSpacing.md,
      children: [
        _RecoverySection(
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: AppSpacing.md,
              children: [
                const _RecoveryIcon(Icons.receipt_long_outlined),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    spacing: AppSpacing.xs,
                    children: [
                      Text(
                        'Truy thu hàng hóa',
                        style: AppTextStyles.labelSmall,
                      ),
                      Text(
                        'Đơn ${row['tracking_code'] ?? '—'}',
                        style: AppTextStyles.headingMedium,
                      ),
                      Text(
                        violationStatus(row),
                        style: AppTextStyles.labelMedium.copyWith(
                          color: DriverColors.accentInk,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const Divider(height: AppSpacing.md, color: DriverColors.border),
            Text(
              goodsRecoveryCategories[recovery['category']] ?? 'Kết luận xử lý',
              style: AppTextStyles.labelLarge,
            ),
            if (row['reason'] case final String reason)
              Text(reason, style: AppTextStyles.bodyMedium),
            DriverGoodsRecoveryBalance(row: row),
          ],
        ),
        _RecoverySection(
          children: [
            Text('Đối soát khoản thu', style: AppTextStyles.headingSmall),
            _RecoveryLine('Thiệt hại đã xác minh', formatVnd(money.loss)),
            if (money.gross > money.loss)
              _RecoveryLine(
                'Khoản bổ sung 50%',
                '+${formatVnd(money.gross - money.loss)}',
              ),
            _RecoveryLine('Tổng truy thu ban đầu', formatVnd(money.gross)),
            _RecoveryLine('Đã cấn trừ từ COD/sự cố', _deduction(money.covered)),
            if (money.due < money.gross - money.covered)
              _RecoveryLine(
                'Đã giảm theo quyết định',
                _deduction(money.gross - money.covered - money.due),
              ),
            const Divider(height: AppSpacing.sm, color: DriverColors.border),
            _RecoveryLine(
              'Truy thu theo quyết định',
              formatVnd(money.due),
              bold: true,
            ),
            if (money.refunded > 0)
              _RecoveryLine('Đã hoàn vào ví', formatVnd(money.refunded)),
          ],
        ),
        _RecoverySection(
          children: [
            Text('Hiệu lực và kháng cáo', style: AppTextStyles.headingSmall),
            _RecoveryLine('Điểm còn hiệu lực', '$points điểm'),
            if (expires != null)
              _RecoveryLine('Hết hiệu lực điểm', formatOrderDateTime(expires)),
            if (row['point_note'] case final String note)
              _RecoveryLine('Điều chỉnh điểm', note),
            if (_recoveryMeasure(row, recovery) case final String measure)
              _RecoveryLine('Biện pháp', measure),
            if (row['appeal_state'] == null)
              if (driverRecoveryTime(recovery['appeal_deadline'])
                  case final String deadline)
                _RecoveryLine('Hạn kháng cáo', '$deadline (GMT+7)', bold: true),
          ],
        ),
      ],
    );
  }
}

class DriverGoodsRecoveryBalance extends StatelessWidget {
  const DriverGoodsRecoveryBalance({super.key, required this.row});
  final ViolationRow row;

  @override
  Widget build(BuildContext context) {
    final money = _RecoveryAmounts(row);
    final pending = row['appeal_state'] == 'pending';
    return LayoutBuilder(
      builder: (context, constraints) {
        final stack =
            constraints.maxWidth < 220 ||
            MediaQuery.textScalerOf(context).scale(14) > 18;
        final items = [
          _BalanceTile(
            label: 'Đã trừ thêm từ ví',
            value: formatVnd(money.collected + money.refunded),
          ),
          _BalanceTile(
            label: pending ? 'Tạm dừng thu' : 'Còn phải thu',
            value: formatVnd(money.due - money.collected),
            highlight: money.due > money.collected,
          ),
        ];
        return stack
            ? Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                spacing: AppSpacing.sm,
                children: items,
              )
            : Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: AppSpacing.sm,
                children: [for (final item in items) Expanded(child: item)],
              );
      },
    );
  }
}

class _RecoveryAmounts {
  _RecoveryAmounts(ViolationRow row) {
    final recovery = row['recovery'] as Map;
    gross = (recovery['gross_amount'] as num?)?.toInt() ?? 0;
    loss = (row['loss_amount'] as num?)?.toInt() ?? gross;
    covered = (recovery['covered_amount'] as num?)?.toInt() ?? 0;
    due = (recovery['amount_due'] as num?)?.toInt() ?? 0;
    collected = (recovery['amount_collected'] as num?)?.toInt() ?? 0;
    refunded = (recovery['amount_refunded'] as num?)?.toInt() ?? 0;
  }

  late final int gross, loss, covered, due, collected, refunded;
}

String _deduction(int value) => '${value > 0 ? '−' : ''}${formatVnd(value)}';

String? _recoveryMeasure(ViolationRow row, Map recovery) {
  if (row['appeal_state'] == 'revoked') return null;
  if (row['appeal_state'] == 'pending' &&
      ((recovery['remaining_lock_seconds'] as num?) ?? 0) > 0) {
    return 'Tạm dừng khóa nhận đơn khi xét kháng cáo';
  }
  final lock = DateTime.tryParse('${recovery['locked_until']}');
  if (lock != null && lock.isAfter(DateTime.now())) {
    return 'Mở nhận đơn lúc ${formatOrderDateTime(lock)} (GMT+7)';
  }
  return recovery['measure'] == 'lock'
      ? 'Đã hết thời hạn khóa nhận đơn'
      : goodsRecoveryMeasures[recovery['measure']];
}

class _RecoverySection extends StatelessWidget {
  const _RecoverySection({required this.children});
  final List<Widget> children;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(AppSpacing.lg),
    decoration: BoxDecoration(
      color: DriverColors.bgCard,
      borderRadius: DriverRadius.lg,
      border: Border.all(color: DriverColors.border),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: AppSpacing.sm,
      children: children,
    ),
  );
}

class _RecoveryIcon extends StatelessWidget {
  const _RecoveryIcon(this.icon);
  final IconData icon;

  @override
  Widget build(BuildContext context) => Container(
    width: 46,
    height: 46,
    decoration: const BoxDecoration(
      color: DriverColors.bgWarm,
      borderRadius: DriverRadius.sm,
    ),
    child: Icon(icon, color: DriverColors.accentInk),
  );
}

class _BalanceTile extends StatelessWidget {
  const _BalanceTile({
    required this.label,
    required this.value,
    this.highlight = false,
  });
  final String label, value;
  final bool highlight;

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: BoxDecoration(
      color: highlight ? DriverColors.bgWarm : DriverColors.bgLight,
      borderRadius: DriverRadius.sm,
    ),
    child: Padding(
      padding: const EdgeInsets.all(AppSpacing.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: AppSpacing.xs,
        children: [
          Text(
            label,
            style: AppTextStyles.bodySmall.copyWith(
              color: DriverColors.textSecondary,
            ),
          ),
          Text(
            value,
            style: AppTextStyles.headingSmall.copyWith(
              color: highlight
                  ? DriverColors.accentInk
                  : DriverColors.textPrimary,
            ),
          ),
        ],
      ),
    ),
  );
}

class _RecoveryLine extends StatelessWidget {
  const _RecoveryLine(this.label, this.value, {this.bold = false});
  final String label, value;
  final bool bold;

  @override
  Widget build(BuildContext context) => Row(
    crossAxisAlignment: CrossAxisAlignment.start,
    spacing: AppSpacing.sm,
    children: [
      Expanded(flex: 3, child: Text(label, style: AppTextStyles.bodyMedium)),
      Flexible(
        flex: 2,
        child: Align(
          alignment: Alignment.centerRight,
          child: Text(
            value,
            textAlign: TextAlign.end,
            style: bold ? AppTextStyles.labelLarge : AppTextStyles.labelMedium,
          ),
        ),
      ),
    ],
  );
}
