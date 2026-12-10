import 'dart:async';

import 'package:flutter/material.dart';
import 'package:giaohang_design/giaohang_design.dart';
import 'package:giaohang_domain/giaohang_domain.dart'
    show goodsRecoveryCategories;
import 'package:supabase_flutter/supabase_flutter.dart';

import 'goods_recovery_dialog.dart';
import 'goods_recovery_form.dart';
import 'goods_recovery_repository.dart';
import 'goods_recovery_strings.dart';

class GoodsRecoveryQueue extends StatefulWidget {
  const GoodsRecoveryQueue({
    super.key,
    required this.repository,
    required this.filters,
    this.initialFilter,
  });

  final GoodsRecoveryRepository repository;
  final List<GoodsRecoveryQueueFilter> filters;
  final GoodsRecoveryQueueFilter? initialFilter;

  @override
  State<GoodsRecoveryQueue> createState() => _GoodsRecoveryQueueState();
}

class _GoodsRecoveryQueueState extends State<GoodsRecoveryQueue> {
  static const _pageSize = 24;

  late var _filter = widget.initialFilter ?? widget.filters.first;
  late final RealtimeChannel _channel;
  late Future<List<RecoveryRow>> _rows;
  int _page = 0;

  Future<List<RecoveryRow>> _load() => widget.repository.queue(
    filter: _filter,
    offset: _page * _pageSize,
    pageSize: _pageSize,
  );

  void _refresh() {
    if (!mounted) return;
    final rows = _load();
    setState(() {
      _rows = rows;
    });
  }

  @override
  void initState() {
    super.initState();
    _rows = _load();
    _channel = widget.repository.watch(
      'queue:${identityHashCode(this)}',
      _refresh,
    );
  }

  @override
  void dispose() {
    unawaited(widget.repository.client.removeChannel(_channel));
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    spacing: AppSpacing.sm,
    children: [
      Row(
        children: [
          Expanded(
            child: Wrap(
              spacing: AppSpacing.sm,
              runSpacing: AppSpacing.xs,
              children: [
                for (final filter in widget.filters)
                  ChoiceChip(
                    label: Text(filter.label),
                    selected: _filter == filter,
                    onSelected: (selected) {
                      if (!selected) return;
                      _filter = filter;
                      _page = 0;
                      _refresh();
                    },
                  ),
              ],
            ),
          ),
          IconButton(
            tooltip: GoodsRecoveryStrings.refresh,
            onPressed: _refresh,
            icon: const Icon(Icons.refresh_rounded),
          ),
        ],
      ),
      Expanded(
        child: FutureBuilder<List<RecoveryRow>>(
          future: _rows,
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) {
              return const Center(child: CircularProgressIndicator());
            }
            if (snapshot.hasError) {
              return Center(
                child: OutlinedButton(
                  onPressed: _refresh,
                  child: const Text(GoodsRecoveryStrings.retry),
                ),
              );
            }
            final rows = snapshot.data ?? const <RecoveryRow>[];
            return Column(
              children: [
                Expanded(
                  child: rows.isEmpty
                      ? const Center(child: Text(GoodsRecoveryStrings.empty))
                      : ListView.separated(
                          itemCount: rows.length > _pageSize
                              ? _pageSize
                              : rows.length,
                          separatorBuilder: (_, _) => const Divider(height: 1),
                          itemBuilder: (context, index) =>
                              _caseTile(rows[index]),
                        ),
                ),
                if (_page > 0 || rows.length > _pageSize)
                  Row(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      IconButton(
                        tooltip: GoodsRecoveryStrings.previous,
                        icon: const Icon(Icons.chevron_left),
                        onPressed: _page == 0
                            ? null
                            : () => _goToPage(_page - 1),
                      ),
                      Text(GoodsRecoveryStrings.page(_page + 1)),
                      IconButton(
                        tooltip: GoodsRecoveryStrings.next,
                        icon: const Icon(Icons.chevron_right),
                        onPressed: rows.length <= _pageSize
                            ? null
                            : () => _goToPage(_page + 1),
                      ),
                    ],
                  ),
              ],
            );
          },
        ),
      ),
    ],
  );

  void _goToPage(int page) {
    _page = page;
    _refresh();
  }

  Widget _caseTile(RecoveryRow row) => ListTile(
    leading: const Icon(Icons.inventory_2_outlined),
    title: Text(
      GoodsRecoveryStrings.orderAndDriver(
        row['tracking_code'],
        row['driver_name'],
      ),
    ),
    subtitle: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(goodsRecoveryCategories[row['category']] ?? '—'),
        RecoveryStatusChip(row),
      ],
    ),
    trailing: const Icon(Icons.chevron_right_rounded),
    onTap: () async {
      await showGoodsRecovery(
        context,
        widget.repository,
        row['order_id'] as String,
      );
      _refresh();
    },
  );
}
