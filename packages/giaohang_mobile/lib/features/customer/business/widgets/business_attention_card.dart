import 'package:flutter/material.dart';
import 'package:giaohang_design/giaohang_design.dart';

import '../business_strings.dart';

class BusinessAttentionItem {
  const BusinessAttentionItem({
    required this.icon,
    required this.message,
    required this.onTap,
  });
  final IconData icon;
  final String message;
  final VoidCallback onTap;
}

/// Khu "Cần xử lý": chỉ hiện khi có việc. Mỗi dòng có biểu tượng cảnh báo và
/// chữ mô tả nên trạng thái không chỉ dựa vào màu.
class BusinessAttentionCard extends StatelessWidget {
  const BusinessAttentionCard({super.key, required this.items});
  final List<BusinessAttentionItem> items;

  @override
  Widget build(BuildContext context) {
    if (items.isEmpty) return const SizedBox.shrink();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(BusinessText.attention, style: AppTextStyles.headingMedium),
        const SizedBox(height: AppSpacing.md),
        DecoratedBox(
          decoration: BoxDecoration(
            color: AppColors.warning.withValues(alpha: 0.08),
            borderRadius: AppRadius.lg,
            border: Border.all(color: AppColors.warning.withValues(alpha: 0.4)),
          ),
          child: Column(
            children: [
              for (var i = 0; i < items.length; i++) ...[
                if (i > 0)
                  Divider(
                    height: 1,
                    color: AppColors.warning.withValues(alpha: 0.25),
                  ),
                InkWell(
                  onTap: items[i].onTap,
                  borderRadius: AppRadius.lg,
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(minHeight: 56),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppSpacing.lg,
                        vertical: AppSpacing.md,
                      ),
                      child: Row(
                        children: [
                          Icon(
                            items[i].icon,
                            color: AppColors.textPrimary,
                            size: 22,
                          ),
                          const SizedBox(width: AppSpacing.md),
                          Expanded(
                            child: Text(
                              items[i].message,
                              style: AppTextStyles.labelMedium,
                            ),
                          ),
                          const Icon(
                            Icons.chevron_right_rounded,
                            color: AppColors.textSecondary,
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }
}

/// Lỗi tải số liệu tổng quan: không chặn phần còn lại của trang chủ.
class BusinessOverviewNotice extends StatelessWidget {
  const BusinessOverviewNotice({super.key, required this.message});
  final String message;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: AppSpacing.sm),
    child: Row(
      children: [
        const Icon(
          Icons.info_outline_rounded,
          size: 16,
          color: AppColors.textSecondary,
        ),
        const SizedBox(width: AppSpacing.xs),
        Expanded(
          child: Text(
            message,
            style: AppTextStyles.bodySmall.copyWith(
              color: AppColors.textSecondary,
            ),
          ),
        ),
      ],
    ),
  );
}
