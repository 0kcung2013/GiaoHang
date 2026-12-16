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

    final isDark = theme.brightness == Brightness.dark;
    final cardSurface = isDark
        ? ReviewHudColors.surface
        : theme.colorScheme.surfaceContainerLow;
    final cardBorder = isDark
        ? ReviewHudColors.border
        : theme.colorScheme.outlineVariant;
    final primaryText = isDark
        ? ReviewHudColors.text
        : theme.colorScheme.onSurface;
    final secondaryText = isDark
        ? ReviewHudColors.textSecondary
        : theme.colorScheme.onSurfaceVariant;
    final remaining = due - collected;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: AppSpacing.md,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Container(
              width: 42,
              height: 42,
              decoration: BoxDecoration(
                color: isDark
                    ? ReviewHudColors.blue.withValues(alpha: 0.14)
                    : theme.colorScheme.secondaryContainer,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(
                  color: isDark
                      ? ReviewHudColors.blue.withValues(alpha: 0.4)
                      : Colors.transparent,
                ),
              ),
              child: Icon(
                Icons.person_outline_rounded,
                size: 22,
                color: isDark
                    ? ReviewHudColors.blue
                    : theme.colorScheme.onSecondaryContainer,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    row['driver_name'] as String,
                    style: theme.textTheme.titleLarge?.copyWith(
                      fontWeight: FontWeight.w700,
                      color: primaryText,
                    ),
                  ),
                  const SizedBox(height: 6),
                  RecoveryStatusChip(row),
                ],
              ),
            ),
            if (edit != null)
              IconButton(
                tooltip: 'Sửa đề xuất',
                onPressed: busy ? null : edit,
                style: isDark
                    ? IconButton.styleFrom(
                        foregroundColor: ReviewHudColors.cyan,
                        backgroundColor: ReviewHudColors.surfaceSubtle,
                        side: const BorderSide(color: ReviewHudColors.border),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(8),
                        ),
                      )
                    : null,
                icon: const Icon(Icons.edit_outlined, size: 20),
              ),
          ],
        ),
        Container(
          padding: const EdgeInsets.all(AppSpacing.md),
          decoration: BoxDecoration(
            color: cardSurface,
            borderRadius: AppRadius.md,
            border: Border.all(color: cardBorder),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: AppSpacing.sm,
            children: [
              Row(
                children: [
                  Icon(
                    Icons.report_problem_outlined,
                    size: 17,
                    color: isDark
                        ? ReviewHudColors.amber
                        : theme.colorScheme.primary,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      goodsRecoveryCategories[row['category']]!,
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                        color: primaryText,
                      ),
                    ),
                  ),
                ],
              ),
              Text(
                row['reason'] as String,
                style: AppTextStyles.bodyMedium.copyWith(
                  color: primaryText,
                  height: 1.45,
                ),
              ),
              Row(
                children: [
                  Icon(Icons.event_outlined, size: 14, color: secondaryText),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      'Phát sinh · ${recoveryDate(row['occurred_at'])} (GMT+7)',
                      style: AppTextStyles.bodySmall.copyWith(
                        color: secondaryText,
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        Container(
          padding: const EdgeInsets.all(AppSpacing.lg),
          decoration: BoxDecoration(
            color: cardSurface,
            borderRadius: AppRadius.md,
            border: Border.all(color: cardBorder),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: AppSpacing.sm,
            children: [
              Row(
                children: [
                  Icon(
                    Icons.account_balance_wallet_outlined,
                    size: 18,
                    color: isDark
                        ? ReviewHudColors.cyan
                        : theme.colorScheme.primary,
                  ),
                  const SizedBox(width: 8),
                  Text(
                    'Quyết định truy thu',
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                      color: primaryText,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 2),
              _Amount('Thiệt hại xác minh', loss),
              if (gross > loss)
                _Amount('Bổ sung do chiếm giữ · 50%', gross - loss),
              if (covered > 0) _Amount('Đã bù từ sổ COD/sự cố', covered),
              Divider(height: 12, color: lineColor),
              _Amount(
                approved ? 'Số phải thu theo quyết định' : 'Dự kiến phải thu',
                due,
                strong: true,
                accent: isDark ? ReviewHudColors.cyan : null,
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
                remaining,
                strong: remaining > 0,
                accent: isDark
                    ? (remaining > 0
                          ? ReviewHudColors.amber
                          : ReviewHudColors.emerald)
                    : null,
              ),
            ],
          ),
        ),
        Container(
          padding: const EdgeInsets.all(AppSpacing.md),
          decoration: BoxDecoration(
            color: cardSurface,
            borderRadius: AppRadius.md,
            border: Border.all(color: cardBorder),
          ),
          child: Row(
            children: [
              Container(
                width: 38,
                height: 38,
                decoration: BoxDecoration(
                  color: (isDark ? ReviewHudColors.amber : AppColors.warning)
                      .withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(
                    color: (isDark ? ReviewHudColors.amber : AppColors.warning)
                        .withValues(alpha: 0.35),
                  ),
                ),
                child: Icon(
                  Icons.shield_outlined,
                  size: 20,
                  color: isDark ? ReviewHudColors.amber : AppColors.warning,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '$points điểm · $measure',
                      style: AppTextStyles.labelLarge.copyWith(
                        color: primaryText,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      pendingAppeal
                          ? 'Tạm dừng tính điểm và biện pháp của hồ sơ này'
                          : lock != null && lock.isAfter(DateTime.now())
                          ? 'Mở nhận đơn · ${recoveryDate(lock)} (GMT+7)'
                          : approved
                          ? 'Duyệt · ${recoveryDate(row['approved_at'])} (GMT+7)'
                          : '${data['active_points'] ?? 0} điểm đang có hiệu lực',
                      style: AppTextStyles.bodySmall.copyWith(
                        color: secondaryText,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        if (row['appeal_reason'] case final String reason)
          Container(
            padding: const EdgeInsets.all(AppSpacing.lg),
            decoration: BoxDecoration(
              color: isDark
                  ? ReviewHudColors.amber.withValues(alpha: 0.08)
                  : theme.colorScheme.surfaceContainerLow,
              borderRadius: AppRadius.md,
              border: Border.all(
                color: isDark
                    ? ReviewHudColors.amber.withValues(alpha: 0.45)
                    : lineColor,
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: AppSpacing.sm,
              children: [
                Row(
                  children: [
                    Icon(
                      Icons.flag_outlined,
                      size: 18,
                      color: isDark
                          ? ReviewHudColors.amber
                          : theme.colorScheme.tertiary,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'Kháng cáo của tài xế',
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w700,
                          color: primaryText,
                        ),
                      ),
                    ),
                  ],
                ),
                Text(
                  recoveryDate(row['appeal_at']),
                  style: AppTextStyles.bodySmall.copyWith(color: secondaryText),
                ),
                Text(
                  reason,
                  style: AppTextStyles.bodyMedium.copyWith(color: primaryText),
                ),
                if ((row['appeal_proofs'] as List).isNotEmpty)
                  Text(
                    'Có ${(row['appeal_proofs'] as List).length} ảnh giao nhận đính kèm. Đối chiếu ở mục bằng chứng.',
                    style: AppTextStyles.bodySmall.copyWith(
                      color: isDark ? ReviewHudColors.cyan : secondaryText,
                    ),
                  ),
                if (row['appeal_result'] case final String result)
                  Text(
                    'Kết quả · $result',
                    style: AppTextStyles.bodyMedium.copyWith(
                      color: primaryText,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                if (pendingAppeal && proposal != null) ...[
                  Divider(color: lineColor),
                  Text(
                    'CSKH đề xuất · ${goodsRecoveryAppealLabel(proposal['outcome']) ?? '—'}',
                    style: theme.textTheme.labelLarge?.copyWith(
                      color: isDark ? ReviewHudColors.cyan : primaryText,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  Text(
                    '${proposal['reason']}',
                    style: AppTextStyles.bodyMedium.copyWith(
                      color: primaryText,
                    ),
                  ),
                  if (proposal['outcome'] == 'reduced')
                    Text(
                      'Phải thu ${formatVnd(proposal['due'] as int)} · ${proposal['points']} điểm · ${proposal['days']} ngày khóa',
                      style: AppTextStyles.mono.copyWith(
                        fontSize: 12.5,
                        color: isDark ? ReviewHudColors.amber : secondaryText,
                      ),
                    ),
                ],
              ],
            ),
          ),
        if (canDecide && !approved && !canApprove)
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: isDark
                  ? ReviewHudColors.amber.withValues(alpha: 0.1)
                  : theme.colorScheme.tertiaryContainer,
              borderRadius: AppRadius.sm,
              border: Border.all(
                color: isDark
                    ? ReviewHudColors.amber.withValues(alpha: 0.4)
                    : Colors.transparent,
              ),
            ),
            child: Text(
              'Hoàn tất xử lý đơn và đối soát tiền giữ của đơn trước khi duyệt truy thu.',
              style: AppTextStyles.bodySmall.copyWith(
                color: isDark
                    ? ReviewHudColors.amber
                    : theme.colorScheme.onTertiaryContainer,
              ),
            ),
          ),
        const SizedBox(height: 2),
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
                style: OutlinedButton.styleFrom(
                  minimumSize: const Size(0, 42),
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                ),
                icon: const Icon(Icons.forum_outlined, size: 18),
                label: Text(
                  row['appeal_at'] != null
                      ? 'Ảnh minh chứng và trao đổi'
                      : 'Xem trao đổi với tài xế',
                ),
              )
            else if (!approved && canContact)
              OutlinedButton.icon(
                onPressed: busy ? null : () => change('contact', const {}),
                style: OutlinedButton.styleFrom(
                  minimumSize: const Size(0, 42),
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                ),
                icon: const Icon(Icons.forum_outlined, size: 18),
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
                style: FilledButton.styleFrom(
                  minimumSize: const Size(0, 42),
                  padding: const EdgeInsets.symmetric(horizontal: 18),
                ),
                icon: const Icon(Icons.check_rounded, size: 18),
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
                style: FilledButton.styleFrom(
                  minimumSize: const Size(0, 42),
                  padding: const EdgeInsets.symmetric(horizontal: 18),
                ),
                icon: const Icon(
                  Icons.account_balance_wallet_outlined,
                  size: 18,
                ),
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
                style: FilledButton.styleFrom(
                  minimumSize: const Size(0, 42),
                  padding: const EdgeInsets.symmetric(horizontal: 18),
                ),
                icon: const Icon(Icons.fact_check_outlined, size: 18),
                label: Text(
                  reviewed ? 'Cập nhật đề xuất kháng cáo' : 'Xử lý kháng cáo',
                ),
              ),
            if (canDecide && pendingAppeal && !reviewed)
              Text(
                'Chờ CSKH đối chiếu bằng chứng và gửi đề xuất.',
                style: AppTextStyles.bodySmall.copyWith(color: secondaryText),
              ),
            if (canDecide && pendingAppeal && reviewed)
              FilledButton.icon(
                onPressed: busy
                    ? null
                    : () => _review(context, row, proposal: proposal),
                style: FilledButton.styleFrom(
                  minimumSize: const Size(0, 42),
                  padding: const EdgeInsets.symmetric(horizontal: 18),
                ),
                icon: const Icon(Icons.gavel_rounded, size: 18),
                label: const Text('Duyệt kháng cáo'),
              ),
            if (canDecide && approved && !pendingAppeal && !revoked)
              TextButton(
                onPressed: busy
                    ? null
                    : () => _review(context, row, revoke: true),
                style: TextButton.styleFrom(
                  minimumSize: const Size(0, 42),
                  foregroundColor: isDark
                      ? ReviewHudColors.red
                      : theme.colorScheme.error,
                ),
                child: const Text('Hủy quyết định'),
              ),
          ],
        ),
      ],
    );
  }
}

class _Amount extends StatelessWidget {
  const _Amount(this.label, this.value, {this.strong = false, this.accent});
  final String label;
  final int value;
  final bool strong;
  final Color? accent;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          flex: 3,
          child: Text(
            label,
            style: AppTextStyles.bodyMedium.copyWith(
              color: strong
                  ? (isDark ? ReviewHudColors.text : theme.colorScheme.onSurface)
                  : (isDark
                        ? ReviewHudColors.textSecondary
                        : theme.colorScheme.onSurfaceVariant),
              fontWeight: strong ? FontWeight.w600 : FontWeight.w400,
            ),
          ),
        ),
        const SizedBox(width: AppSpacing.sm),
        Flexible(
          flex: 2,
          child: Align(
            alignment: Alignment.centerRight,
            child: Text(
              formatVnd(value),
              textAlign: TextAlign.end,
              style: AppTextStyles.mono.copyWith(
                fontSize: strong ? 15 : 13.5,
                fontWeight: strong ? FontWeight.w700 : FontWeight.w500,
                color:
                    accent ??
                    (isDark
                        ? ReviewHudColors.text
                        : theme.colorScheme.onSurface),
              ),
            ),
          ),
        ),
      ],
    );
  }
}
