import 'package:flutter/material.dart';
import 'package:giaohang_design/giaohang_design.dart';
import 'package:giaohang_domain/giaohang_domain.dart';

import '../support_reviews/twin/review_hud_theme.dart';
import 'goods_recovery_form.dart';
import 'goods_recovery_repository.dart';

class GoodsRecoveryQueueList extends StatelessWidget {
  const GoodsRecoveryQueueList({
    super.key,
    required this.rows,
    required this.onOpen,
  });

  final List<RecoveryRow> rows;
  final ValueChanged<String> onOpen;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return LayoutBuilder(
      builder: (context, constraints) {
        final wide =
            constraints.maxWidth >= 820 &&
            MediaQuery.textScalerOf(context).scale(1) < 1.35;
        if (!wide) {
          return ListView.separated(
            itemCount: rows.length,
            separatorBuilder: (_, _) => const SizedBox(height: AppSpacing.sm),
            itemBuilder: (context, index) => _QueueCard(
              row: rows[index],
              isDark: isDark,
              onTap: () => onOpen(rows[index]['order_id'] as String),
            ),
          );
        }
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _TableHeader(isDark: isDark),
            Expanded(
              child: ListView.separated(
                itemCount: rows.length,
                separatorBuilder: (_, _) => Divider(
                  height: 1,
                  color: isDark
                      ? ReviewHudColors.borderSubtle
                      : Theme.of(context).colorScheme.outlineVariant,
                ),
                itemBuilder: (context, index) => _QueueTableRow(
                  row: rows[index],
                  isDark: isDark,
                  onTap: () => onOpen(rows[index]['order_id'] as String),
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}

class _TableHeader extends StatelessWidget {
  const _TableHeader({required this.isDark});
  final bool isDark;

  @override
  Widget build(BuildContext context) {
    final style = AppTextStyles.labelSmall.copyWith(
      color: isDark
          ? ReviewHudColors.textMuted
          : Theme.of(context).colorScheme.onSurfaceVariant,
      fontWeight: FontWeight.w700,
      fontSize: 11,
      letterSpacing: 0.5,
    );
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      decoration: BoxDecoration(
        color: isDark
            ? ReviewHudColors.surfaceSubtle
            : Theme.of(context).colorScheme.surfaceContainerLow,
        border: Border(
          top: BorderSide(
            color: isDark
                ? ReviewHudColors.borderSubtle
                : Theme.of(context).colorScheme.outlineVariant,
          ),
          bottom: BorderSide(
            color: isDark
                ? ReviewHudColors.border
                : Theme.of(context).colorScheme.outlineVariant,
          ),
        ),
      ),
      child: Row(
        children: [
          Expanded(flex: 3, child: Text('ĐƠN HÀNG & TÀI XẾ', style: style)),
          const SizedBox(width: 12),
          Expanded(flex: 2, child: Text('PHÂN LOẠI', style: style)),
          const SizedBox(width: 12),
          Expanded(flex: 2, child: Text('TRUY THU', style: style)),
          const SizedBox(width: 12),
          Expanded(flex: 2, child: Text('VI PHẠM', style: style)),
          const SizedBox(width: 12),
          Expanded(flex: 2, child: Text('TRẠNG THÁI', style: style)),
          const SizedBox(width: 12),
          SizedBox(
            width: 116,
            child: Text('CẬP NHẬT', textAlign: TextAlign.end, style: style),
          ),
          const SizedBox(width: 28),
        ],
      ),
    );
  }
}

class _QueueTableRow extends StatelessWidget {
  const _QueueTableRow({
    required this.row,
    required this.isDark,
    required this.onTap,
  });

  final RecoveryRow row;
  final bool isDark;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final info = _RowSummary.from(row);
    final primaryText = isDark
        ? ReviewHudColors.text
        : theme.colorScheme.onSurface;
    final secondaryText = isDark
        ? ReviewHudColors.textSecondary
        : theme.colorScheme.onSurfaceVariant;
    final mutedText = isDark
        ? ReviewHudColors.textMuted
        : theme.colorScheme.onSurfaceVariant;

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        hoverColor: isDark
            ? ReviewHudColors.surfaceHover
            : theme.colorScheme.primary.withValues(alpha: 0.04),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Expanded(
                flex: 3,
                child: Row(
                  children: [
                    Container(
                      width: 36,
                      height: 36,
                      decoration: BoxDecoration(
                        color: info.accent.withValues(
                          alpha: isDark ? 0.14 : 0.1,
                        ),
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(
                          color: info.accent.withValues(
                            alpha: isDark ? 0.38 : 0.25,
                          ),
                        ),
                      ),
                      child: Icon(
                        Icons.inventory_2_outlined,
                        size: 18,
                        color: info.accent,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            'Đơn ${info.trackingCode}',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: AppTextStyles.labelLarge.copyWith(
                              color: primaryText,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            info.driverName,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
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
              const SizedBox(width: 12),
              Expanded(
                flex: 2,
                child: Text(
                  info.categoryLabel,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: AppTextStyles.bodyMedium.copyWith(
                    color: primaryText,
                    fontSize: 13,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                flex: 2,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      info.amountLabel,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTextStyles.mono.copyWith(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w700,
                        color: isDark ? ReviewHudColors.cyan : primaryText,
                      ),
                    ),
                    if (info.amountCaption != null) ...[
                      const SizedBox(height: 2),
                      Text(
                        info.amountCaption!,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppTextStyles.bodySmall.copyWith(
                          color: mutedText,
                          fontSize: 11.5,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                flex: 2,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      info.pointsLabel,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTextStyles.labelMedium.copyWith(
                        color: primaryText,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    if (info.measureLabel != null) ...[
                      const SizedBox(height: 2),
                      Text(
                        info.measureLabel!,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppTextStyles.bodySmall.copyWith(
                          color: secondaryText,
                          fontSize: 11.5,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                flex: 2,
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: RecoveryStatusChip(row),
                ),
              ),
              const SizedBox(width: 12),
              SizedBox(
                width: 116,
                child: Text(
                  info.updatedLabel,
                  textAlign: TextAlign.end,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTextStyles.mono.copyWith(
                    fontSize: 11.5,
                    color: mutedText,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Icon(
                Icons.chevron_right_rounded,
                size: 20,
                color: isDark ? ReviewHudColors.cyan : secondaryText,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _QueueCard extends StatelessWidget {
  const _QueueCard({
    required this.row,
    required this.isDark,
    required this.onTap,
  });

  final RecoveryRow row;
  final bool isDark;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final info = _RowSummary.from(row);
    final primaryText = isDark
        ? ReviewHudColors.text
        : theme.colorScheme.onSurface;
    final secondaryText = isDark
        ? ReviewHudColors.textSecondary
        : theme.colorScheme.onSurfaceVariant;

    return Material(
      color: isDark
          ? ReviewHudColors.surfaceSubtle
          : theme.colorScheme.surfaceContainerLow,
      shape: RoundedRectangleBorder(
        borderRadius: AppRadius.md,
        side: BorderSide(
          color: isDark
              ? ReviewHudColors.border
              : theme.colorScheme.outlineVariant,
        ),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: 10,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    width: 34,
                    height: 34,
                    decoration: BoxDecoration(
                      color: info.accent.withValues(alpha: isDark ? 0.14 : 0.1),
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(
                        color: info.accent.withValues(
                          alpha: isDark ? 0.38 : 0.25,
                        ),
                      ),
                    ),
                    child: Icon(
                      Icons.inventory_2_outlined,
                      size: 17,
                      color: info.accent,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Đơn ${info.trackingCode}',
                          style: AppTextStyles.labelLarge.copyWith(
                            color: primaryText,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          info.driverName,
                          style: AppTextStyles.bodySmall.copyWith(
                            color: secondaryText,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Icon(
                    Icons.chevron_right_rounded,
                    size: 20,
                    color: isDark ? ReviewHudColors.cyan : secondaryText,
                  ),
                ],
              ),
              Text(
                info.categoryLabel,
                style: AppTextStyles.bodyMedium.copyWith(
                  color: primaryText,
                  fontSize: 13,
                ),
              ),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  RecoveryStatusChip(row),
                  if (info.amountLabel != '—')
                    Text(
                      info.amountLabel,
                      style: AppTextStyles.mono.copyWith(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        color: isDark ? ReviewHudColors.cyan : primaryText,
                      ),
                    ),
                  if (info.pointsLabel != '—')
                    Text(
                      info.measureLabel == null
                          ? info.pointsLabel
                          : '${info.pointsLabel} · ${info.measureLabel}',
                      style: AppTextStyles.bodySmall.copyWith(
                        color: secondaryText,
                      ),
                    ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _RowSummary {
  const _RowSummary({
    required this.trackingCode,
    required this.driverName,
    required this.categoryLabel,
    required this.amountLabel,
    required this.amountCaption,
    required this.pointsLabel,
    required this.measureLabel,
    required this.updatedLabel,
    required this.accent,
  });

  final String trackingCode;
  final String driverName;
  final String categoryLabel;
  final String amountLabel;
  final String? amountCaption;
  final String pointsLabel;
  final String? measureLabel;
  final String updatedLabel;
  final Color accent;

  factory _RowSummary.from(RecoveryRow row) {
    final approved = row['approved_at'] != null;
    final appeal = row['appeal_state'];
    final accent = switch (appeal) {
      'pending' => ReviewHudColors.amber,
      'revoked' => ReviewHudColors.red,
      'reduced' => ReviewHudColors.violet,
      _ when !approved => ReviewHudColors.blue,
      _ => ReviewHudColors.emerald,
    };
    final amountDue = row['amount_due'] as int?;
    final grossAmount = row['gross_amount'] as int?;
    final lossAmount = row['loss_amount'] as int?;
    final collected = row['amount_collected'] as int?;
    final displayAmount = approved
        ? amountDue ?? grossAmount ?? lossAmount
        : grossAmount ?? amountDue ?? lossAmount;
    final amountCaption = displayAmount == null
        ? null
        : approved
        ? collected != null
              ? 'Đã thu ${formatVnd(collected)}'
              : 'Đã duyệt'
        : 'Dự kiến truy thu';

    final points = row['points'] as int?;
    final measureKey = row['measure'] as String?;
    final lockDays = row['lock_days'] as int? ?? 0;
    final baseMeasure = measureKey == null
        ? null
        : goodsRecoveryMeasures[measureKey];
    final measureLabel = baseMeasure == null
        ? null
        : lockDays > 0
        ? '$baseMeasure · $lockDays ngày'
        : baseMeasure;

    return _RowSummary(
      trackingCode: '${row['tracking_code'] ?? '—'}',
      driverName: '${row['driver_name'] ?? '—'}',
      categoryLabel: goodsRecoveryCategories[row['category']] ?? '—',
      amountLabel: displayAmount == null ? '—' : formatVnd(displayAmount),
      amountCaption: amountCaption,
      pointsLabel: points == null ? '—' : '$points điểm',
      measureLabel: measureLabel,
      updatedLabel: recoveryDate(row['updated_at']),
      accent: accent,
    );
  }
}
