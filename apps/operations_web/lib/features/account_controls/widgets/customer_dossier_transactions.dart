import 'package:flutter/material.dart';
import 'package:giaohang_design/giaohang_design.dart';

import '../../support/widgets/support_work_theme.dart';
import '../../support_orders/data/support_order_repository.dart';
import '../../support_reviews/twin/review_hud_theme.dart';
import '../../support_transactions/data/transaction_repository.dart';
import '../../support_transactions/dialogs/transaction_detail_dialog.dart';
import '../../support_transactions/models/support_transaction.dart';
import '../../support_transactions/utils/transaction_ui.dart';
import '../constants/customer_dossier_strings.dart';
import '../data/customer_dossier_repository.dart';

class CustomerDossierTransactions extends StatefulWidget {
  const CustomerDossierTransactions({
    super.key,
    required this.userId,
    required this.repository,
    required this.transactionRepository,
    required this.orderRepository,
  });
  final String userId;
  final CustomerDossierRepository repository;
  final TransactionRepository transactionRepository;
  final SupportOrderRepository orderRepository;
  @override
  State<CustomerDossierTransactions> createState() =>
      _CustomerDossierTransactionsState();
}

class _CustomerDossierTransactionsState
    extends State<CustomerDossierTransactions> {
  TransactionGroup _group = TransactionGroup.payments;
  List<SupportTransaction> _rows = [];
  SupportTransaction? _cursor;
  DateTime? _serverNow;
  bool _loading = true, _hasMore = false, _failed = false;
  int _revision = 0;
  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load({bool more = false}) async {
    final revision = ++_revision;
    setState(() {
      _loading = true;
      _failed = false;
    });
    try {
      final page = await widget.repository.transactions(
        widget.userId,
        _group,
        before: more ? _cursor : null,
      );
      if (!mounted || revision != _revision) return;
      setState(() {
        // Staff search is fuzzy. Enforce an exact owner match before display,
        // keeping the server's raw cursor to avoid dropping matching later pages.
        final matches = page.rows.where((row) => row.userId == widget.userId);
        _rows = {
          for (final row in [if (more) ..._rows, ...matches]) row.key: row,
        }.values.toList();
        _cursor = page.rows.lastOrNull;
        _serverNow = page.serverNow;
        _hasMore = page.hasMore;
      });
    } catch (_) {
      if (mounted && revision == _revision) setState(() => _failed = true);
    } finally {
      if (mounted && revision == _revision) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final asPanel =
        isDark || Theme.of(context).colorScheme.primary == SupportWorkColors.cyan;
    final textPrimary = isDark ? ReviewHudColors.text : SupportWorkColors.text;
    final textSecondary = isDark
        ? ReviewHudColors.textSecondary
        : SupportWorkColors.textSecondary;
    return RefreshIndicator(
      onRefresh: _load,
      child: ListView(
        padding: const EdgeInsets.all(AppSpacing.lg),
        physics: const AlwaysScrollableScrollPhysics(),
        children: [
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                CustomerDossierStrings.transactionHint,
                style: isDark
                    ? AppTextStyles.bodySmall.copyWith(color: textSecondary)
                    : SupportWorkText.sans(
                        fontSize: 12.5,
                        color: textSecondary,
                      ),
              ),
              const SizedBox(height: AppSpacing.md),
              Wrap(
                spacing: AppSpacing.sm,
                runSpacing: AppSpacing.sm,
                children: [
                  for (final group in TransactionGroup.values)
                    ChoiceChip(
                      label: Text(TransactionUi.group(group)),
                      selected: _group == group,
                      backgroundColor: isDark
                          ? ReviewHudColors.surfaceSubtle
                          : SupportWorkColors.bgPage,
                      selectedColor: isDark
                          ? const Color(0x3000E5FF)
                          : SupportWorkColors.cyanSoft,
                      side: BorderSide(
                        color: _group == group
                            ? (isDark
                                  ? ReviewHudColors.cyan
                                  : SupportWorkColors.cyan)
                            : (isDark
                                  ? ReviewHudColors.border
                                  : SupportWorkColors.borderStrong),
                      ),
                      labelStyle: isDark
                          ? AppTextStyles.labelSmall.copyWith(
                              color: _group == group
                                  ? ReviewHudColors.cyan
                                  : ReviewHudColors.text,
                            )
                          : SupportWorkText.sans(
                              fontSize: 12.5,
                              fontWeight: _group == group
                                  ? FontWeight.w600
                                  : FontWeight.w500,
                              color: _group == group
                                  ? SupportWorkColors.cyan
                                  : SupportWorkColors.textSecondary,
                            ),
                      onSelected: (_) {
                        if (_group == group) return;
                        setState(() {
                          _group = group;
                          _rows = [];
                          _cursor = null;
                        });
                        _load();
                      },
                    ),
                ],
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.lg),
          if (_loading)
            LinearProgressIndicator(
              minHeight: 2,
              color: isDark ? ReviewHudColors.cyan : SupportWorkColors.cyan,
              backgroundColor: isDark
                  ? ReviewHudColors.surfaceSubtle
                  : SupportWorkColors.cyanSoft,
            ),
          if (_failed) ...[
            Text(
              CustomerDossierStrings.error,
              style: isDark
                  ? AppTextStyles.bodyMedium.copyWith(color: textPrimary)
                  : SupportWorkText.sans(
                      fontSize: 13.5,
                      color: SupportWorkColors.error,
                    ),
            ),
            TextButton(
              onPressed: () => _load(more: _rows.isNotEmpty),
              child: const Text(CustomerDossierStrings.retry),
            ),
          ],
          if (!_loading && !_failed && _rows.isEmpty)
            Text(
              CustomerDossierStrings.empty,
              style: isDark
                  ? AppTextStyles.bodyMedium.copyWith(color: textSecondary)
                  : SupportWorkText.sans(
                      fontSize: 13.5,
                      color: textSecondary,
                    ),
            ),
          for (final transaction in _rows)
            ListTile(
              contentPadding: EdgeInsets.zero,
              title: Text(
                TransactionUi.kind(transaction),
                style: isDark
                    ? AppTextStyles.labelLarge.copyWith(color: textPrimary)
                    : SupportWorkText.sans(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w600,
                        color: textPrimary,
                      ),
              ),
              subtitle: Text(
                '${TransactionUi.money(transaction.amount)} · ${TransactionUi.status(transaction.status)}\n${transaction.displayReference}',
                style: isDark
                    ? AppTextStyles.bodySmall.copyWith(color: textSecondary)
                    : SupportWorkText.sans(
                        fontSize: 12.5,
                        color: textSecondary,
                        height: 1.4,
                      ),
              ),
              trailing: Icon(
                Icons.chevron_right_rounded,
                color: isDark
                    ? ReviewHudColors.textMuted
                    : SupportWorkColors.textMuted,
              ),
              onTap: () => showDialog<void>(
                context: context,
                builder: (_) => TransactionDetailDialog(
                  transaction: transaction,
                  repository: widget.transactionRepository,
                  orderRepository: widget.orderRepository,
                  serverNow: _serverNow!,
                  asPanel: asPanel,
                  darkHud: isDark,
                ),
              ),
            ),
          if (_hasMore && !_loading)
            TextButton(
              onPressed: () => _load(more: true),
              child: const Text(CustomerDossierStrings.more),
            ),
        ],
      ),
    );
  }
}
