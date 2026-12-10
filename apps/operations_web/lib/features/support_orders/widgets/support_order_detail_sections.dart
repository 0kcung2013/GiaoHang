import 'package:flutter/material.dart';
import 'package:giaohang_design/giaohang_design.dart';

import '../../support/widgets/support_work_theme.dart';
import '../../support_reviews/twin/review_hud_theme.dart';
import '../data/support_order_repository.dart';
import '../models/support_order.dart';
import '../utils/support_order_ui.dart';
import 'support_orders_hud.dart';

class SupportOrderContactBlock extends StatelessWidget {
  const SupportOrderContactBlock({
    required this.title,
    this.name,
    this.phone,
    super.key,
  });

  final String title;
  final String? name;
  final String? phone;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final contactName = name?.trim().isNotEmpty == true
        ? name!
        : 'Chưa cập nhật';
    return SizedBox(
      width: 190,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: isDark
                ? AppTextStyles.labelSmall.copyWith(
                    color: ReviewHudColors.textMuted,
                  )
                : SupportWorkText.sans(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w500,
                    color: SupportWorkColors.textMuted,
                  ),
          ),
          Text(
            contactName,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: isDark
                ? AppTextStyles.labelMedium.copyWith(
                    color: ReviewHudColors.text,
                  )
                : SupportWorkText.sans(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w600,
                    color: SupportWorkColors.text,
                  ),
          ),
          if (phone?.trim().isNotEmpty == true)
            SelectableText(
              phone!,
              style: isDark
                  ? AppTextStyles.bodySmall.copyWith(
                      color: ReviewHudColors.textSecondary,
                    )
                  : SupportWorkText.mono(
                      fontSize: 12,
                      color: SupportWorkColors.textSecondary,
                    ),
            ),
        ],
      ),
    );
  }
}

class SupportOrderFact extends StatelessWidget {
  const SupportOrderFact({required this.label, this.value, super.key});

  final String label;
  final String? value;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return SizedBox(
      width: 190,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: isDark
                ? AppTextStyles.labelSmall.copyWith(
                    color: ReviewHudColors.textMuted,
                  )
                : SupportWorkText.sans(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w500,
                    color: SupportWorkColors.textMuted,
                  ),
          ),
          Text(
            value?.trim().isNotEmpty == true ? value! : 'Chưa cập nhật',
            style: isDark
                ? AppTextStyles.bodyMedium.copyWith(color: ReviewHudColors.text)
                : SupportWorkText.sans(
                    fontSize: 13.5,
                    color: SupportWorkColors.text,
                  ),
          ),
        ],
      ),
    );
  }
}

class SupportOrderTimelineHistory extends StatelessWidget {
  const SupportOrderTimelineHistory({
    required this.orderId,
    required this.repository,
    super.key,
  });

  final String orderId;
  final SupportOrderRepository repository;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return FutureBuilder<List<SupportOrderStatusLog>>(
      future: repository.fetchStatusLogs(orderId),
      builder: (context, snapshot) {
        if (snapshot.connectionState != ConnectionState.done) {
          return const _TimelineLoading();
        }
        if (snapshot.hasError) {
          return Text(
            'Không thể tải lịch sử trạng thái.',
            style: isDark
                ? AppTextStyles.bodySmall.copyWith(color: ReviewHudColors.red)
                : SupportWorkText.sans(
                    fontSize: 12.5,
                    color: SupportWorkColors.error,
                  ),
          );
        }
        final logs = snapshot.data ?? const [];
        if (logs.isEmpty) {
          return Text(
            'Đơn hàng chưa có nhật ký trạng thái.',
            style: isDark
                ? AppTextStyles.bodySmall.copyWith(
                    color: ReviewHudColors.textMuted,
                  )
                : SupportWorkText.sans(
                    fontSize: 12.5,
                    color: SupportWorkColors.textMuted,
                  ),
          );
        }
        return Column(
          children: [
            for (var index = 0; index < logs.length; index++)
              _TimelineItem(log: logs[index], isLast: index == logs.length - 1),
          ],
        );
      },
    );
  }
}

class _TimelineItem extends StatelessWidget {
  const _TimelineItem({required this.log, required this.isLast});

  final SupportOrderStatusLog log;
  final bool isLast;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final color = isDark
        ? SupportOrderUi.statusColor(log.status)
        : orderStatusHudColor(log.status);
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Column(
          children: [
            Icon(Icons.check_circle_rounded, size: 18, color: color),
            if (!isLast)
              Container(
                width: 2,
                height: 42,
                color: isDark
                    ? ReviewHudColors.border
                    : SupportWorkColors.border,
              ),
          ],
        ),
        const SizedBox(width: AppSpacing.sm),
        Expanded(
          child: Padding(
            padding: const EdgeInsets.only(bottom: AppSpacing.md),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  log.displayTitle?.trim().isNotEmpty == true
                      ? log.displayTitle!
                      : SupportOrderUi.statusLabel(log.status),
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
                  SupportOrderUi.formatDateTime(log.createdAt),
                  style: isDark
                      ? AppTextStyles.labelSmall.copyWith(
                          color: ReviewHudColors.textMuted,
                        )
                      : SupportWorkText.mono(
                          fontSize: 11.5,
                          color: SupportWorkColors.textMuted,
                        ),
                ),
                if (log.displayDescription?.trim().isNotEmpty == true)
                  Text(
                    log.displayDescription!,
                    style: isDark
                        ? AppTextStyles.bodySmall.copyWith(
                            color: ReviewHudColors.textSecondary,
                          )
                        : SupportWorkText.sans(
                            fontSize: 12.5,
                            color: SupportWorkColors.textSecondary,
                          ),
                  ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _TimelineLoading extends StatelessWidget {
  const _TimelineLoading();

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Column(
      children: List.generate(
        3,
        (_) => Container(
          height: 18,
          margin: const EdgeInsets.only(bottom: AppSpacing.sm),
          decoration: BoxDecoration(
            color: isDark
                ? ReviewHudColors.surfaceSubtle
                : SupportWorkColors.panelElevated,
            borderRadius: AppRadius.sm,
          ),
        ),
      ),
    );
  }
}
