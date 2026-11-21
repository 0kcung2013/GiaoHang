import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:giaohang_design/giaohang_design.dart';

import '../business_strings.dart';
import 'business_ui.dart';

class BusinessTodayOrdersCard extends StatelessWidget {
  const BusinessTodayOrdersCard({
    super.key,
    required this.count,
    required this.onOpen,
    required this.onRefresh,
  });
  final AsyncValue<int> count;
  final VoidCallback onOpen;
  final VoidCallback onRefresh;

  @override
  Widget build(BuildContext context) => BusinessSurface(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        InkWell(
          onTap: onOpen,
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.lg),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        BusinessText.todayOrders,
                        style: AppTextStyles.labelMedium,
                      ),
                      const SizedBox(height: AppSpacing.sm),
                      count.when(
                        loading: () => const BusinessLoading(),
                        error: (_, _) => Text(
                          BusinessText.loadError,
                          style: AppTextStyles.bodySmall.copyWith(
                            color: AppColors.error,
                          ),
                        ),
                        data: (value) => Text(
                          '$value',
                          key: const ValueKey('business-today-order-count'),
                          style: AppTextStyles.displayMedium.copyWith(
                            color: AppColors.primary,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: AppSpacing.md),
                const Icon(
                  Icons.chevron_right_rounded,
                  color: AppColors.primary,
                  size: 24,
                ),
                IconButton(
                  tooltip: BusinessText.refreshTodayOrders,
                  onPressed: count.isLoading ? null : onRefresh,
                  icon: const Icon(Icons.refresh_rounded),
                  color: AppColors.textSecondary,
                ),
              ],
            ),
          ),
        ),
      ],
    ),
  );
}
