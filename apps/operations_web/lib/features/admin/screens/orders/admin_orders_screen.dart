import 'dart:async';
import 'package:flutter/material.dart';
import 'package:giaohang_design/giaohang_design.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../../goods_recovery/goods_recovery_entries.dart';
import '../../../support_orders/data/support_order_repository.dart';
import '../../../support_orders/models/support_order.dart';
import '../../../support_orders/utils/support_order_ui.dart';
import '../../../support_reviews/twin/review_hud_theme.dart';
import '../../constants/admin_strings.dart';
import '../../data/admin_order_repository.dart';
import '../../dialogs/admin_order_details.dart';
import '../../widgets/admin_order_table.dart';
import '../../widgets/admin_surface.dart';
import '../../widgets/lookup_charts/admin_lookup_viz_kit.dart';
import 'widgets/admin_orders_analytics.dart';

class AdminOrdersScreen extends StatefulWidget {
  const AdminOrdersScreen({
    super.key,
    this.repository,
    this.proofRepository,
    this.initialQuery = '',
  });
  final AdminOrderRepository? repository;
  final SupportOrderRepository? proofRepository;
  final String initialQuery;
  @override
  State<AdminOrdersScreen> createState() => _AdminOrdersScreenState();
}

class _AdminOrdersScreenState extends State<AdminOrdersScreen> {
  late final _repository =
      widget.repository ??
      SupabaseAdminOrderRepository(Supabase.instance.client);
  late final _search = TextEditingController(text: widget.initialQuery);
  Timer? _debounce;
  final _scroll = ScrollController();
  List<SupportOrder> _orders = [];
  bool _loading = true, _failed = false, _hasNext = false;
  int _page = 0, _generation = 0;
  String? _status;
  final _opening = <String>{};
  static const statuses = [
    'pending',
    'confirmed',
    'assigned',
    'picking_up',
    'delivering',
    'risk_hold',
    'return_approved',
    'returning',
    'returned',
    'delivered',
    'cancelled',
  ];

  static const _quickStatuses = <({String? value, String label})>[
    (value: null, label: 'Tất cả'),
    (value: 'pending', label: 'Chờ xác nhận'),
    (value: 'delivering', label: 'Đang giao'),
    (value: 'delivered', label: 'Đã giao'),
    (value: 'risk_hold', label: 'Tạm giữ'),
    (value: 'cancelled', label: 'Đã hủy'),
  ];

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void didUpdateWidget(covariant AdminOrdersScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.initialQuery != widget.initialQuery) {
      _search.text = widget.initialQuery;
      _page = 0;
      _load();
    }
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _search.dispose();
    _scroll.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    final version = ++_generation;
    setState(() {
      _loading = true;
      _failed = false;
    });
    try {
      final rows = await _repository.fetchPage(
        query: _search.text,
        status: _status,
        offset: _page * SupabaseAdminOrderRepository.pageSize,
      );
      if (!mounted || version != _generation) return;
      setState(() {
        _hasNext = rows.length > SupabaseAdminOrderRepository.pageSize;
        _orders = rows.take(SupabaseAdminOrderRepository.pageSize).toList();
      });
    } catch (_) {
      if (mounted && version == _generation) setState(() => _failed = true);
    } finally {
      if (mounted && version == _generation) setState(() => _loading = false);
    }
  }

  void _selectStatus(String? value) {
    if (_status == value) return;
    _status = value;
    _page = 0;
    _load();
  }

  Future<void> _open(SupportOrder row) async {
    if (!_opening.add(row.id)) return;
    try {
      await showAdminOrderDetails(
        context,
        row.id,
        _repository,
        proofRepository: widget.proofRepository,
      );
    } finally {
      _opening.remove(row.id);
    }
  }

  void _goPage(int page) {
    _page = page;
    if (_scroll.hasClients) _scroll.jumpTo(0);
    _load();
  }

  @override
  Widget build(BuildContext context) => AdminHudPage(
    child: RefreshIndicator(
      onRefresh: _load,
      child: SingleChildScrollView(
        controller: _scroll,
        key: const PageStorageKey('admin-orders-scroll'),
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Container(
                  width: 3,
                  height: 18,
                  margin: const EdgeInsets.only(right: 10),
                  decoration: BoxDecoration(
                    color: ReviewHudColors.cyan,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
                Expanded(
                  child: Text(
                    AdminStrings.ordersTitle,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTextStyles.headingMedium.copyWith(
                      color: Colors.white,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 3,
                  ),
                  decoration: BoxDecoration(
                    color: ReviewHudColors.cyan.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(4),
                    border: Border.all(
                      color: ReviewHudColors.cyan.withValues(alpha: 0.35),
                    ),
                  ),
                  child: Text(
                    '${_orders.length} · ${AdminStrings.page(_page + 1)}',
                    style: AppTextStyles.mono.copyWith(
                      fontSize: 10.5,
                      fontWeight: FontWeight.w700,
                      color: ReviewHudColors.cyan,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                IconButton(
                  tooltip: AdminStrings.refresh,
                  onPressed: _loading ? null : _load,
                  color: ReviewHudColors.cyan,
                  icon: const Icon(Icons.refresh_rounded, size: 19),
                ),
              ],
            ),
            if (widget.repository == null)
              const Padding(
                padding: EdgeInsets.only(top: 4),
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: GoodsRecoveryEntry(),
                ),
              ),
            const SizedBox(height: 10),
            AdminOrdersAnalytics(
              orders: _orders,
              activeStatus: _status,
              loading: _loading,
              onSelectStatus: _selectStatus,
            ),
            const SizedBox(height: 10),
            AdminSurface(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              child: LayoutBuilder(
                builder: (context, constraints) {
                  final narrow = constraints.maxWidth < 540;
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Wrap(
                        spacing: 10,
                        runSpacing: 8,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          SizedBox(
                            width: narrow ? constraints.maxWidth : 280,
                            child: TextField(
                              controller: _search,
                              style: AppTextStyles.bodySmall.copyWith(
                                color: ReviewHudColors.text,
                              ),
                              decoration: InputDecoration(
                                isDense: true,
                                hintText: AdminStrings.orderSearch,
                                prefixIcon: const Icon(
                                  Icons.search_rounded,
                                  size: 18,
                                  color: ReviewHudColors.cyan,
                                ),
                                suffixIcon: _search.text.isEmpty
                                    ? null
                                    : IconButton(
                                        tooltip: AdminStrings.close,
                                        onPressed: () {
                                          _search.clear();
                                          _page = 0;
                                          _load();
                                        },
                                        icon: const Icon(
                                          Icons.close_rounded,
                                          size: 16,
                                        ),
                                      ),
                              ),
                              onChanged: (_) {
                                _debounce?.cancel();
                                _debounce = Timer(
                                  const Duration(milliseconds: 350),
                                  () {
                                    _page = 0;
                                    _load();
                                  },
                                );
                              },
                            ),
                          ),
                          SizedBox(
                            width: narrow ? constraints.maxWidth : 200,
                            child: DropdownButtonFormField<String>(
                              initialValue: _status ?? '',
                              isExpanded: true,
                              isDense: true,
                              dropdownColor: ReviewHudColors.surfaceStrong,
                              decoration: const InputDecoration(
                                isDense: true,
                                labelText: AdminStrings.status,
                              ),
                              items: [
                                const DropdownMenuItem(
                                  value: '',
                                  child: Text(AdminStrings.all),
                                ),
                                for (final status in statuses)
                                  DropdownMenuItem(
                                    value: status,
                                    child: Text(
                                      SupportOrderUi.statusLabel(status),
                                    ),
                                  ),
                              ],
                              onChanged: (value) =>
                                  _selectStatus(value == '' ? null : value),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      Wrap(
                        spacing: 6,
                        runSpacing: 6,
                        children: [
                          for (final pill in _quickStatuses)
                            _QuickStatusPill(
                              label: pill.label,
                              selected: _status == pill.value,
                              onTap: () => _selectStatus(pill.value),
                            ),
                        ],
                      ),
                    ],
                  );
                },
              ),
            ),
            const SizedBox(height: 10),
            if (_loading)
              const LinearProgressIndicator(
                minHeight: 2,
                color: ReviewHudColors.cyan,
                backgroundColor: ReviewHudColors.surfaceSubtle,
              ),
            if (_failed)
              AdminFailure(onRetry: _load)
            else if (!_loading && _orders.isEmpty)
              const AdminSurface(child: Text(AdminStrings.emptyOrders))
            else if (_orders.isNotEmpty) ...[
              IgnorePointer(
                ignoring: _loading,
                child: AdminOrderTable(orders: _orders, onOpen: _open),
              ),
            ],
            const SizedBox(height: 10),
            AdminSurface(
              padding: EdgeInsets.zero,
              child: LookupPaginationBar(
                summary:
                    '${_orders.length} đơn · ${AdminStrings.page(_page + 1)}',
                pageText: AdminStrings.page(_page + 1),
                previousLabel: AdminStrings.previous,
                nextLabel: AdminStrings.next,
                canPrevious: !_loading && _page > 0,
                canNext: !_loading && _hasNext && !_failed,
                onPrevious: () => _goPage(_page - 1),
                onNext: () => _goPage(_page + 1),
              ),
            ),
          ],
        ),
      ),
    ),
  );
}

class _QuickStatusPill extends StatelessWidget {
  const _QuickStatusPill({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => InkWell(
    onTap: onTap,
    borderRadius: BorderRadius.circular(4),
    child: Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
      decoration: BoxDecoration(
        color: selected
            ? ReviewHudColors.cyan.withValues(alpha: 0.18)
            : ReviewHudColors.surfaceSubtle,
        borderRadius: BorderRadius.circular(4),
        border: Border.all(
          color: selected ? ReviewHudColors.cyan : ReviewHudColors.border,
        ),
      ),
      child: Text(
        label,
        style: AppTextStyles.labelSmall.copyWith(
          fontSize: 11,
          letterSpacing: 0,
          color: selected
              ? ReviewHudColors.cyan
              : ReviewHudColors.textSecondary,
        ),
      ),
    ),
  );
}
