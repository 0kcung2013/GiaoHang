import 'package:flutter/material.dart';
import 'package:giaohang_design/giaohang_design.dart';
import 'package:giaohang_domain/giaohang_domain.dart';

import '../support/widgets/support_work_theme.dart';
import 'support_review_labels.dart';
import 'support_review_repository.dart';
import 'twin/review_hud_theme.dart';
import 'widgets/review_ops_style.dart';

typedef ReviewCaseChange =
    void Function(
      String action,
      String label, {
      Map<String, String>? choices,
      bool? points,
    });

class ReviewCaseActions extends StatelessWidget {
  const ReviewCaseActions({
    required this.row,
    required this.busy,
    required this.onClaim,
    required this.onConclude,
    required this.onDriverConversation,
    required this.onChange,
    this.showPrimary = true,
    super.key,
  });

  final ReviewRow row;
  final bool busy;
  final VoidCallback onClaim;
  final VoidCallback onConclude;
  final VoidCallback onDriverConversation;
  final ReviewCaseChange onChange;
  final bool showPrimary;

  @override
  Widget build(BuildContext context) {
    final state = row['state'] as String;
    final mine = row['mine'] == true;
    final closed = state == 'closed';
    final pending = row['appeal_state'] == 'pending';
    final staff = {
      for (final item in reviewRows(row['staff']))
        item['id'] as String: item['name'] as String? ?? 'CSKH',
    }..remove(row['assignee']);
    return ReviewCasePanel(
      title: 'Xử lý hồ sơ',
      children: [
        Text(reviewStates[state] ?? '—', style: AppTextStyles.labelLarge),
        Text('Phụ trách: ${row['assignee_name'] ?? 'Chưa nhận'}'),
        Text('Lý do: ${reviewCategories[row['category']] ?? '—'}'),
        if (!closed && row['direction'] == 'customer_to_driver')
          const Text('Điểm: Chờ xác minh'),
        if (closed) ...[
          const SizedBox(height: AppSpacing.md),
          Text(
            reviewOutcomes[row['outcome']] ?? '—',
            style: AppTextStyles.headingSmall,
          ),
          SelectableText(row['reason'] as String? ?? '—'),
          if (row['points'] != null)
            Text(
              row['revoked_at'] == null
                  ? 'Điểm đã ghi: ${row['points']}'
                  : 'Điểm vi phạm đã gỡ',
            ),
          if (row['wallet_charge'] case final int amount)
            Text(
              'Ví: ${reviewMoney(amount)} · ${row['revoked_at'] == null ? 'Chờ chi trả' : 'Đã điều chỉnh'}',
            ),
          if (row['wallet_charge'] == null &&
              (row['loss_amount'] as int? ?? 0) > 0)
            const Text('Giá trị hàng đã được bù theo sổ COD/sự cố.'),
        ],
        if (row['appeal_state'] != null) ...[
          const SizedBox(height: AppSpacing.md),
          Text(
            reviewAppeals[row['appeal_state']] ?? '—',
            style: AppTextStyles.headingSmall,
          ),
          Text(reviewDate(row['appeal_at'])),
          SelectableText(row['appeal_reason'] as String? ?? '—'),
          if ((row['appeal_stages'] as List?)?.isNotEmpty == true)
            Text(
              'Ảnh được chọn: ${(row['appeal_stages'] as List).map((stage) => switch (stage) {
                'pickup' => 'Lấy hàng',
                'delivery' => 'Giao hàng',
                _ => switch ((pickupProofPhotoNumber(stage?.toString()), deliveryProofPhotoNumber(stage?.toString()))) {
                  (final int number, _) => 'Lấy hàng $number',
                  (_, final int number) => 'Giao hàng $number',
                  _ => 'Trả hàng',
                },
              }).join(', ')}',
            ),
          if (row['appeal_result'] != null)
            SelectableText(row['appeal_result'] as String),
          if (row['driver_ticket_id'] != null)
            TextButton(
              onPressed: busy ? null : () => onDriverConversation(),
              child: const Text('Xem trao đổi và ảnh bổ sung'),
            ),
        ],
        const SizedBox(height: AppSpacing.md),
        if (showPrimary && state == 'new')
          FilledButton(
            onPressed: busy ? null : () => onClaim(),
            child: const Text('Nhận xử lý'),
          ),
        if (showPrimary && mine && state == 'investigating')
          FilledButton(
            onPressed: busy ? null : () => onConclude(),
            child: const Text('Kết luận xử lý'),
          ),
        if (showPrimary && pending)
          FilledButton(
            onPressed: busy
                ? null
                : () => onChange(
                    'resolve_appeal',
                    'Giải quyết kháng cáo',
                    choices: const {
                      'upheld': 'Giữ nguyên vi phạm',
                      'revoked': 'Gỡ vi phạm',
                    },
                  ),
            child: const Text('Giải quyết kháng cáo'),
          ),
        Wrap(
          spacing: AppSpacing.sm,
          runSpacing: AppSpacing.sm,
          children: [
            if (!closed && state != 'new' && staff.isNotEmpty)
              TextButton(
                onPressed: busy
                    ? null
                    : () => onChange(
                        'transfer',
                        'Chuyển phụ trách',
                        choices: staff,
                      ),
                child: const Text('Chuyển phụ trách'),
              ),
            if (!closed && mine) ...[
              TextButton(
                onPressed: busy
                    ? null
                    : () => onChange(
                        'state',
                        'Đổi trạng thái',
                        choices: {
                          for (final status in reviewStates.entries)
                            if (status.key != 'new' &&
                                status.key != 'closed' &&
                                status.key != state)
                              status.key: status.value,
                        },
                      ),
                child: const Text('Đổi trạng thái'),
              ),
              TextButton(
                onPressed: busy
                    ? null
                    : () => onChange(
                        'classify',
                        'Phân loại phản ánh',
                        choices: reviewCategories,
                      ),
                child: const Text('Phân loại'),
              ),
            ],
            if (closed &&
                (row['outcome'] != 'confirmed' || row['points'] == null))
              TextButton(
                onPressed: busy
                    ? null
                    : () => onChange('reopen', 'Mở lại hồ sơ'),
                child: const Text('Mở lại'),
              ),
            if (closed &&
                mine &&
                !pending &&
                row['points'] != null &&
                row['revoked_at'] == null)
              TextButton(
                onPressed: busy
                    ? null
                    : () => onChange(
                        'adjust_points',
                        'Điều chỉnh điểm',
                        points: true,
                      ),
                child: const Text('Điều chỉnh điểm'),
              ),
          ],
        ),
      ],
    );
  }
}

class ReviewCasePanel extends StatelessWidget {
  const ReviewCasePanel({
    required this.title,
    required this.children,
    super.key,
  });
  final String title;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final p = ReviewOpsPalette.of(context);
    final isDark =
        p.isDarkHud || Theme.of(context).brightness == Brightness.dark;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: isDark ? const Color(0xEB071428) : SupportWorkColors.panel,
        borderRadius: isDark ? AppRadius.lg : SupportWorkRadius.modalBorder,
        border: Border.all(
          color: isDark ? ReviewHudColors.border : SupportWorkColors.border,
        ),
        boxShadow: isDark ? null : SupportWorkColors.cardShadow,
      ),
      child: DefaultTextStyle.merge(
        style: TextStyle(
          color: isDark ? ReviewHudColors.text : SupportWorkColors.text,
        ),
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.lg),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                title,
                style: isDark
                    ? AppTextStyles.headingMedium.copyWith(color: Colors.white)
                    : SupportWorkText.sans(
                        fontSize: 15.5,
                        fontWeight: FontWeight.w700,
                        color: SupportWorkColors.text,
                      ),
              ),
              const SizedBox(height: AppSpacing.md),
              ...children,
            ],
          ),
        ),
      ),
    );
  }
}

class ReviewCaseEvent extends StatelessWidget {
  const ReviewCaseEvent(this.event, {super.key});
  final ReviewRow event;

  @override
  Widget build(BuildContext context) {
    final p = ReviewOpsPalette.of(context);
    final isDark =
        p.isDarkHud || Theme.of(context).brightness == Brightness.dark;
    final detail = event['detail'] as Map;
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            '${reviewEvents[event['action']] ?? 'Cập nhật'} · ${event['actor_name'] ?? '—'}',
            style: isDark
                ? AppTextStyles.labelMedium.copyWith(
                    color: ReviewHudColors.text,
                  )
                : SupportWorkText.sans(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: SupportWorkColors.text,
                  ),
          ),
          Text(
            reviewDate(event['created_at']),
            style: isDark
                ? AppTextStyles.bodySmall.copyWith(
                    color: ReviewHudColors.textMuted,
                  )
                : SupportWorkText.mono(
                    fontSize: 11.5,
                    color: SupportWorkColors.textMuted,
                  ),
          ),
          if (detail['reason'] != null)
            SelectableText(
              detail['reason'].toString(),
              style: isDark
                  ? AppTextStyles.bodySmall.copyWith(
                      color: ReviewHudColors.textSecondary,
                    )
                  : SupportWorkText.sans(
                      fontSize: 12.5,
                      color: SupportWorkColors.textSecondary,
                    ),
            ),
          if (detail['from_points'] != detail['to_points'])
            Text(
              'Điểm: ${detail['from_points'] ?? '—'} → ${detail['to_points'] ?? '—'}',
              style: isDark
                  ? AppTextStyles.bodySmall.copyWith(
                      color: ReviewHudColors.amber,
                    )
                  : SupportWorkText.sans(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: SupportWorkColors.warning,
                    ),
            ),
          if (detail['from_state'] != detail['to_state'])
            Text(
              '${reviewStates[detail['from_state']]} → ${reviewStates[detail['to_state']]}',
              style: isDark
                  ? AppTextStyles.bodySmall.copyWith(
                      color: ReviewHudColors.cyan,
                    )
                  : SupportWorkText.sans(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: SupportWorkColors.cyan,
                    ),
            ),
        ],
      ),
    );
  }
}
