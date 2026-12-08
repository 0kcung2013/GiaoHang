import 'dart:async';

import 'package:flutter/material.dart';
import 'package:giaohang_design/giaohang_design.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../goods_recovery/goods_recovery_entries.dart';

import '../../support/widgets/support_workspace_scaffold.dart';
import '../../support_reviews/twin/review_hud_theme.dart';
import '../data/support_order_repository.dart';
import '../dialogs/support_order_detail_dialog.dart';
import '../models/support_order.dart';
import '../widgets/support_orders_hud.dart';
import '../widgets/support_orders_overview.dart';

class SupportOrdersScreen extends StatefulWidget {
  const SupportOrdersScreen({this.repository, super.key});

  final SupportOrderRepository? repository;

  @override
  State<SupportOrdersScreen> createState() => _SupportOrdersScreenState();
}

class _SupportOrdersScreenState extends State<SupportOrdersScreen> {
  final _searchController = TextEditingController();
  late final SupportOrderRepository _repository;
  Timer? _searchDebounce;
  List<SupportOrder> _orders = const [];
  SupportOrderScope _scope = SupportOrderScope.all;
  SupportOrder? _selected;
  bool _loading = true;
  String? _error;
  int _requestId = 0;

  List<SupportOrder> get _filteredOrders =>
      _orders.where((order) => _scope.includes(order.status)).toList();

  @override
  void initState() {
    super.initState();
    _repository =
        widget.repository ??
        SupabaseSupportOrderRepository(Supabase.instance.client);
    _loadOrders();
  }

  @override
  void dispose() {
    _searchDebounce?.cancel();
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _loadOrders({bool showLoading = true}) async {
    final requestId = ++_requestId;
    if (showLoading) {
      setState(() {
        _loading = true;
        _error = null;
      });
    }
    try {
      final orders = await _repository.fetchOrders(
        trackingCode: _searchController.text.trim(),
      );
      if (mounted && requestId == _requestId) {
        setState(() {
          _orders = orders;
          _error = null;
          if (_selected != null) {
            final match = orders.where((o) => o.id == _selected!.id);
            _selected = match.isNotEmpty ? match.first : _selected;
          }
        });
      }
    } catch (_) {
      if (mounted && requestId == _requestId) {
        setState(() => _error = 'Không thể tải danh sách đơn hàng.');
      }
    } finally {
      if (mounted && requestId == _requestId && showLoading) {
        setState(() => _loading = false);
      }
    }
  }

  void _search(String _) {
    setState(() {});
    _searchDebounce?.cancel();
    _searchDebounce = Timer(
      const Duration(milliseconds: 350),
      () => _loadOrders(showLoading: false),
    );
  }

  void _clearSearch() {
    _searchDebounce?.cancel();
    _searchController.clear();
    setState(() {});
    _loadOrders(showLoading: false);
  }

  void _openOrder(SupportOrder order, {required bool splitDesktop}) {
    if (splitDesktop) {
      setState(() => _selected = order);
      return;
    }
    showSupportOrderDetailDialog(
      context,
      order: order,
      repository: _repository,
      asPanel: true,
      darkHud: true,
    );
  }

  @override
  Widget build(BuildContext context) {
    final filtered = _filteredOrders;
    final scopeCounts = <SupportOrderScope, int>{
      for (final item in SupportOrderScope.values)
        item: _orders.where((order) => item.includes(order.status)).length,
    };

    return SupportWorkspaceScaffold(
      activeSection: SupportWorkspaceSection.orders,
      body: Theme(
        data: reviewHudThemeData(Theme.of(context)),
        child: SizedBox.expand(
          child: ReviewHudBackdrop(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                SupportOrdersTopHeader(
                  totalCount: scopeCounts[SupportOrderScope.all] ?? 0,
                  activeCount: scopeCounts[SupportOrderScope.active] ?? 0,
                  completedCount: scopeCounts[SupportOrderScope.completed] ?? 0,
                  attentionCount: scopeCounts[SupportOrderScope.attention] ?? 0,
                  onRefresh: _loading ? null : _loadOrders,
                  onSelectScope: (scope) => setState(() => _scope = scope),
                ),
                if (widget.repository == null)
                  const Padding(
                    padding: EdgeInsets.fromLTRB(12, 0, 12, 8),
                    child: Align(
                      alignment: Alignment.centerLeft,
                      child: GoodsRecoveryEntry(),
                    ),
                  ),
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(12, 4, 12, 12),
                    child: LayoutBuilder(
                      builder: (context, constraints) {
                        final splitDesktop = constraints.maxWidth >= 960;
                        final listPane = ReviewHudPanel(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              SupportOrdersHudToolbar(
                                searchController: _searchController,
                                scope: _scope,
                                scopeCounts: scopeCounts,
                                onSearchChanged: _search,
                                onClearSearch: _clearSearch,
                                onScopeChanged: (scope) =>
                                    setState(() => _scope = scope),
                                onRefresh: _loading ? null : _loadOrders,
                              ),
                              const Divider(
                                height: 1,
                                color: ReviewHudColors.border,
                              ),
                              if (_loading)
                                const LinearProgressIndicator(
                                  minHeight: 2,
                                  color: ReviewHudColors.cyan,
                                  backgroundColor:
                                      ReviewHudColors.surfaceSubtle,
                                ),
                              Expanded(
                                child: _error != null
                                    ? _SupportOrdersEmpty(
                                        icon: Icons.cloud_off_rounded,
                                        title: _error!,
                                        subtitle:
                                            'Kiểm tra kết nối và quyền truy cập rồi thử lại.',
                                        onRetry: _loadOrders,
                                      )
                                    : filtered.isEmpty && !_loading
                                    ? _SupportOrdersEmpty(
                                        icon: Icons.search_off_rounded,
                                        title:
                                            _searchController.text
                                                .trim()
                                                .isNotEmpty
                                            ? 'Không tìm thấy mã đơn này'
                                            : 'Không có đơn hàng phù hợp',
                                        subtitle:
                                            _searchController.text
                                                .trim()
                                                .isNotEmpty
                                            ? 'Kiểm tra lại mã đơn hoặc xóa tìm kiếm.'
                                            : 'Thử chọn một nhóm trạng thái khác.',
                                      )
                                    : RefreshIndicator(
                                        onRefresh: _loadOrders,
                                        child: ListView.builder(
                                          key: const Key(
                                            'support-orders-scroll-view',
                                          ),
                                          padding: const EdgeInsets.symmetric(
                                            vertical: 6,
                                          ),
                                          itemCount: filtered.length,
                                          itemBuilder: (_, index) {
                                            final order = filtered[index];
                                            return SupportOrderHudRow(
                                              order: order,
                                              selected:
                                                  splitDesktop &&
                                                  _selected?.id == order.id,
                                              onTap: () => _openOrder(
                                                order,
                                                splitDesktop: splitDesktop,
                                              ),
                                            );
                                          },
                                        ),
                                      ),
                              ),
                            ],
                          ),
                        );

                        if (!splitDesktop) return listPane;

                        return Row(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            SizedBox(
                              width: (constraints.maxWidth * 0.42).clamp(
                                380.0,
                                490.0,
                              ),
                              child: listPane,
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: ReviewHudPanel(
                                child: _selected == null
                                    ? SupportOrdersOverviewPanel(
                                        orders: _orders,
                                        activeScope: _scope,
                                        onSelectScope: (scope) =>
                                            setState(() => _scope = scope),
                                        onOpenOrder: (order) =>
                                            setState(() => _selected = order),
                                      )
                                    : SupportOrderDetailContent(
                                        key: ValueKey(_selected!.id),
                                        order: _selected!,
                                        repository: _repository,
                                        compactLookup: false,
                                        onClose: () =>
                                            setState(() => _selected = null),
                                      ),
                              ),
                            ),
                          ],
                        );
                      },
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _SupportOrdersEmpty extends StatelessWidget {
  const _SupportOrdersEmpty({
    required this.icon,
    required this.title,
    required this.subtitle,
    this.onRetry,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final Future<void> Function({bool showLoading})? onRetry;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.xl2),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 56,
              height: 56,
              decoration: BoxDecoration(
                color: const Color(0x1F00E5FF),
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: ReviewHudColors.borderStrong),
              ),
              child: Icon(icon, size: 28, color: ReviewHudColors.cyan),
            ),
            const SizedBox(height: AppSpacing.md),
            Text(
              title,
              textAlign: TextAlign.center,
              style: AppTextStyles.headingSmall.copyWith(
                color: ReviewHudColors.text,
              ),
            ),
            const SizedBox(height: AppSpacing.xs),
            Text(
              subtitle,
              textAlign: TextAlign.center,
              style: AppTextStyles.bodySmall.copyWith(
                color: ReviewHudColors.textSecondary,
              ),
            ),
            if (onRetry != null) ...[
              const SizedBox(height: AppSpacing.md),
              OutlinedButton.icon(
                onPressed: () => onRetry!(),
                icon: const Icon(Icons.refresh_rounded),
                label: const Text('Thử lại'),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
