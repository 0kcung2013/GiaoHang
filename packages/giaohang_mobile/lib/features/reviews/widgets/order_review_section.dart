import 'package:flutter/material.dart';
import '../../../core/theme/mobile_ui_style.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:giaohang_design/giaohang_design.dart';
import '../../../core/models/order_model.dart';
import '../../../core/models/review_model.dart';
import '../../../core/providers/customer_providers.dart';
import '../../../core/utils/customer_order_feedback_window.dart';
import 'submit_review_sheet.dart';
import '../review_strings.dart';

/// Khối đánh giá trên chi tiết đơn / tracking khi status = delivered.
class OrderReviewSection extends ConsumerWidget {
  const OrderReviewSection({super.key, required this.order, this.driverName});

  final OrderModel order;
  final String? driverName;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (order.status != 'delivered') {
      return const SizedBox.shrink();
    }
    if (order.driverId == null || order.driverId!.isEmpty) {
      return const SizedBox.shrink();
    }

    final reviewAsync = ref.watch(orderReviewProvider(order.id));
    final canReview = ref.watch(
      customerOrderFeedbackOpenProvider(order.actualDeliveredAt),
    );

    return reviewAsync.when(
      loading: () => const _ReviewCardShell(
        child: SizedBox(
          height: 48,
          child: Center(child: CircularProgressIndicator(strokeWidth: 2)),
        ),
      ),
      error: (_, _) => _ReviewCardShell(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Không tải được trạng thái đánh giá',
              style: AppTextStyles.bodySmall.copyWith(
                color: MobileUiStyle.of(context).textSecondary,
              ),
            ),
            TextButton.icon(
              onPressed: () => ref.invalidate(orderReviewProvider(order.id)),
              icon: const Icon(Icons.refresh_rounded),
              label: const Text(ReviewStrings.retry),
            ),
          ],
        ),
      ),
      data: (review) {
        if (review != null) {
          return _ReviewedCard(review: review);
        }
        return canReview
            ? _PendingReviewButton(order: order, driverName: driverName)
            : const SizedBox.shrink();
      },
    );
  }
}

class _ReviewCardShell extends StatelessWidget {
  const _ReviewCardShell({required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(AppSpacing.lg),
      decoration: BoxDecoration(
        color: MobileUiStyle.of(context).bgCard,
        borderRadius: MobileUiStyle.of(context).radius.lg,
        border: Border.all(color: MobileUiStyle.of(context).border),
        boxShadow: AppShadow.subtle,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: MobileUiStyle.of(
                    context,
                  ).warning.withValues(alpha: 0.12),
                  borderRadius: MobileUiStyle.of(context).radius.sm,
                ),
                child: Icon(
                  Icons.star_rounded,
                  color: MobileUiStyle.of(context).warning,
                  size: 20,
                ),
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Text(
                  'Đánh giá tài xế',
                  style: AppTextStyles.headingSmall.copyWith(
                    color: MobileUiStyle.of(context).textPrimary,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          child,
        ],
      ),
    );
  }
}

class _PendingReviewButton extends StatelessWidget {
  const _PendingReviewButton({required this.order, this.driverName});

  final OrderModel order;
  final String? driverName;

  @override
  Widget build(BuildContext context) {
    return ElevatedButton.icon(
      onPressed: () async {
        await showSubmitReviewSheet(
          context: context,
          order: order,
          driverName: driverName,
        );
      },
      icon: const Icon(Icons.star_outline_rounded, size: 20),
      label: const Text(ReviewStrings.reviewNow),
      style: ElevatedButton.styleFrom(
        backgroundColor: MobileUiStyle.of(context).accent,
        foregroundColor: MobileUiStyle.of(context).textOnAccent,
        minimumSize: const Size.fromHeight(48),
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: MobileUiStyle.of(context).radius.md,
        ),
      ),
    );
  }
}

class _ReviewedCard extends StatelessWidget {
  const _ReviewedCard({required this.review});
  final ReviewModel review;

  @override
  Widget build(BuildContext context) {
    return _ReviewCardShell(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              ...List.generate(5, (i) {
                final filled = i < review.rating;
                return Icon(
                  filled ? Icons.star_rounded : Icons.star_outline_rounded,
                  size: 20,
                  color: filled
                      ? MobileUiStyle.of(context).warning
                      : MobileUiStyle.of(context).textMuted,
                );
              }),
              const SizedBox(width: AppSpacing.sm),
              Text(
                '${review.rating}/5',
                style: AppTextStyles.labelMedium.copyWith(
                  color: MobileUiStyle.of(context).textPrimary,
                ),
              ),
            ],
          ),
          if (review.comment != null && review.comment!.trim().isNotEmpty) ...[
            const SizedBox(height: AppSpacing.sm),
            Text(
              review.comment!.trim(),
              style: AppTextStyles.bodySmall.copyWith(
                color: MobileUiStyle.of(context).textSecondary,
                height: 1.4,
              ),
            ),
          ],
          if (review.tags.isNotEmpty) ...[
            const SizedBox(height: AppSpacing.sm),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: [
                for (final id in review.tags)
                  Chip(
                    label: Text(_tagLabel(id)),
                    visualDensity: VisualDensity.compact,
                    materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    labelStyle: AppTextStyles.labelSmall,
                    backgroundColor: MobileUiStyle.of(context).bgLight,
                    side: BorderSide(color: MobileUiStyle.of(context).border),
                    padding: EdgeInsets.zero,
                  ),
              ],
            ),
          ],
          const SizedBox(height: AppSpacing.sm),
          Text(
            'Bạn đã đánh giá đơn này',
            style: AppTextStyles.labelSmall.copyWith(
              color: MobileUiStyle.of(context).success,
            ),
          ),
        ],
      ),
    );
  }

  String _tagLabel(String id) {
    for (final t in customerDriverReviewTags) {
      if (t.id == id) return t.label;
    }
    return id;
  }
}
