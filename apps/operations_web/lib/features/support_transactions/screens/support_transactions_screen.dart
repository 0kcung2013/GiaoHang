import 'package:flutter/material.dart';
import 'package:giaohang_design/giaohang_design.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../support/widgets/support_lookup_panel.dart';
import '../../support/widgets/support_work_theme.dart';
import '../../support/widgets/support_workspace_scaffold.dart';
import '../../support_orders/data/support_order_repository.dart';
import '../../support_reviews/twin/review_hud_theme.dart';
import '../constants/transaction_strings.dart';
import '../data/platform_fee_report_repository.dart';
import '../data/transaction_controller.dart';
import '../data/transaction_repository.dart';
import '../dialogs/transaction_detail_dialog.dart';
import '../models/support_transaction.dart';
import '../widgets/admin_platform_fee_report.dart';
import '../widgets/admin_transactions_analytics_view.dart';
import '../widgets/admin_transactions_tabs.dart';
import '../widgets/transaction_filters.dart';
import '../widgets/transaction_hud.dart';
import '../widgets/transaction_overview_panel.dart';

class SupportTransactionsScreen extends StatefulWidget {
  const SupportTransactionsScreen({
    this.admin = false,
    this.repository,
    this.orderRepository,
    this.platformFeeLoader,
    super.key,
  });
  final bool admin;
  final TransactionRepository? repository;
  final SupportOrderRepository? orderRepository;
  final PlatformFeeReportLoader? platformFeeLoader;
  @override
  State<SupportTransactionsScreen> createState() =>
      _SupportTransactionsScreenState();
}

class _SupportTransactionsScreenState extends State<SupportTransactionsScreen> {
  late final TransactionController _controller;
  final _search = TextEditingController();
  SupportTransaction? _selected;

  @override
  void initState() {
    super.initState();
    _controller = TransactionController(
      widget.repository ??
          SupabaseTransactionRepository(Supabase.instance.client),
    );
    _controller.refresh();
  }

  @override
  void dispose() {
    _controller.dispose();
    _search.dispose();
    super.dispose();
  }

  void _openTransaction(
    BuildContext context,
    SupportTransaction transaction, {
    required bool splitDesktop,
  }) {
    if (splitDesktop) {
      setState(() => _selected = transaction);
      return;
    }
    showDialog<void>(
      context: context,
      barrierColor: SupportLookupPanel.barrierColor,
      builder: (_) => TransactionDetailDialog(
        transaction: transaction,
        repository: _controller.repository,
        serverNow: _controller.serverNow,
        orderRepository: widget.orderRepository,
        asPanel: true,
        darkHud: widget.admin,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (widget.admin) {
      return SupportWorkspaceScaffold(
        activeSection: SupportWorkspaceSection.transactions,
        body: Theme(
          data: reviewHudThemeData(Theme.of(context)),
          child: SizedBox.expand(
            child: ReviewHudBackdrop(
              child: ListenableBuilder(
                listenable: _controller,
                builder: (context, _) => RepaintBoundary(
                  child: AdminTransactionsTabs(
                    transactions: AdminTransactionsAnalyticsView(
                      controller: _controller,
                      searchController: _search,
                      onOpenTransaction: (tx) =>
                          _openTransaction(context, tx, splitDesktop: false),
                    ),
                    buildFeeReport: (_) => AdminPlatformFeeReport(
                      load:
                          widget.platformFeeLoader ??
                          PlatformFeeReportRepository(
                            Supabase.instance.client,
                          ).load,
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      );
    }

    return SupportWorkspaceScaffold(
      activeSection: SupportWorkspaceSection.transactions,
      body: Theme(
        data: supportWorkThemeData(Theme.of(context)),
        child: SizedBox.expand(
          child: SupportWorkBackdrop(
            child: ListenableBuilder(
              listenable: _controller,
              builder: (context, _) {
                final controller = _controller;
                final rows = controller.rows;
                final totalAmount = rows.fold<int>(0, (s, r) => s + r.amount);
                final completedCount = rows
                    .where(
                      (r) => r.status == 'completed' || r.status == 'refunded',
                    )
                    .length;
                final pendingCount = rows
                    .where(
                      (r) =>
                          r.status == 'pending' ||
                          r.status == 'refund_required',
                    )
                    .length;
                final failedCount = rows
                    .where(
                      (r) =>
                          r.status == 'failed' ||
                          r.status == 'expired' ||
                          r.status == 'reversed',
                    )
                    .length;

                return LayoutBuilder(
                  builder: (context, constraints) {
                    final splitDesktop = constraints.maxWidth >= 960;
                    final toolbar = Padding(
                      padding: const EdgeInsets.fromLTRB(
                        AppSpacing.md,
                        AppSpacing.md,
                        AppSpacing.md,
                        AppSpacing.sm,
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Wrap(
                            spacing: 8,
                            runSpacing: 4,
                            crossAxisAlignment: WrapCrossAlignment.center,
                            alignment: WrapAlignment.spaceBetween,
                            children: [
                              Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Container(
                                    width: 7,
                                    height: 7,
                                    decoration: const BoxDecoration(
                                      color: SupportWorkColors.cyan,
                                      shape: BoxShape.circle,
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  Flexible(
                                    child: Text(
                                      TransactionStrings.title,
                                      style: SupportWorkText.sans(
                                        fontSize: 14,
                                        color: SupportWorkColors.text,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                              Text(
                                '${rows.length} ${TransactionStrings.loaded}',
                                style: SupportWorkText.mono(
                                  fontSize: 11,
                                  color: SupportWorkColors.textMuted,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 10),
                          TransactionFilters(
                            controller: controller,
                            searchController: _search,
                          ),
                        ],
                      ),
                    );

                    final errorView = Padding(
                      padding: const EdgeInsets.all(AppSpacing.lg),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            controller.error ?? '',
                            style: SupportWorkText.sans(
                              fontSize: 13.5,
                              color: SupportWorkColors.error,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          const SizedBox(height: 8),
                          TextButton.icon(
                            onPressed: controller.loading
                                ? null
                                : controller.refresh,
                            icon: const Icon(Icons.refresh_rounded),
                            label: const Text(TransactionStrings.refresh),
                          ),
                        ],
                      ),
                    );

                    final emptyView = Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppSpacing.lg,
                        vertical: AppSpacing.xl3,
                      ),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Container(
                            width: 52,
                            height: 52,
                            decoration: BoxDecoration(
                              color: SupportWorkColors.cyanSoft,
                              borderRadius: SupportWorkRadius.modalBorder,
                              border: Border.all(
                                color: SupportWorkColors.cyanBorder,
                              ),
                            ),
                            child: const Icon(
                              Icons.receipt_long_outlined,
                              size: 26,
                              color: SupportWorkColors.cyan,
                            ),
                          ),
                          const SizedBox(height: AppSpacing.md),
                          Text(
                            TransactionStrings.empty,
                            style: SupportWorkText.sans(
                              fontSize: 15,
                              fontWeight: FontWeight.w700,
                              color: SupportWorkColors.text,
                            ),
                            textAlign: TextAlign.center,
                          ),
                          const SizedBox(height: AppSpacing.xs),
                          Text(
                            TransactionStrings.emptyHint,
                            style: SupportWorkText.sans(
                              fontSize: 13,
                              color: SupportWorkColors.textSecondary,
                            ),
                            textAlign: TextAlign.center,
                          ),
                        ],
                      ),
                    );

                    final footerMore = Padding(
                      padding: const EdgeInsets.all(AppSpacing.md),
                      child: Center(
                        child: controller.loadingMore
                            ? const CircularProgressIndicator(
                                color: SupportWorkColors.cyan,
                              )
                            : controller.hasMore
                            ? OutlinedButton.icon(
                                onPressed: controller.loading
                                    ? null
                                    : controller.loadMore,
                                icon: const Icon(Icons.expand_more_rounded),
                                label: const Text(TransactionStrings.more),
                              )
                            : const SizedBox.shrink(),
                      ),
                    );

                    if (!splitDesktop) {
                      final showBanner = constraints.maxWidth >= 600;
                      return RefreshIndicator(
                        onRefresh: controller.refresh,
                        child: CustomScrollView(
                          slivers: [
                            if (showBanner)
                              SliverToBoxAdapter(
                                child: TransactionHudTopHeader(
                                  totalAmount: totalAmount,
                                  completedCount: completedCount,
                                  pendingCount: pendingCount,
                                  failedCount: failedCount,
                                  loading: controller.loading,
                                  onRefresh: controller.refresh,
                                  onFilterStatus: controller.changeStatus,
                                ),
                              ),
                            SliverToBoxAdapter(
                              child: Padding(
                                padding: const EdgeInsets.fromLTRB(
                                  12,
                                  8,
                                  12,
                                  8,
                                ),
                                child: _LightOpsPanel(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.stretch,
                                    children: [
                                      toolbar,
                                      if (controller.loading)
                                        const LinearProgressIndicator(
                                          minHeight: 2,
                                          color: SupportWorkColors.cyan,
                                          backgroundColor:
                                              SupportWorkColors.panelElevated,
                                        ),
                                      if (controller.error != null) errorView,
                                      if (!controller.loading &&
                                          rows.isEmpty &&
                                          controller.error == null)
                                        emptyView,
                                    ],
                                  ),
                                ),
                              ),
                            ),
                            SliverPadding(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 2,
                              ),
                              sliver: SliverList.builder(
                                itemCount: rows.length,
                                itemBuilder: (context, index) =>
                                    TransactionHudRow(
                                      transaction: rows[index],
                                      serverNow: controller.serverNow,
                                      selected: false,
                                      onTap: () => _openTransaction(
                                        context,
                                        rows[index],
                                        splitDesktop: false,
                                      ),
                                    ),
                              ),
                            ),
                            SliverToBoxAdapter(child: footerMore),
                          ],
                        ),
                      );
                    }

                    final selected = _selected;
                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        TransactionHudTopHeader(
                          totalAmount: totalAmount,
                          completedCount: completedCount,
                          pendingCount: pendingCount,
                          failedCount: failedCount,
                          loading: controller.loading,
                          onRefresh: controller.refresh,
                          onFilterStatus: controller.changeStatus,
                        ),
                        Expanded(
                          child: Padding(
                            padding: const EdgeInsets.fromLTRB(12, 4, 12, 12),
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                SizedBox(
                                  width: (constraints.maxWidth * 0.43).clamp(
                                    390.0,
                                    510.0,
                                  ),
                                  child: _LightOpsPanel(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.stretch,
                                      children: [
                                        toolbar,
                                        const Divider(
                                          height: 1,
                                          color: SupportWorkColors.border,
                                        ),
                                        if (controller.loading)
                                          const LinearProgressIndicator(
                                            minHeight: 2,
                                            color: SupportWorkColors.cyan,
                                            backgroundColor:
                                                SupportWorkColors.panelElevated,
                                          ),
                                        Expanded(
                                          child: controller.error != null
                                              ? SingleChildScrollView(
                                                  child: errorView,
                                                )
                                              : rows.isEmpty &&
                                                    !controller.loading
                                              ? Center(child: emptyView)
                                              : RefreshIndicator(
                                                  onRefresh: controller.refresh,
                                                  child: ListView.builder(
                                                    padding:
                                                        const EdgeInsets.symmetric(
                                                          vertical: 6,
                                                        ),
                                                    itemCount: rows.length + 1,
                                                    itemBuilder:
                                                        (context, index) {
                                                          if (index ==
                                                              rows.length) {
                                                            return footerMore;
                                                          }
                                                          final tx =
                                                              rows[index];
                                                          return TransactionHudRow(
                                                            transaction: tx,
                                                            serverNow:
                                                                controller
                                                                    .serverNow,
                                                            selected:
                                                                selected?.key ==
                                                                tx.key,
                                                            onTap: () =>
                                                                _openTransaction(
                                                                  context,
                                                                  tx,
                                                                  splitDesktop:
                                                                      true,
                                                                ),
                                                          );
                                                        },
                                                  ),
                                                ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: _LightOpsPanel(
                                    color: selected == null
                                        ? SupportWorkColors.bgPage
                                        : SupportWorkColors.panel,
                                    showBorder: selected != null,
                                    child: selected == null
                                        ? TransactionOverviewPanel(
                                            group: controller.group,
                                            activeStatus: controller.status,
                                            rows: rows,
                                            serverNow: controller.serverNow,
                                            onSelectStatus:
                                                controller.changeStatus,
                                            onOpenTransaction: (tx) =>
                                                setState(() => _selected = tx),
                                          )
                                        : TransactionDetailDialog(
                                            key: ValueKey(selected.key),
                                            transaction: selected,
                                            repository: controller.repository,
                                            serverNow: controller.serverNow,
                                            orderRepository:
                                                widget.orderRepository,
                                            embedded: true,
                                            darkHud: false,
                                            onClose: () => setState(
                                              () => _selected = null,
                                            ),
                                          ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    );
                  },
                );
              },
            ),
          ),
        ),
      ),
    );
  }
}

class _LightOpsPanel extends StatelessWidget {
  const _LightOpsPanel({
    required this.child,
    this.color = SupportWorkColors.panel,
    this.showBorder = true,
  });

  final Widget child;
  final Color color;
  final bool showBorder;

  @override
  Widget build(BuildContext context) => Container(
    decoration: BoxDecoration(
      color: color,
      borderRadius: SupportWorkRadius.modalBorder,
      border: showBorder ? Border.all(color: SupportWorkColors.border) : null,
      boxShadow: showBorder ? SupportWorkColors.cardShadow : null,
    ),
    clipBehavior: Clip.antiAlias,
    child: child,
  );
}
