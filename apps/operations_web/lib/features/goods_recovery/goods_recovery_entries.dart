import 'dart:async';

import 'package:flutter/material.dart';
import 'package:giaohang_design/giaohang_design.dart';
import 'package:giaohang_domain/giaohang_domain.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'goods_recovery_dialog.dart';
import 'goods_recovery_form.dart';
import 'goods_recovery_repository.dart';

class GoodsRecoveryEntry extends StatefulWidget {
  const GoodsRecoveryEntry({super.key, this.orderId});
  final String? orderId;

  @override
  State<GoodsRecoveryEntry> createState() => _GoodsRecoveryEntryState();
}

class _GoodsRecoveryEntryState extends State<GoodsRecoveryEntry> {
  late final _repository = GoodsRecoveryRepository(Supabase.instance.client);
  RealtimeChannel? _channel;
  int _appeals = 0;
  int _revision = 0;
  RecoveryRow? _row;

  @override
  void initState() {
    super.initState();
    _listen();
  }

  void _listen() {
    if (_repository.userId == null) return;
    unawaited(_refresh());
    _channel = _repository.watch(
      'entry:${identityHashCode(this)}',
      () => unawaited(_refresh()),
      order: widget.orderId,
      creator: widget.orderId == null ? _repository.userId : null,
    );
  }

  Future<void> _refresh() async {
    final revision = ++_revision;
    final order = widget.orderId;
    try {
      if (order != null) {
        final row = await _repository.client
            .from('driver_goods_recoveries')
            .select('id,approved_at,appeal_state,appeal_reviewed_at')
            .eq('order_id', order)
            .maybeSingle();
        if (mounted && revision == _revision) setState(() => _row = row);
      } else {
        final count = await _repository.myAppeals();
        if (mounted && revision == _revision) setState(() => _appeals = count);
      }
    } catch (_) {
      // The dialog has its own loading and retry controls.
    }
  }

  @override
  void dispose() {
    if (_channel case final channel?) {
      unawaited(_repository.client.removeChannel(channel));
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Wrap(
    spacing: AppSpacing.sm,
    runSpacing: AppSpacing.xs,
    crossAxisAlignment: WrapCrossAlignment.center,
    children: [
      OutlinedButton.icon(
        onPressed: () async {
          final order = widget.orderId;
          if (order == null) {
            await showDialog<void>(
              context: context,
              builder: (_) => _GoodsRecoveryQueue(
                repository: _repository,
                showMine: _appeals > 0,
              ),
            );
          } else {
            await showGoodsRecovery(context, _repository, order);
          }
          if (mounted) unawaited(_refresh());
        },
        icon: const Icon(Icons.fact_check_outlined),
        label: Text(widget.orderId == null ? recoveryTitle : 'Xử lý truy thu'),
      ),
      if (_row case final row?) RecoveryStatusChip(row),
      if (_appeals > 0)
        RecoveryStatusChip(const {
          'appeal_state': 'pending',
          'approved_at': true,
        }, count: _appeals),
    ],
  );
}

enum _QueueScope { pending, appeals, reviewedAppeals, mine, all }

class _GoodsRecoveryQueue extends StatefulWidget {
  const _GoodsRecoveryQueue({required this.repository, required this.showMine});
  final GoodsRecoveryRepository repository;
  final bool showMine;
  @override
  State<_GoodsRecoveryQueue> createState() => _GoodsRecoveryQueueState();
}

class _GoodsRecoveryQueueState extends State<_GoodsRecoveryQueue> {
  late _QueueScope _scope = widget.showMine
      ? _QueueScope.mine
      : _QueueScope.pending;
  late final RealtimeChannel _channel;
  late Future<List<RecoveryRow>> _rows = _load();
  int _offset = 0;

  Future<List<RecoveryRow>> _load() => widget.repository.queue(
    appeals: _scope == _QueueScope.appeals,
    reviewedAppeals: _scope == _QueueScope.reviewedAppeals,
    mine: _scope == _QueueScope.mine,
    pending: _scope == _QueueScope.pending,
    offset: _offset,
  );

  void _refresh() {
    if (mounted) setState(() => _rows = _load());
  }

  @override
  void initState() {
    super.initState();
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
  Widget build(BuildContext context) => Dialog(
    insetPadding: const EdgeInsets.all(AppSpacing.md),
    child: ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 760, maxHeight: 680),
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: AppSpacing.md,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    recoveryTitle,
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                ),
                IconButton(
                  tooltip: 'Tải lại',
                  onPressed: _refresh,
                  icon: const Icon(Icons.refresh_rounded),
                ),
                IconButton(
                  tooltip: 'Đóng',
                  onPressed: () => Navigator.pop(context),
                  icon: const Icon(Icons.close_rounded),
                ),
              ],
            ),
            Wrap(
              spacing: AppSpacing.sm,
              runSpacing: AppSpacing.xs,
              children: [
                for (final scope in _QueueScope.values)
                  ChoiceChip(
                    label: Text(switch (scope) {
                      _QueueScope.pending => 'Chờ duyệt',
                      _QueueScope.appeals => 'Có kháng cáo',
                      _QueueScope.reviewedAppeals => 'Chờ duyệt kháng cáo',
                      _QueueScope.mine => 'Hồ sơ tôi lập',
                      _QueueScope.all => 'Tất cả',
                    }),
                    selected: _scope == scope,
                    onSelected: (_) {
                      _scope = scope;
                      _offset = 0;
                      _refresh();
                    },
                  ),
              ],
            ),
            Expanded(
              child: FutureBuilder<List<RecoveryRow>>(
                future: _rows,
                builder: (context, snapshot) {
                  if (snapshot.hasError) {
                    return Center(
                      child: OutlinedButton(
                        onPressed: _refresh,
                        child: const Text('Không tải được. Thử lại'),
                      ),
                    );
                  }
                  final rows = snapshot.data;
                  if (rows == null) {
                    return const Center(child: CircularProgressIndicator());
                  }
                  return Column(
                    children: [
                      Expanded(
                        child: rows.isEmpty
                            ? const Center(
                                child: Text('Chưa có hồ sơ trong bộ lọc này.'),
                              )
                            : ListView.separated(
                                itemCount: rows.length > 24 ? 24 : rows.length,
                                separatorBuilder: (_, _) =>
                                    const Divider(height: 1),
                                itemBuilder: (context, index) {
                                  final row = rows[index];
                                  return ListTile(
                                    leading: const Icon(
                                      Icons.inventory_2_outlined,
                                    ),
                                    title: Text(
                                      'Đơn ${row['tracking_code']} · ${row['driver_name']}',
                                    ),
                                    subtitle: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          goodsRecoveryCategories[row['category']] ??
                                              '—',
                                        ),
                                        RecoveryStatusChip(row),
                                      ],
                                    ),
                                    trailing: const Icon(
                                      Icons.chevron_right_rounded,
                                    ),
                                    onTap: () => showGoodsRecovery(
                                      context,
                                      widget.repository,
                                      row['order_id'] as String,
                                    ),
                                  );
                                },
                              ),
                      ),
                      if (_offset > 0 || rows.length > 24)
                        Row(
                          mainAxisAlignment: MainAxisAlignment.end,
                          children: [
                            IconButton(
                              tooltip: 'Trang trước',
                              icon: const Icon(Icons.chevron_left),
                              onPressed: _offset == 0
                                  ? null
                                  : () {
                                      _offset -= 24;
                                      _refresh();
                                    },
                            ),
                            Text('Trang ${_offset ~/ 24 + 1}'),
                            IconButton(
                              tooltip: 'Trang sau',
                              icon: const Icon(Icons.chevron_right),
                              onPressed: rows.length <= 24
                                  ? null
                                  : () {
                                      _offset += 24;
                                      _refresh();
                                    },
                            ),
                          ],
                        ),
                    ],
                  );
                },
              ),
            ),
          ],
        ),
      ),
    ),
  );
}
