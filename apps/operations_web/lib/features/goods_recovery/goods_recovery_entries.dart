import 'dart:async';

import 'package:flutter/material.dart';
import 'package:giaohang_design/giaohang_design.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../support/widgets/support_work_theme.dart';
import 'goods_recovery_dialog.dart';
import 'goods_recovery_form.dart';
import 'goods_recovery_queue.dart';
import 'goods_recovery_repository.dart';
import 'goods_recovery_strings.dart';

class GoodsRecoveryEntry extends StatefulWidget {
  const GoodsRecoveryEntry({
    super.key,
    this.orderId,
    this.prominent = false,
    this.isAppeal = false,
  });

  final String? orderId;
  final bool prominent;
  final bool isAppeal;

  @override
  State<GoodsRecoveryEntry> createState() => _GoodsRecoveryEntryState();
}

class _GoodsRecoveryEntryState extends State<GoodsRecoveryEntry> {
  GoodsRecoveryRepository? _repository;
  RealtimeChannel? _channel;
  int _appeals = 0;
  int _revision = 0;
  RecoveryRow? _row;

  @override
  void initState() {
    super.initState();
    _repository = _createRepository();
    _listen();
  }

  GoodsRecoveryRepository? _createRepository() {
    try {
      return GoodsRecoveryRepository(Supabase.instance.client);
    } catch (_) {
      return null;
    }
  }

  void _listen() {
    final repository = _repository;
    if (repository == null || repository.userId == null) return;
    unawaited(_refresh());
    _channel = repository.watch(
      'entry:${identityHashCode(this)}',
      () => unawaited(_refresh()),
      order: widget.orderId,
      creator: widget.orderId == null ? repository.userId : null,
    );
  }

  Future<void> _refresh() async {
    final repository = _repository;
    if (repository == null) return;
    final revision = ++_revision;
    final order = widget.orderId;
    try {
      if (order != null) {
        final row = await repository.client
            .from('driver_goods_recoveries')
            .select('id,approved_at,appeal_state,appeal_reviewed_at')
            .eq('order_id', order)
            .maybeSingle();
        if (mounted && revision == _revision) setState(() => _row = row);
      } else {
        final count = await repository.myAppeals();
        if (mounted && revision == _revision) setState(() => _appeals = count);
      }
    } catch (_) {
      // The dialog has its own loading and retry controls.
    }
  }

  @override
  void dispose() {
    final repository = _repository;
    if (_channel case final channel? when repository != null) {
      unawaited(repository.client.removeChannel(channel));
    }
    super.dispose();
  }

  Future<void> _open() async {
    final repository = _repository;
    if (repository == null) return;
    final order = widget.orderId;
    if (order == null) {
      await showDialog<void>(
        context: context,
        builder: (_) => _GoodsRecoveryQueueDialog(
          repository: repository,
          showMine: _appeals > 0,
        ),
      );
    } else {
      await showGoodsRecovery(context, repository, order);
    }
    if (mounted) unawaited(_refresh());
  }

  @override
  Widget build(BuildContext context) {
    final pendingAppeal =
        widget.isAppeal || _row?['appeal_state'] == 'pending';
    final actionLabel = widget.orderId == null
        ? GoodsRecoveryStrings.title
        : pendingAppeal
        ? 'Xử lý kháng cáo'
        : 'Xử lý truy thu';

    if (widget.prominent) {
      return Container(
        key: const Key('goods-recovery-action-card'),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: pendingAppeal
              ? SupportWorkColors.selectedRow
              : SupportWorkColors.panel,
          borderRadius: SupportWorkRadius.modalBorder,
          border: Border.all(
            color: pendingAppeal
                ? SupportWorkColors.cyanBorder
                : SupportWorkColors.borderStrong,
            width: pendingAppeal ? 1.2 : 1,
          ),
          boxShadow: SupportWorkColors.cardShadow,
        ),
        child: LayoutBuilder(
          builder: (context, constraints) {
            final inlineButton = constraints.maxWidth >= 460;
            final info = Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 38,
                  height: 38,
                  decoration: BoxDecoration(
                    color: pendingAppeal
                        ? SupportWorkColors.cyanSoft
                        : SupportWorkColors.panelElevated,
                    borderRadius: SupportWorkRadius.controlBorder,
                  ),
                  child: Icon(
                    pendingAppeal
                        ? Icons.gavel_rounded
                        : Icons.fact_check_outlined,
                    size: 19,
                    color: pendingAppeal
                        ? SupportWorkColors.cyan
                        : SupportWorkColors.textSecondary,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Wrap(
                        spacing: 8,
                        runSpacing: 4,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          Text(
                            pendingAppeal
                                ? 'Hồ sơ kháng cáo truy thu'
                                : 'Hồ sơ truy thu hàng hóa',
                            style: SupportWorkText.sans(
                              fontSize: 14.5,
                              fontWeight: FontWeight.w700,
                              color: SupportWorkColors.text,
                            ),
                          ),
                          if (_row case final row?) RecoveryStatusChip(row),
                        ],
                      ),
                      const SizedBox(height: 3),
                      Text(
                        pendingAppeal
                            ? 'Xem quyết định truy thu, đối chiếu bằng chứng và gửi đề xuất kết quả kháng cáo.'
                            : 'Kiểm tra bằng chứng giao nhận và lập hoặc theo dõi quyết định truy thu của đơn.',
                        style: SupportWorkText.sans(
                          fontSize: 12.5,
                          color: SupportWorkColors.textSecondary,
                          height: 1.4,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            );
            final actionButton = FilledButton.icon(
              key: const Key('goods-recovery-action-button'),
              onPressed: _repository == null ? null : _open,
              style: FilledButton.styleFrom(
                minimumSize: const Size(0, 40),
                padding: const EdgeInsets.symmetric(horizontal: 14),
              ),
              icon: Icon(
                pendingAppeal
                    ? Icons.gavel_rounded
                    : Icons.fact_check_outlined,
                size: 16,
              ),
              label: Text(actionLabel),
            );
            if (inlineButton) {
              return Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  Expanded(child: info),
                  const SizedBox(width: 14),
                  actionButton,
                ],
              );
            }
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                info,
                const SizedBox(height: 12),
                Align(alignment: Alignment.centerLeft, child: actionButton),
              ],
            );
          },
        ),
      );
    }

    return Wrap(
      spacing: AppSpacing.sm,
      runSpacing: AppSpacing.xs,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        OutlinedButton.icon(
          onPressed: _repository == null ? null : _open,
          icon: const Icon(Icons.fact_check_outlined),
          label: Text(actionLabel),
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
}

class _GoodsRecoveryQueueDialog extends StatelessWidget {
  const _GoodsRecoveryQueueDialog({
    required this.repository,
    required this.showMine,
  });

  final GoodsRecoveryRepository repository;
  final bool showMine;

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
                    GoodsRecoveryStrings.title,
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                ),
                IconButton(
                  tooltip: GoodsRecoveryStrings.close,
                  onPressed: () => Navigator.pop(context),
                  icon: const Icon(Icons.close_rounded),
                ),
              ],
            ),
            Expanded(
              child: GoodsRecoveryQueue(
                repository: repository,
                filters: const [
                  GoodsRecoveryQueueFilter.pendingApproval,
                  GoodsRecoveryQueueFilter.pendingAppeals,
                  GoodsRecoveryQueueFilter.appealsForAdmin,
                  GoodsRecoveryQueueFilter.mine,
                  GoodsRecoveryQueueFilter.all,
                ],
                initialFilter: showMine
                    ? GoodsRecoveryQueueFilter.mine
                    : GoodsRecoveryQueueFilter.pendingApproval,
              ),
            ),
          ],
        ),
      ),
    ),
  );
}
