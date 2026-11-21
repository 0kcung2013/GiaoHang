import 'package:flutter/material.dart';
import 'package:giaohang_design/giaohang_design.dart';
import '../utils/order_hub_strings.dart';

class OrderPagination extends StatelessWidget {
  const OrderPagination({
    super.key,
    required this.page,
    required this.pageCount,
    required this.start,
    required this.end,
    required this.total,
    required this.onPage,
  });
  final int page, pageCount, start, end, total;
  final ValueChanged<int> onPage;

  @override
  Widget build(BuildContext context) => SizedBox(
    width: double.infinity,
    child: DecoratedBox(
      decoration: const BoxDecoration(
        color: AppColors.bgCard,
        border: Border(top: BorderSide(color: AppColors.border)),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.lg,
          vertical: AppSpacing.xs,
        ),
        child: Wrap(
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: AppSpacing.sm,
          children: [
            Text(
              '$start–$end / $total ${OrderHubStrings.ordersUnit}',
              style: AppTextStyles.bodySmall.copyWith(
                color: AppColors.textSecondary,
              ),
            ),
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                IconButton(
                  tooltip: OrderHubStrings.previousPage,
                  onPressed: page > 0 ? () => onPage(page - 1) : null,
                  constraints: const BoxConstraints(
                    minWidth: 48,
                    minHeight: 48,
                  ),
                  icon: const Icon(Icons.chevron_left_rounded),
                ),
                Semantics(
                  liveRegion: true,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.sm,
                    ),
                    child: Text(
                      '${page + 1} / $pageCount',
                      style: AppTextStyles.labelMedium,
                    ),
                  ),
                ),
                IconButton(
                  tooltip: OrderHubStrings.nextPage,
                  onPressed: page + 1 < pageCount
                      ? () => onPage(page + 1)
                      : null,
                  constraints: const BoxConstraints(
                    minWidth: 48,
                    minHeight: 48,
                  ),
                  icon: const Icon(Icons.chevron_right_rounded),
                ),
              ],
            ),
          ],
        ),
      ),
    ),
  );
}
