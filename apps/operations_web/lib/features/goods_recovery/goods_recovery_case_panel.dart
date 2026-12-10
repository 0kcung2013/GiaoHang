import 'package:flutter/material.dart';
import 'package:giaohang_design/giaohang_design.dart';
import 'package:giaohang_domain/giaohang_domain.dart';
import 'package:go_router/go_router.dart';

import '../support_reviews/twin/review_hud_theme.dart';
import 'goods_recovery_appeal_decision.dart';
import 'goods_recovery_form.dart';
import 'goods_recovery_repository.dart';

class GoodsRecoveryCasePanel extends StatelessWidget {
  const GoodsRecoveryCasePanel({
    super.key,
    required this.data,
    required this.edit,
    required this.busy,
    required this.change,
  });
  final RecoveryRow data;
  final VoidCallback? edit;
  final bool busy;
  final Future<void> Function(String, RecoveryRow) change;

  Future<void> _confirm(
    BuildContext context,
    String action,
    String title,
    String description,
  ) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(title),
        content: Text(description),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Quay lại'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(title),
          ),
        ],
      ),
    );
    if (confirmed == true && context.mounted) await change(action, const {});
  }

  Future<void> _review(
    BuildContext context,
    RecoveryRow row, {
    bool revoke = false,
    bool propose = false,
    RecoveryRow? proposal,
  }) async {
    final result = await showDialog<(String, RecoveryRow)>(
      context: context,
      builder: (_) => GoodsRecoveryAppealDecision(
        row: row,
        revoke: revoke,
        propose: propose,
        proposal: proposal,
      ),
    );
    if (result != null && context.mounted) {
      await change(propose ? 'appeal_review' : result.$1, {
        ...result.$2,
        if (propose) 'p_outcome': result.$1,
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final lineColor = theme.brightness == Brightness.dark
        ? ReviewHudColors.borderSubtle
        : theme.colorScheme.outlineVariant;
    final row = data['case'] as RecoveryRow;
    final wallet = data['wallet'] as RecoveryRow?;
    final approved = row['approved_at'] != null;
    final pendingAppeal = row['appeal_state'] == 'pending';
    final reviewed = row['appeal_reviewed_at'] != null;
    final proposal =
        (data['events'] as List? ?? const [])
                .whereType<RecoveryRow>()
                .where((event) => event['action'] == 'appeal_review')
                .firstOrNull?['detail']
            as RecoveryRow?;
    final revoked = row['appeal_state'] == 'revoked';
    final canDecide = data['admin'] == true;
    final canApprove =
        data['settlement_final'] == true && (wallet?['held'] as int? ?? 0) == 0;
    final canContact = data['actor'] == row['created_by'] || canDecide;
    final gross = row['gross_amount'] as int;
    final loss = row['loss_amount'] as int;
    final covered = approved
        ? row['covered_amount'] as int
        : (wallet?['credited'] as int? ?? 0).clamp(0, loss);
    final due = approved ? row['amount_due'] as int : gross - covered;
    final collected = approved
        ? row['amount_collected'] as int
        : (wallet?['balance'] as int? ?? 0).clamp(0, due);
    final points = row['points'] as int;
    final refunded = row['amount_refunded'] as int;
    final days = row['lock_days'] as int;
    final proposedMeasure = goodsRecoveryMeasures[row['measure']]!;
    final measure = revoked
        ? 'Đã hủy'
        : days > 0
        ? '$proposedMeasure · $days ngày'
        : proposedMeasure;
    final lock = DateTime.tryParse('${row['locked_until']}');

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: AppSpacing.md,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                row['driver_name'] as String,
                style: theme.textTheme.titleLarge,
              ),
            ),
            if (edit != null)
              IconButton(
                tooltip: 'Sửa đề xuất',
                onPressed: busy ? null : edit,
                icon: const Icon(Icons.edit_outlined),
              ),
          ],
        ),
        Align(alignment: Alignment.centerLeft, child: RecoveryStatusChip(row)),
        Text(
          goodsRecoveryCategories[row['category']]!,
          style: theme.textTheme.titleMedium,
        ),
        Text(row['reason'] as String),
        Text('Phát sinh · ${recoveryDate(row['occurred_at'])} (GMT+7)'),
        Card.filled(
          margin: EdgeInsets.zero,
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.lg),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: AppSpacing.sm,
              children: [
                Text('Quyết định truy thu', style: theme.textTheme.titleMedium),
                _Amount('Thiệt hại xác minh', loss),
                if (gross > loss)
                  _Amount('Bổ sung do chiếm giữ · 50%', gross - loss),
                if (covered > 0) _Amount('Đã bù từ sổ COD/sự cố', covered),
                Divider(height: 8, color: lineColor),
                _Amount(
                  approved ? 'Số phải thu theo quyết định' : 'Dự kiến phải thu',
                  due,
                  strong: true,
                ),
                _Amount(
                  !approved
                      ? 'Dự kiến trừ từ ví'
                      : refunded > 0
                      ? 'Đã thu sau hoàn'
                      : 'Đã trừ từ ví',
                  collected,
                ),
                if (refunded > 0) _Amount('Đã hoàn vào ví', refunded),
                _Amount(
                  pendingAppeal
                      ? 'Tạm dừng thu phần còn thiếu'
                      : 'Còn phải thu',
                  due - collected,
                ),
              ],
            ),
          ),
        ),
        ListTile(
          contentPadding: EdgeInsets.zero,
          leading: const Icon(Icons.shield_outlined),
          title: Text('$points điểm · $measure'),
          subtitle: Text(
            pendingAppeal
                ? 'Tạm dừng tính điểm và biện pháp của hồ sơ này'
                : lock != null && lock.isAfter(DateTime.now())
                ? 'Mở nhận đơn · ${recoveryDate(lock)} (GMT+7)'
                : approved
                ? 'Duyệt · ${recoveryDate(row['approved_at'])} (GMT+7)'
                : '${data['active_points'] ?? 0} điểm đang có hiệu lực',
          ),
        ),
        if (row['appeal_reason'] case final String reason)
          Card.outlined(
            margin: EdgeInsets.zero,
            shape: RoundedRectangleBorder(
              borderRadius: AppRadius.md,
              side: BorderSide(color: lineColor),
            ),
            child: Padding(
              padding: const EdgeInsets.all(AppSpacing.lg),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: AppSpacing.sm,
                children: [
                  Text(
                    'Kháng cáo của tài xế',
                    style: theme.textTheme.titleMedium,
                  ),
                  Text(recoveryDate(row['appeal_at'])),
                  Text(reason),
                  if ((row['appeal_proofs'] as List).isNotEmpty)
                    Text(
                      'Có ${(row['appeal_proofs'] as List).length} ảnh giao nhận đính kèm. Đối chiếu ở mục bằng chứng.',
                    ),
                  if (row['appeal_result'] case final String result)
                    Text('Kết quả · $result'),
                  if (pendingAppeal && proposal != null) ...[
                    Divider(color: lineColor),
                    Text(
                      'CSKH đề xuất · ${goodsRecoveryAppealLabel(proposal['outcome']) ?? '—'}',
                      style: theme.textTheme.labelLarge,
                    ),
                    Text('${proposal['reason']}'),
                    if (proposal['outcome'] == 'reduced')
                      Text(
                        'Phải thu ${formatVnd(proposal['due'] as int)} · ${proposal['points']} điểm · ${proposal['days']} ngày khóa',
                      ),
                  ],
                ],
              ),
            ),
          ),
        if (canDecide && !approved && !canApprove)
          const Text(
            'Hoàn tất xử lý đơn và đối soát tiền giữ của đơn trước khi duyệt truy thu.',
          ),
        Wrap(
          spacing: AppSpacing.sm,
          runSpacing: AppSpacing.sm,
          children: [
            if (row['driver_ticket_id'] case final String ticket)
              OutlinedButton.icon(
                onPressed: busy
                    ? null
                    : () {
                        final path = canDecide
                            ? '/admin-ticket'
                            : '/support-ticket';
                        final router = GoRouter.of(context);
                        Navigator.of(
                          context,
                          rootNavigator: true,
                        ).popUntil((route) => route is! PopupRoute);
                        router.push('$path/$ticket');
                      },
                icon: const Icon(Icons.forum_outlined),
                label: Text(
                  row['appeal_at'] != null
                      ? 'Ảnh minh chứng và trao đổi'
                      : 'Xem trao đổi với tài xế',
                ),
              )
            else if (!approved && canContact)
              OutlinedButton.icon(
                onPressed: busy ? null : () => change('contact', const {}),
                icon: const Icon(Icons.forum_outlined),
                label: const Text('Yêu cầu tài xế giải trình'),
              ),
            if (canDecide && !approved)
              FilledButton.icon(
                onPressed: busy || !canApprove
                    ? null
                    : () => _confirm(
                        context,
                        'approve',
                        'Duyệt truy thu',
                        'Duyệt ${formatVnd(due)}, ghi $points điểm và áp dụng $measure. '
                            'Số tiền thực trừ được tính theo số dư khả dụng lúc duyệt. Tài xế sẽ nhận thông báo.',
                      ),
                icon: const Icon(Icons.check_rounded),
                label: const Text('Duyệt truy thu'),
              ),
            if (canDecide &&
                approved &&
                !pendingAppeal &&
                !revoked &&
                due > collected)
              FilledButton.icon(
                onPressed: busy
                    ? null
                    : () => _confirm(
                        context,
                        'collect',
                        'Thu phần còn thiếu',
                        'Trừ tối đa ${formatVnd(due - collected)} từ số dư khả dụng hiện tại.',
                      ),
                icon: const Icon(Icons.account_balance_wallet_outlined),
                label: const Text('Thu phần còn thiếu'),
              ),
            if (!canDecide && pendingAppeal)
              FilledButton.icon(
                onPressed: busy
                    ? null
                    : () => _review(
                        context,
                        row,
                        propose: true,
                        proposal: proposal,
                      ),
                icon: const Icon(Icons.fact_check_outlined),
                label: Text(
                  reviewed ? 'Cập nhật đề xuất kháng cáo' : 'Xử lý kháng cáo',
                ),
              ),
            if (canDecide && pendingAppeal && !reviewed)
              const Text('Chờ CSKH đối chiếu bằng chứng và gửi đề xuất.'),
            if (canDecide && pendingAppeal && reviewed)
              FilledButton.icon(
                onPressed: busy
                    ? null
                    : () => _review(context, row, proposal: proposal),
                icon: const Icon(Icons.gavel_rounded),
                label: const Text('Duyệt kháng cáo'),
              ),
            if (canDecide && approved && !pendingAppeal && !revoked)
              TextButton(
                onPressed: busy
                    ? null
                    : () => _review(context, row, revoke: true),
                child: const Text('Hủy quyết định'),
              ),
          ],
        ),
      ],
    );
  }
}

class _Amount extends StatelessWidget {
  const _Amount(this.label, this.value, {this.strong = false});
  final String label;
  final int value;
  final bool strong;
  @override
  Widget build(BuildContext context) => Row(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Expanded(flex: 3, child: Text(label)),
      const SizedBox(width: AppSpacing.sm),
      Flexible(
        flex: 2,
        child: Align(
          alignment: Alignment.centerRight,
          child: Text(
            formatVnd(value),
            textAlign: TextAlign.end,
            style: strong ? Theme.of(context).textTheme.titleMedium : null,
          ),
        ),
      ),
    ],
  );
}
