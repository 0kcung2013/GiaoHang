import 'package:flutter/material.dart';
import 'package:giaohang_design/giaohang_design.dart';
import 'package:giaohang_reporting/giaohang_reporting.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../support/widgets/support_lookup_panel.dart';
import '../../support_orders/data/support_order_repository.dart';
import '../../support_reviews/twin/review_hud_theme.dart';
import '../../support_transactions/data/transaction_repository.dart';
import '../constants/account_strings.dart';
import '../constants/customer_dossier_strings.dart';
import '../data/account_control_repository.dart';
import '../data/customer_dossier_repository.dart';
import '../models/staff_account.dart';
import '../widgets/account_hud.dart';
import '../widgets/account_list.dart';
import '../widgets/customer_dossier_activity.dart';
import '../widgets/customer_dossier_transactions.dart';
import 'account_history_dialog.dart';

enum CustomerDossierTab { overview, orders, transactions, support, reports }

class CustomerDossierDialog extends StatefulWidget {
  const CustomerDossierDialog({
    super.key,
    required this.account,
    required this.accountRepository,
    required this.isAdmin,
    this.repository,
    this.orderRepository,
    this.transactionRepository,
    this.riskReportId,
    this.ticketId,
    this.asPanel = false,
    this.embedded = false,
    this.darkHud = false,
    this.onClose,
    this.onChanged,
  });
  final StaffAccount account;
  final AccountControlRepository accountRepository;
  final bool isAdmin;
  final bool asPanel;
  final bool embedded;
  final bool darkHud;
  final VoidCallback? onClose;
  final VoidCallback? onChanged;
  final CustomerDossierRepository? repository;
  final SupportOrderRepository? orderRepository;
  final TransactionRepository? transactionRepository;
  final String? riskReportId, ticketId;
  @override
  State<CustomerDossierDialog> createState() => _CustomerDossierDialogState();
}

class _CustomerDossierDialogState extends State<CustomerDossierDialog> {
  CustomerDossierTab _tab = CustomerDossierTab.overview;
  final _visited = <CustomerDossierTab, Widget>{};
  late final _repository =
      widget.repository ??
      SupabaseCustomerDossierRepository(Supabase.instance.client);
  late final _orders =
      widget.orderRepository ??
      SupabaseSupportOrderRepository(Supabase.instance.client);
  late final _transactions =
      widget.transactionRepository ??
      SupabaseTransactionRepository(Supabase.instance.client);

  Future<void> _manage() async {
    final isDark =
        widget.darkHud || Theme.of(context).brightness == Brightness.dark;
    final result = await showDialog<bool>(
      context: context,
      builder: (_) => AccountHistoryDialog(
        account: widget.account,
        repository: widget.accountRepository,
        isAdmin: widget.isAdmin,
        riskReportId: widget.riskReportId,
        ticketId: widget.ticketId,
        darkHud: isDark,
      ),
    );
    if (!mounted || result == null) return;
    if (widget.embedded) {
      widget.onChanged?.call();
      return;
    }
    // Decisions close the snapshot and refresh the directory, including
    // ambiguous receipts. Never keep showing the old account state afterwards.
    Navigator.pop(context, result);
  }

  Widget _body(CustomerDossierTab tab, bool isDark) {
    final textPrimary = isDark ? ReviewHudColors.text : AppColors.textPrimary;
    final textSecondary = isDark
        ? ReviewHudColors.textSecondary
        : AppColors.textSecondary;
    return switch (tab) {
      CustomerDossierTab.overview => ListView(
        padding: const EdgeInsets.all(AppSpacing.xl),
        children: [
          Text(
            CustomerDossierStrings.accountHint,
            style: AppTextStyles.bodySmall.copyWith(color: textSecondary),
          ),
          const SizedBox(height: AppSpacing.lg),
          for (final fact in [
            (CustomerDossierStrings.userId, widget.account.id),
            (CustomerDossierStrings.name, widget.account.name),
            (CustomerDossierStrings.email, widget.account.email),
            (CustomerDossierStrings.phone, widget.account.phone),
            (
              AccountStrings.customerKind,
              AccountStrings.customerKindLabel(widget.account.customerType),
            ),
            if (widget.account.customerType == 'business') ...[
              (AccountStrings.businessName, widget.account.businessName),
              (AccountStrings.businessAddress, widget.account.businessAddress),
              (AccountStrings.businessTaxCode, widget.account.businessTaxCode),
            ],
          ])
            Padding(
              padding: EdgeInsets.only(
                bottom: isDark ? AppSpacing.sm : AppSpacing.lg,
              ),
              child: Container(
                padding: isDark
                    ? const EdgeInsets.symmetric(horizontal: 12, vertical: 9)
                    : EdgeInsets.zero,
                decoration: isDark
                    ? BoxDecoration(
                        color: ReviewHudColors.surfaceSubtle.withValues(
                          alpha: 0.85,
                        ),
                        borderRadius: BorderRadius.circular(5),
                        border: Border.all(color: ReviewHudColors.border),
                      )
                    : null,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      fact.$1,
                      style: AppTextStyles.labelMedium.copyWith(
                        color: isDark ? ReviewHudColors.cyan : textPrimary,
                        fontSize: isDark ? 11.5 : null,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.xs),
                    SelectableText(
                      fact.$2?.isNotEmpty == true
                          ? fact.$2!
                          : CustomerDossierStrings.missing,
                      style: AppTextStyles.bodyMedium.copyWith(
                        color: textPrimary,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          const SizedBox(height: AppSpacing.sm),
          Container(
            padding: isDark ? const EdgeInsets.all(12) : EdgeInsets.zero,
            decoration: isDark
                ? BoxDecoration(
                    color: ReviewHudColors.surfaceSubtle.withValues(alpha: 0.9),
                    borderRadius: BorderRadius.circular(6),
                    border: Border.all(color: ReviewHudColors.border),
                  )
                : null,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                AccountStatus(account: widget.account),
                if (widget.account.customerType == 'business') ...[
                  const SizedBox(height: AppSpacing.md),
                  Text(
                    AccountStrings.selfDeclared,
                    style: AppTextStyles.bodySmall.copyWith(
                      color: textSecondary,
                    ),
                  ),
                ],
                const SizedBox(height: AppSpacing.md),
                Text(
                  AccountStrings.activeOrders(widget.account.activeOrders),
                  style: AppTextStyles.labelMedium.copyWith(
                    color: isDark ? ReviewHudColors.amber : textPrimary,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
      CustomerDossierTab.orders => CustomerDossierOrders(
        userId: widget.account.id,
        repository: _repository,
        orderRepository: _orders,
      ),
      CustomerDossierTab.transactions => CustomerDossierTransactions(
        userId: widget.account.id,
        repository: _repository,
        transactionRepository: _transactions,
        orderRepository: _orders,
      ),
      CustomerDossierTab.support => CustomerDossierTickets(
        userId: widget.account.id,
        repository: _repository,
        isAdmin: widget.isAdmin,
      ),
      CustomerDossierTab.reports => BusinessReportPanel(
        customerId: widget.account.id,
        staffView: true,
      ),
    };
  }

  @override
  Widget build(BuildContext context) {
    final isDark =
        widget.darkHud || Theme.of(context).brightness == Brightness.dark;
    final textPrimary = isDark ? ReviewHudColors.text : AppColors.textPrimary;
    final dividerColor = isDark ? ReviewHudColors.border : AppColors.border;
    final roleColor = accountRoleHudColor(widget.account.role);

    _visited.putIfAbsent(_tab, () => _body(_tab, isDark));
    final tabs = _visited.keys.toList();
    final content = Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.xl,
            AppSpacing.lg,
            AppSpacing.sm,
            AppSpacing.sm,
          ),
          child: Row(
            children: [
              if (isDark) ...[
                Container(
                  width: 34,
                  height: 34,
                  decoration: BoxDecoration(
                    color: roleColor.withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(6),
                    border: Border.all(color: roleColor.withValues(alpha: 0.5)),
                  ),
                  child: Icon(
                    accountRoleIcon(widget.account),
                    size: 18,
                    color: roleColor,
                  ),
                ),
                const SizedBox(width: 10),
              ],
              Expanded(
                child: Text(
                  CustomerDossierStrings.title,
                  style: AppTextStyles.headingMedium.copyWith(
                    color: textPrimary,
                    fontSize: isDark ? 16 : null,
                  ),
                ),
              ),
              IconButton(
                tooltip: CustomerDossierStrings.close,
                onPressed: widget.onClose ?? () => Navigator.pop(context),
                icon: Icon(
                  Icons.close_rounded,
                  color: isDark ? ReviewHudColors.textSecondary : null,
                ),
              ),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xl),
          child: Align(
            alignment: Alignment.centerLeft,
            child: Text(
              widget.account.name,
              style: AppTextStyles.headingSmall.copyWith(
                color: isDark ? ReviewHudColors.cyan : textPrimary,
              ),
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.all(AppSpacing.lg),
          child: Wrap(
            spacing: AppSpacing.sm,
            runSpacing: AppSpacing.sm,
            children: [
              for (final tab in CustomerDossierTab.values.where(
                (t) =>
                    t != CustomerDossierTab.reports ||
                    widget.account.customerType == 'business',
              ))
                ChoiceChip(
                  selected: _tab == tab,
                  backgroundColor: isDark
                      ? ReviewHudColors.surfaceSubtle
                      : null,
                  selectedColor: isDark
                      ? const Color(0x3000E5FF)
                      : AppColors.accentLight,
                  side: isDark
                      ? BorderSide(
                          color: _tab == tab
                              ? ReviewHudColors.cyan
                              : ReviewHudColors.border,
                        )
                      : null,
                  labelStyle: isDark
                      ? AppTextStyles.labelSmall.copyWith(
                          color: _tab == tab
                              ? ReviewHudColors.cyan
                              : ReviewHudColors.text,
                        )
                      : null,
                  label: Text(switch (tab) {
                    CustomerDossierTab.overview =>
                      CustomerDossierStrings.overview,
                    CustomerDossierTab.orders => CustomerDossierStrings.orders,
                    CustomerDossierTab.transactions =>
                      CustomerDossierStrings.transactions,
                    CustomerDossierTab.support =>
                      CustomerDossierStrings.support,
                    CustomerDossierTab.reports => BusinessReportStrings.title,
                  }),
                  onSelected: (_) => setState(() => _tab = tab),
                ),
            ],
          ),
        ),
        Divider(height: 1, color: dividerColor),
        Expanded(
          child: IndexedStack(
            index: tabs.indexOf(_tab),
            children: tabs.map((t) => _visited[t]!).toList(),
          ),
        ),
        Divider(height: 1, color: dividerColor),
        Padding(
          padding: const EdgeInsets.all(AppSpacing.md),
          child: Align(
            alignment: Alignment.centerRight,
            child: OutlinedButton.icon(
              onPressed: _manage,
              icon: const Icon(Icons.manage_accounts_outlined),
              label: const Text(CustomerDossierStrings.decisions),
            ),
          ),
        ),
      ],
    );

    if (widget.embedded) {
      return widget.darkHud
          ? Theme(data: reviewHudThemeData(Theme.of(context)), child: content)
          : content;
    }
    if (widget.asPanel) {
      return SupportLookupPanel(
        width: 600,
        darkHud: widget.darkHud,
        child: content,
      );
    }
    return Dialog(
      backgroundColor: isDark
          ? ReviewHudColors.surfaceStrong
          : AppColors.bgCard,
      insetPadding: const EdgeInsets.all(AppSpacing.lg),
      shape: RoundedRectangleBorder(
        borderRadius: isDark ? BorderRadius.circular(10) : AppRadius.xl,
        side: isDark
            ? const BorderSide(color: ReviewHudColors.borderStrong)
            : BorderSide.none,
      ),
      child: SizedBox(width: 980, height: 760, child: content),
    );
  }
}
