import '../utils/order_hub_strings.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:giaohang_design/giaohang_design.dart';
import '../../../../../core/models/order_model.dart';
import '../../../../../core/providers/customer_providers.dart';
import '../../create_order/models/order_recreate_draft.dart';
import '../order_dialogs.dart';
import '../utils/order_history_filter.dart';
import 'order_card.dart';
import 'order_history_card.dart';
import 'order_hub_controls.dart';
import 'order_list_states.dart';
import 'order_pagination.dart';
import '../data/customer_order_page_provider.dart';

class OrderHubList extends ConsumerStatefulWidget {
  const OrderHubList({
    super.key,
    required this.customerId,
    required this.history,
    required this.query,
    required this.filter,
    required this.onFilter,
  });
  final String customerId;
  final bool history;
  final String query;
  final OrderHistoryFilter filter;
  final ValueChanged<OrderHistoryFilter> onFilter;

  @override
  ConsumerState<OrderHubList> createState() => _OrderHubListState();
}

class _OrderHubListState extends ConsumerState<OrderHubList> {
  static const pageSize = CustomerOrderPage.pageSize;
  final _scrollController = ScrollController();
  int _page = 0;
  String get customerId => widget.customerId;
  bool get history => widget.history;
  String get query => widget.query;
  OrderHistoryFilter get filter => widget.filter;
  CustomerOrderPageRequest get _request => (
    customerId: customerId,
    history: history,
    query: query,
    page: _page,
    period: filter.period,
    status: filter.status,
    start: filter.start,
    end: filter.end,
  );

  @override
  void didUpdateWidget(covariant OrderHubList oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.customerId != customerId ||
        oldWidget.history != history ||
        oldWidget.query != query ||
        oldWidget.filter != filter) {
      _page = 0;
      if (_scrollController.hasClients) _scrollController.jumpTo(0);
    }
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  void _changePage(int value) {
    setState(() => _page = value);
    if (_scrollController.hasClients) _scrollController.jumpTo(0);
  }

  void _open(BuildContext context, OrderModel order) {
    showOrderDetailSheet(
      context: context,
      customerId: customerId,
      order: order,
    );
  }

  void _recreate(BuildContext context, OrderModel order) {
    context.push(
      '/customer/create-order',
      extra: OrderRecreateDraft.fromCancelledOrder(order),
    );
  }

  @override
  Widget build(BuildContext context) {
    ref.watch(ordersRealtimeProvider(customerId));
    final orders = ref.watch(customerOrderPageProvider(_request));
    final current = orders.valueOrNull;
    if (current == null) {
      return orders.when(
        loading: () => const OrderShimmer(),
        error: (_, _) => OrderErrorState(
          onRetry: () => ref.invalidate(customerOrderPageProvider(_request)),
        ),
        data: (value) => _content(context, ref, value, false),
      );
    }
    return _content(
      context,
      ref,
      current,
      orders.isRefreshing || orders.isReloading,
    );
  }

  Widget _content(
    BuildContext context,
    WidgetRef ref,
    CustomerOrderPage result,
    bool refreshing,
  ) {
    final hasFilters =
        query.isNotEmpty ||
        (history &&
            (filter.period != OrderPeriod.all ||
                filter.status != OrderHistoryStatus.all));
    final pageCount = result.pageCount;
    final start = result.page * pageSize;
    final end = start + result.orders.length;
    final pageOrders = result.orders;
    return Column(
      children: [
        Expanded(
          child: Stack(
            children: [
              RefreshIndicator(
                color: AppColors.accent,
                onRefresh: () async {
                  ref.invalidate(customerOrderPageProvider(_request));
                  await ref.read(customerOrderPageProvider(_request).future);
                },
                child: CustomScrollView(
                  controller: _scrollController,
                  key: PageStorageKey(
                    history
                        ? 'customer-order-history'
                        : 'customer-order-active',
                  ),
                  keyboardDismissBehavior:
                      ScrollViewKeyboardDismissBehavior.onDrag,
                  physics: const AlwaysScrollableScrollPhysics(),
                  slivers: [
                    if (history)
                      SliverPadding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: AppSpacing.screenH,
                        ),
                        sliver: SliverToBoxAdapter(
                          child: OrderHistoryControls(
                            filter: filter,
                            onChanged: widget.onFilter,
                          ),
                        ),
                      ),
                    if (pageOrders.isEmpty)
                      SliverFillRemaining(
                        hasScrollBody: false,
                        child: OrderEmptyState(
                          icon: hasFilters
                              ? Icons.search_off_rounded
                              : Icons.receipt_long_outlined,
                          title: hasFilters
                              ? OrderHubStrings.noResults
                              : history
                              ? OrderHubStrings.emptyHistory
                              : OrderHubStrings.emptyActive,
                          message: hasFilters
                              ? OrderHubStrings.changeFilters
                              : history
                              ? OrderHubStrings.historyHint
                              : OrderHubStrings.activeHint,
                        ),
                      )
                    else
                      SliverPadding(
                        padding: const EdgeInsets.fromLTRB(
                          AppSpacing.screenH,
                          AppSpacing.sm,
                          AppSpacing.screenH,
                          AppSpacing.xl2,
                        ),
                        sliver: SliverList.builder(
                          itemCount: pageOrders.length,
                          itemBuilder: (context, index) {
                            final order = pageOrders[index];
                            final group = filter.groupLabel(order.createdAt);
                            final showGroup =
                                history &&
                                (index == 0 ||
                                    group !=
                                        filter.groupLabel(
                                          pageOrders[index - 1].createdAt,
                                        ));
                            return Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                if (showGroup)
                                  Padding(
                                    padding: const EdgeInsets.only(
                                      top: AppSpacing.sm,
                                      bottom: AppSpacing.md,
                                    ),
                                    child: Semantics(
                                      header: true,
                                      child: Text(
                                        group,
                                        style: AppTextStyles.labelMedium
                                            .copyWith(
                                              color: AppColors.textSecondary,
                                            ),
                                      ),
                                    ),
                                  ),
                                Padding(
                                  padding: const EdgeInsets.only(
                                    bottom: AppSpacing.md,
                                  ),
                                  child: history
                                      ? OrderHistoryCard(
                                          order: order,
                                          onTap: () => _open(context, order),
                                          onRecreate:
                                              canRecreateCustomerOrder(
                                                order,
                                                currentCustomerId: customerId,
                                              )
                                              ? () => _recreate(context, order)
                                              : null,
                                        )
                                      : OrderCard(
                                          order: order,
                                          isFeatured: index == 0,
                                          onTap: () => _open(context, order),
                                        ),
                                ),
                              ],
                            );
                          },
                        ),
                      ),
                  ],
                ),
              ),
              if (refreshing)
                const Positioned(
                  top: 0,
                  left: AppSpacing.screenH,
                  right: AppSpacing.screenH,
                  child: LinearProgressIndicator(
                    minHeight: 2,
                    color: AppColors.accent,
                    backgroundColor: Colors.transparent,
                  ),
                ),
            ],
          ),
        ),
        if (result.total > 0)
          OrderPagination(
            page: result.page,
            pageCount: pageCount,
            start: start + 1,
            end: end,
            total: result.total,
            onPage: _changePage,
          ),
      ],
    );
  }
}
