import 'package:flutter/material.dart';
import '../../widgets/driver_ui_tokens.dart';
import 'package:giaohang_design/giaohang_design.dart';
import 'package:giaohang_domain/giaohang_domain.dart';
import 'package:go_router/go_router.dart';
import '../../../../../core/models/driver_wallet.dart';
import '../../widgets/driver_stitch_style.dart';
import '../../../violations/driver_violation_repository.dart';
import '../utils/driver_finance_strings.dart';

class WalletTransactionList extends StatelessWidget {
  const WalletTransactionList({
    super.key,
    required this.transactions,
    required this.today,
    this.emptyMessage = DriverFinanceStrings.noTransactions,
  });
  final List<DriverWalletTransaction> transactions;
  final DateTime today;
  final String emptyMessage;

  @override
  Widget build(BuildContext context) {
    if (transactions.isEmpty) {
      return Container(
        width: double.infinity,
        padding: const EdgeInsets.all(AppSpacing.xl2),
        decoration: const BoxDecoration(
          color: DriverColors.bgCard,
          borderRadius: DriverStitchStyle.cardRadius,
        ),
        child: Row(
          children: [
            const Icon(
              Icons.receipt_long_outlined,
              color: DriverStitchStyle.secondary,
            ),
            const SizedBox(width: AppSpacing.md),
            Expanded(child: Text(emptyMessage, style: DriverStitchStyle.body)),
          ],
        ),
      );
    }
    final groups = _groupByVietnamDate(transactions);
    return Column(
      children: [
        for (var index = 0; index < groups.length; index++) ...[
          _TransactionDayGroup(group: groups[index], today: today),
          if (index != groups.length - 1)
            const SizedBox(height: AppSpacing.xl2),
        ],
      ],
    );
  }
}

class _TransactionDayGroup extends StatelessWidget {
  const _TransactionDayGroup({required this.group, required this.today});
  final _WalletTransactionDay group;
  final DateTime today;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Row(
        children: [
          Flexible(
            child: Text(
              _dayLabel(group.date, today),
              style: DriverStitchStyle.caption,
            ),
          ),
          const SizedBox(width: 8),
          const Expanded(
            child: Divider(height: 1, color: DriverStitchStyle.tint),
          ),
        ],
      ),
      const SizedBox(height: AppSpacing.sm),
      Container(
        decoration: const BoxDecoration(
          color: DriverColors.bgCard,
          borderRadius: DriverStitchStyle.cardRadius,
        ),
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.md,
          vertical: AppSpacing.xs,
        ),
        child: Column(
          children: [
            for (var index = 0; index < group.transactions.length; index++) ...[
              _TransactionRow(transaction: group.transactions[index]),
              if (index != group.transactions.length - 1)
                const Divider(height: 1, color: DriverStitchStyle.tint),
            ],
          ],
        ),
      ),
    ],
  );
}

class _TransactionRow extends StatelessWidget {
  const _TransactionRow({required this.transaction});
  final DriverWalletTransaction transaction;

  @override
  Widget build(BuildContext context) {
    final pending = transaction.status == 'pending';
    final failed =
        transaction.status == 'failed' || transaction.status == 'expired';
    final positive = transaction.signedAmount >= 0;
    final color = pending
        ? DriverStitchStyle.secondary
        : failed || !positive
        ? DriverColors.error
        : DriverStitchStyle.success;
    final status = pending
        ? DriverFinanceStrings.pending
        : failed
        ? DriverFinanceStrings.failed
        : DriverFinanceStrings.completed;
    final local = VietnamTime.toWallClock(transaction.createdAt);
    final time =
        '${local.hour.toString().padLeft(2, '0')}:${local.minute.toString().padLeft(2, '0')}';
    final amount =
        '${pending || failed
            ? ''
            : positive
            ? '+'
            : '-'}${formatVnd(transaction.signedAmount.abs())}';
    final badge = Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      decoration: BoxDecoration(
        color: color.withValues(alpha: .1),
        borderRadius: DriverRadius.full,
      ),
      child: Text(
        status,
        style: DriverStitchStyle.caption.copyWith(color: color),
      ),
    );
    return Semantics(
      label: '${transaction.label}, $time, $status, $amount',
      child: LayoutBuilder(
        builder: (context, constraints) {
          final stacked =
              constraints.maxWidth < 300 ||
              MediaQuery.textScalerOf(context).scale(14) > 18;
          final details = Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                transaction.label,
                style: DriverStitchStyle.value.copyWith(fontSize: 14),
              ),
              const SizedBox(height: 4),
              Wrap(
                spacing: 6,
                runSpacing: 4,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  Text(time, style: DriverStitchStyle.small),
                  badge,
                ],
              ),
              if (stacked) ...[
                const SizedBox(height: 8),
                Text(
                  amount,
                  style: DriverStitchStyle.value.copyWith(
                    color: color,
                    fontSize: 15,
                  ),
                ),
              ],
              if (transaction.metadata['goods_recovery_id']
                  case final String id)
                TextButton(
                  onPressed: () => context.push('$driverViolationsPath/$id'),
                  child: const Text('Xem hồ sơ'),
                ),
            ],
          );
          return Padding(
            padding: const EdgeInsets.symmetric(vertical: AppSpacing.md),
            child: Row(
              children: [
                Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    color: color.withValues(alpha: .1),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    pending
                        ? Icons.schedule_rounded
                        : failed
                        ? Icons.close_rounded
                        : transaction.type == 'vnpay_topup'
                        ? Icons.add_card_rounded
                        : positive
                        ? Icons.payments_outlined
                        : Icons.north_east_rounded,
                    color: color,
                    size: 20,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(child: details),
                if (!stacked) ...[
                  const SizedBox(width: 8),
                  Text(
                    amount,
                    style: DriverStitchStyle.value.copyWith(
                      color: color,
                      fontSize: 15,
                    ),
                  ),
                ],
              ],
            ),
          );
        },
      ),
    );
  }
}

class _WalletTransactionDay {
  const _WalletTransactionDay({required this.date, required this.transactions});

  final DateTime date;
  final List<DriverWalletTransaction> transactions;
}

List<_WalletTransactionDay> _groupByVietnamDate(
  List<DriverWalletTransaction> transactions,
) {
  final groups = <DateTime, List<DriverWalletTransaction>>{};
  for (final transaction in transactions) {
    final wallClock = VietnamTime.toWallClock(transaction.createdAt);
    final date = DateTime(wallClock.year, wallClock.month, wallClock.day);
    groups.putIfAbsent(date, () => []).add(transaction);
  }
  final dates = groups.keys.toList()
    ..sort((left, right) => right.compareTo(left));
  return [
    for (final date in dates)
      _WalletTransactionDay(date: date, transactions: groups[date]!),
  ];
}

String _dayLabel(DateTime date, DateTime today) {
  String two(int value) => value.toString().padLeft(2, '0');
  final todayDate = DateTime(today.year, today.month, today.day);
  final difference = todayDate.difference(date).inDays;
  final prefix = switch (difference) {
    0 => 'Hôm nay',
    1 => 'Hôm qua',
    _ => switch (date.weekday) {
      DateTime.monday => 'Thứ Hai',
      DateTime.tuesday => 'Thứ Ba',
      DateTime.wednesday => 'Thứ Tư',
      DateTime.thursday => 'Thứ Năm',
      DateTime.friday => 'Thứ Sáu',
      DateTime.saturday => 'Thứ Bảy',
      _ => 'Chủ Nhật',
    },
  };
  return '$prefix · ${two(date.day)}/${two(date.month)}/${date.year}';
}
