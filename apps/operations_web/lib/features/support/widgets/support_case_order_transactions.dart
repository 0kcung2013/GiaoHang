import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:giaohang_design/giaohang_design.dart';
import 'package:giaohang_domain/giaohang_domain.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../support_transactions/data/transaction_repository.dart';
import '../../support_transactions/dialogs/transaction_detail_dialog.dart';
import '../../support_transactions/models/support_transaction.dart';
import '../../support_transactions/utils/transaction_ui.dart';
import '../../support_transactions/widgets/transaction_status.dart';
import 'support_work_theme.dart';

class SupportCaseOrderTransactions extends StatefulWidget {
  const SupportCaseOrderTransactions({
    required this.order,
    this.repository,
    super.key,
  });

  final RiskOrderSummary order;
  final TransactionRepository? repository;

  @override
  State<SupportCaseOrderTransactions> createState() =>
      _SupportCaseOrderTransactionsState();
}

class _SupportCaseOrderTransactionsState
    extends State<SupportCaseOrderTransactions> {
  late final _repository =
      widget.repository ??
      SupabaseTransactionRepository(Supabase.instance.client);
  late var _result = _load();

  Future<({List<SupportTransaction> rows, DateTime serverNow})> _load() async {
    final results = await Future.wait([
      _loadGroup(TransactionGroup.payments),
      _loadGroup(TransactionGroup.refunds),
    ]);
    final rows = {
      for (final result in results)
        for (final row in result.rows) row.key: row,
    };
    return (
      rows: rows.values.toList()
        ..sort((a, b) => b.createdAt.compareTo(a.createdAt)),
      serverNow: results.first.serverNow,
    );
  }

  Future<TransactionPage> _loadGroup(TransactionGroup group) async {
    final rows = <SupportTransaction>[];
    SupportTransaction? before;
    TransactionPage page;
    do {
      page = await _repository.fetch(
        group: group,
        search: widget.order.trackingCode,
        before: before,
      );
      rows.addAll(page.rows.where((row) => row.orderId == widget.order.id));
      before = page.rows.lastOrNull;
    } while (page.hasMore);
    return TransactionPage(
      rows: rows,
      hasMore: false,
      serverNow: page.serverNow,
    );
  }

  bool _isIncoming(SupportTransaction row) {
    if (const {
      'delivery_fee_refund',
      'cod_release',
      'vnpay_topup',
    }.contains(row.kind)) {
      return true;
    }
    final delta = row.availableDelta;
    return delta != null && delta > 0;
  }

  String _shortRef(String ref) {
    final clean = ref.trim();
    if (clean.length <= 14) return clean;
    return '${clean.substring(0, 8)}…${clean.substring(clean.length - 4)}';
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return FutureBuilder(
      future: _result,
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return ListTile(
            contentPadding: EdgeInsets.zero,
            title: Text(
              'Chưa tải được giao dịch của đơn.',
              style: isDark
                  ? SupportWorkText.sans(
                      fontSize: 13,
                      color: SupportWorkColors.error,
                    )
                  : null,
            ),
            trailing: TextButton(
              onPressed: () => setState(() => _result = _load()),
              child: const Text('Thử lại'),
            ),
          );
        }
        final data = snapshot.data;
        if (data == null) {
          return LinearProgressIndicator(
            minHeight: 2,
            color: isDark ? SupportWorkColors.cyan : AppColors.accent,
            backgroundColor: isDark ? SupportWorkColors.border : null,
          );
        }
        if (!isDark) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text('Giao dịch của đơn', style: AppTextStyles.headingSmall),
              if (data.rows.isEmpty)
                const Text('Chưa có giao dịch ghi nhận cho đơn này.'),
              for (final row in data.rows)
                ListTile(
                  title: Text(
                    '${TransactionUi.kind(row)} · ${TransactionUi.money(row.amount)}',
                  ),
                  subtitle: Text(
                    '${row.displayReference} · ${TransactionUi.date(row.createdAt)}',
                  ),
                  trailing: TransactionStatus(row.status),
                  onTap: () => showDialog<void>(
                    context: context,
                    builder: (_) => TransactionDetailDialog(
                      transaction: row,
                      repository: _repository,
                      serverNow: data.serverNow,
                    ),
                  ),
                ),
            ],
          );
        }

        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              'Giao dịch của đơn',
              style: SupportWorkText.sans(
                fontSize: 14,
                fontWeight: FontWeight.w700,
                color: SupportWorkColors.text,
              ),
            ),
            const SizedBox(height: 8),
            if (data.rows.isEmpty)
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: SupportWorkColors.bgPage,
                  borderRadius: SupportWorkRadius.controlBorder,
                  border: Border.all(color: SupportWorkColors.border),
                ),
                child: Text(
                  'Chưa có giao dịch ghi nhận cho đơn này.',
                  style: SupportWorkText.sans(
                    fontSize: 13,
                    color: SupportWorkColors.textSecondary,
                  ),
                ),
              )
            else
              Container(
                decoration: BoxDecoration(
                  color: SupportWorkColors.bgPage,
                  borderRadius: SupportWorkRadius.controlBorder,
                  border: Border.all(color: SupportWorkColors.border),
                ),
                clipBehavior: Clip.antiAlias,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    for (var i = 0; i < data.rows.length; i++) ...[
                      if (i > 0)
                        const Divider(
                          height: 1,
                          thickness: 1,
                          color: SupportWorkColors.border,
                        ),
                      _TransactionTableRow(
                        row: data.rows[i],
                        incoming: _isIncoming(data.rows[i]),
                        shortRef: _shortRef(data.rows[i].displayReference),
                        onTap: () => showDialog<void>(
                          context: context,
                          builder: (_) => TransactionDetailDialog(
                            transaction: data.rows[i],
                            repository: _repository,
                            serverNow: data.serverNow,
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
          ],
        );
      },
    );
  }
}

class _TransactionTableRow extends StatelessWidget {
  const _TransactionTableRow({
    required this.row,
    required this.incoming,
    required this.shortRef,
    required this.onTap,
  });

  final SupportTransaction row;
  final bool incoming;
  final String shortRef;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final amountText =
        '${incoming ? '+' : '\u2212'}${TransactionUi.money(row.amount.abs())}';
    final statusStyle = switch (row.status) {
      'completed' || 'refunded' => (
        fg: SupportWorkColors.success,
        bg: SupportWorkColors.successSoft,
        border: SupportWorkColors.successBorder,
        icon: CupertinoIcons.checkmark_alt_circle_fill,
      ),
      'failed' || 'expired' => (
        fg: SupportWorkColors.error,
        bg: SupportWorkColors.errorSoft,
        border: SupportWorkColors.errorBorder,
        icon: CupertinoIcons.xmark_circle_fill,
      ),
      _ => (
        fg: SupportWorkColors.warning,
        bg: SupportWorkColors.warningSoft,
        border: SupportWorkColors.warningBorder,
        icon: CupertinoIcons.clock_fill,
      ),
    };

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        hoverColor: SupportWorkColors.panelElevated,
        focusColor: SupportWorkColors.cyanSoft,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          child: Row(
            children: [
              Expanded(
                flex: 5,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      TransactionUi.kind(row),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: SupportWorkText.sans(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w600,
                        color: SupportWorkColors.text,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Wrap(
                      spacing: 8,
                      runSpacing: 2,
                      children: [
                        Text(
                          shortRef,
                          style: SupportWorkText.mono(
                            fontSize: 11.5,
                            color: SupportWorkColors.textSecondary,
                          ),
                        ),
                        Text(
                          TransactionUi.date(row.createdAt),
                          style: SupportWorkText.mono(
                            fontSize: 11.5,
                            color: SupportWorkColors.textMuted,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              Text(
                amountText,
                textAlign: TextAlign.right,
                style: SupportWorkText.mono(
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                  color: incoming
                      ? SupportWorkColors.success
                      : SupportWorkColors.text,
                ),
              ),
              const SizedBox(width: 12),
              SupportWorkTag(
                label: TransactionUi.status(row.status),
                foreground: statusStyle.fg,
                background: statusStyle.bg,
                border: statusStyle.border,
                icon: statusStyle.icon,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
