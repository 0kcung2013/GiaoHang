import 'dart:async';

import 'package:flutter/material.dart';
import '../screens/widgets/driver_ui_tokens.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:giaohang_design/giaohang_design.dart';
import 'package:giaohang_domain/giaohang_domain.dart';
import 'package:go_router/go_router.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../order_help/data/customer_support_ticket_repository.dart';
import '../../order_help/widgets/order_help_progress_sheet.dart';
import 'driver_appeal_sheet.dart';
import 'driver_goods_recovery_summary.dart';
import 'driver_violation_repository.dart';

class DriverViolationsScreen extends StatelessWidget {
  const DriverViolationsScreen({this.id, super.key});
  final String? id;

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: DriverColors.bgLight,
    appBar: AppBar(
      backgroundColor: DriverColors.bgCard,
      title: Text(driverViolationsTitle, style: AppTextStyles.headingMedium),
    ),
    body: SafeArea(child: DriverViolationsContent(id: id)),
  );
}

class DriverViolationsContent extends ConsumerStatefulWidget {
  const DriverViolationsContent({this.id, super.key});
  final String? id;

  @override
  ConsumerState<DriverViolationsContent> createState() =>
      _DriverViolationsContentState();
}

class _DriverViolationsContentState
    extends ConsumerState<DriverViolationsContent> {
  late final _repository = ref.read(driverViolationRepositoryProvider);
  late Future<({List<ViolationRow> items, int points, int total})> _future =
      _repository.fetch(id: widget.id);
  int _offset = 0;
  bool _openingChat = false;
  bool _withdrawing = false;
  String? _error;
  RealtimeChannel? _channel;

  @override
  void initState() {
    super.initState();
    _channel = _repository.watchRecoveries(() {
      if (mounted) unawaited(_reload());
    });
  }

  @override
  void dispose() {
    if (_channel case final channel?) {
      unawaited(_repository.stopWatching(channel));
    }
    super.dispose();
  }

  Future<void> _reload() async {
    setState(() {
      _error = null;
      _future = _repository.fetch(id: widget.id, offset: _offset);
    });
    try {
      await _future;
    } catch (_) {
      /* The screen displays the load error. */
    }
  }

  Future<void> _appeal(ViolationRow row) async {
    final submitted = await showDriverAppeal(context, row, _repository);
    if (mounted && submitted == true) await _reload();
  }

  Future<void> _withdraw(ViolationRow row) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Rút kháng cáo?'),
        content: const Text(
          'Quyết định truy thu tiếp tục có hiệu lực. Hệ thống sẽ áp dụng thời gian khóa còn lại nếu có.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Quay lại'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Rút kháng cáo'),
          ),
        ],
      ),
    );
    if (!mounted || confirm != true) return;
    setState(() {
      _withdrawing = true;
      _error = null;
    });
    try {
      await _repository.changeRecovery(row, 'withdraw');
      if (mounted) await _reload();
    } catch (_) {
      if (mounted) {
        setState(
          () => _error =
              'Chưa rút được kháng cáo. Hãy tải lại để kiểm tra trạng thái.',
        );
      }
    } finally {
      if (mounted) setState(() => _withdrawing = false);
    }
  }

  Future<void> _openChat(String ticketId) async {
    setState(() {
      _openingChat = true;
      _error = null;
    });
    try {
      final tickets = SupabaseParticipantSupportTicketRepository();
      final ticket = await tickets.fetchById(ticketId);
      if (mounted) {
        await showSupportTicketProgressSheet(context, ticket, tickets);
      }
    } catch (_) {
      if (mounted) {
        setState(
          () => _error = 'Không mở được trao đổi với CSKH. Vui lòng thử lại.',
        );
      }
    } finally {
      if (mounted) setState(() => _openingChat = false);
    }
  }

  @override
  Widget build(BuildContext context) => FutureBuilder(
    future: _future,
    builder: (context, snapshot) {
      final row = widget.id == null ? null : snapshot.data?.items.firstOrNull;
      final showAppeal =
          snapshot.connectionState == ConnectionState.done &&
          row?['recovery'] != null &&
          row?['can_appeal'] == true;
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(
            child: RefreshIndicator(
              onRefresh: _reload,
              child: ListView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.all(AppSpacing.lg),
                children: [
                  Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 680),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          if (snapshot.connectionState != ConnectionState.done)
                            const LinearProgressIndicator()
                          else if (snapshot.hasError)
                            OutlinedButton(
                              onPressed: _reload,
                              child: const Text('Không tải được. Thử lại'),
                            )
                          else if (widget.id != null &&
                              snapshot.data!.items.isEmpty)
                            const _Surface(
                              children: [
                                Text('Không tìm thấy quyết định vi phạm.'),
                              ],
                            )
                          else if (widget.id != null)
                            _detail(snapshot.data!.items.single)
                          else
                            ..._list(
                              snapshot.data!.items,
                              snapshot.data!.points,
                              snapshot.data!.total,
                            ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          if (showAppeal)
            Material(
              color: DriverColors.bgCard,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.lg,
                  AppSpacing.sm,
                  AppSpacing.lg,
                  AppSpacing.md,
                ),
                child: _appealButton(row!),
              ),
            ),
        ],
      );
    },
  );

  List<Widget> _list(List<ViolationRow> items, int points, int total) => [
    _Surface(
      children: [
        Text('$points điểm còn hiệu lực', style: AppTextStyles.headingLarge),
        const Text('Mỗi điểm có hiệu lực trong 14 ngày kể từ khi phát sinh.'),
      ],
    ),
    const SizedBox(height: AppSpacing.md),
    if (items.isEmpty)
      const _Surface(children: [Text('Bạn chưa có quyết định vi phạm.')]),
    for (final row in items)
      Padding(
        padding: const EdgeInsets.only(bottom: AppSpacing.sm),
        child: Material(
          color: DriverColors.bgCard,
          borderRadius: DriverRadius.lg,
          child: ListTile(
            contentPadding: const EdgeInsets.all(AppSpacing.md),
            title: Text(
              'Đơn ${row['tracking_code'] ?? '—'}',
              style: AppTextStyles.labelLarge,
            ),
            subtitle: Text(
              row['recovery'] == null
                  ? violationStatus(row)
                  : 'Truy thu hàng hóa · ${violationStatus(row)}',
            ),
            trailing: const Icon(Icons.chevron_right_rounded),
            shape: const RoundedRectangleBorder(
              borderRadius: DriverRadius.lg,
              side: BorderSide(color: DriverColors.border),
            ),
            onTap: () async {
              await context.push('$driverViolationsPath/${row['review_id']}');
              if (mounted) await _reload();
            },
          ),
        ),
      ),
    if (total > 25)
      Wrap(
        alignment: WrapAlignment.end,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          IconButton(
            tooltip: 'Trang trước',
            onPressed: _offset == 0
                ? null
                : () {
                    _offset -= 25;
                    _reload();
                  },
            icon: const Icon(Icons.chevron_left_rounded),
          ),
          Text('${_offset + 1}–${_offset + items.length} / $total'),
          IconButton(
            tooltip: 'Trang sau',
            onPressed: _offset + 25 >= total
                ? null
                : () {
                    _offset += 25;
                    _reload();
                  },
            icon: const Icon(Icons.chevron_right_rounded),
          ),
        ],
      ),
  ];

  Widget _detail(ViolationRow row) {
    final expires = DateTime.tryParse(
      row['expires_at'] as String? ?? '',
    )?.toLocal();
    final charge = row['wallet_charge'] as int?;
    final withdrawn = row['appeal_state'] == 'revoked';
    final ticket = row['driver_ticket_id'] as String?;
    final recovery = row['recovery'] as Map?;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: AppSpacing.md,
      children: [
        if (recovery != null)
          DriverGoodsRecoverySummary(row: row)
        else
          _Surface(
            children: [
              Text(
                'Đơn ${row['tracking_code'] ?? '—'}',
                style: AppTextStyles.headingLarge,
              ),
              Text(violationStatus(row), style: AppTextStyles.labelLarge),
              Text(row['reason'] as String? ?? '—'),
              Text(
                '${row['active'] == true ? row['points'] : 0} điểm còn hiệu lực',
              ),
              if (expires != null)
                Text(
                  'Hết hiệu lực ${expires.day}/${expires.month}/${expires.year}',
                ),
              if (row['point_note'] != null)
                Text('Điều chỉnh điểm: ${row['point_note']}'),
              if (charge != null)
                Text(
                  withdrawn
                      ? 'Đã hoàn khoản trừ ví ${formatVnd(charge)}'
                      : 'Đã ghi nợ bồi hoàn ${formatVnd(charge)} · Chờ chi trả',
                ),
              if (charge == null &&
                  (row['loss_amount'] as int? ?? 0) > 0 &&
                  !withdrawn)
                const Text('Giá trị hàng đã được bù theo sổ COD/sự cố.'),
            ],
          ),
        if (violationRows(row['proofs']).isNotEmpty)
          _Surface(
            children: [
              Text('Ảnh giao nhận', style: AppTextStyles.headingSmall),
              Wrap(
                spacing: AppSpacing.sm,
                runSpacing: AppSpacing.sm,
                children: [
                  for (final proof in violationRows(row['proofs']))
                    OutlinedButton.icon(
                      onPressed: () => showDriverReviewProof(context, proof),
                      style: OutlinedButton.styleFrom(
                        minimumSize: const Size(48, 48),
                      ),
                      icon: const Icon(Icons.image_outlined),
                      label: Text(proofStageLabel(proof['stage'])),
                    ),
                ],
              ),
            ],
          ),
        if (row['appeal_state'] != null) ...[
          _Surface(
            children: [
              Text(
                row['appeal_reason'] == null ? 'Kết quả xử lý' : 'Kháng cáo',
                style: AppTextStyles.headingSmall,
              ),
              if (row['appeal_reason'] case final String reason) Text(reason),
              if (row['appeal_result'] != null)
                Text('Kết quả: ${row['appeal_result']}'),
              if (recovery != null && row['appeal_state'] == 'pending')
                OutlinedButton.icon(
                  onPressed: _withdrawing ? null : () => _withdraw(row),
                  icon: const Icon(Icons.undo_rounded),
                  label: const Text('Rút kháng cáo'),
                ),
              if (ticket != null)
                OutlinedButton.icon(
                  onPressed: _openingChat ? null : () => _openChat(ticket),
                  icon: const Icon(Icons.forum_outlined),
                  label: Text(
                    row['appeal_state'] == 'pending'
                        ? 'Gửi ảnh bổ sung cho CSKH'
                        : 'Xem trao đổi với CSKH',
                  ),
                ),
              if (_error != null)
                Text(
                  _error!,
                  style: AppTextStyles.bodySmall.copyWith(
                    color: DriverColors.error,
                  ),
                ),
            ],
          ),
        ],
        if (recovery == null && row['can_appeal'] == true) _appealButton(row),
      ],
    );
  }

  Widget _appealButton(ViolationRow row) => FilledButton(
    onPressed: () => _appeal(row),
    style: FilledButton.styleFrom(
      backgroundColor: DriverColors.accent,
      foregroundColor: DriverColors.textOnAccent,
      minimumSize: const Size(48, 52),
    ),
    child: const Text('Gửi kháng cáo'),
  );
}

class _Surface extends StatelessWidget {
  const _Surface({required this.children});
  final List<Widget> children;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(AppSpacing.lg),
    decoration: BoxDecoration(
      color: DriverColors.bgCard,
      borderRadius: DriverRadius.lg,
      border: Border.all(color: DriverColors.border),
    ),
    child: DefaultTextStyle.merge(
      style: AppTextStyles.bodyMedium,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: AppSpacing.sm,
        children: children,
      ),
    ),
  );
}
