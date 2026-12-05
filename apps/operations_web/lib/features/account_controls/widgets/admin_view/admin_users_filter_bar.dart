import 'package:flutter/material.dart';
import 'package:giaohang_design/giaohang_design.dart';

import '../../../support_reviews/twin/review_hud_theme.dart';
import '../../controllers/account_directory_controller.dart';

/// Thanh tìm kiếm & bộ lọc tối giản hợp nhất (theo bản Stitch v2).
class AdminUsersFilterBar extends StatelessWidget {
  const AdminUsersFilterBar({
    required this.controller,
    required this.searchController,
    required this.disabledCount,
    required this.onReset,
    super.key,
  });

  final AccountDirectoryController controller;
  final TextEditingController searchController;
  final int disabledCount;
  final VoidCallback onReset;

  static const _roles = [
    ('', 'Tất cả'),
    ('customer', 'Khách'),
    ('driver', 'Tài xế'),
    ('support', 'CSKH'),
    ('admin', 'Admin'),
  ];

  static const _customerKinds = [
    ('individual', 'Cá nhân'),
    ('business', 'Doanh nghiệp'),
    ('unclassified', 'Chưa phân loại'),
  ];

  @override
  Widget build(BuildContext context) {
    final hasAnyFilter =
        controller.search.isNotEmpty ||
        controller.role != null ||
        controller.customerType != null ||
        controller.disabledOnly;
    final showCustomerKinds =
        controller.role == null || controller.role == 'customer';

    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: const Color(0xEB071428),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: ReviewHudColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          LayoutBuilder(
            builder: (context, constraints) {
              final compact =
                  constraints.maxWidth < 740 ||
                  MediaQuery.textScalerOf(context).scale(1) > 1.3;
              final searchBox = SizedBox(
                height: 36,
                child: TextField(
                  key: const ValueKey('admin-users-search'),
                  controller: searchController,
                  maxLength: 120,
                  style: AppTextStyles.bodySmall.copyWith(
                    fontSize: 12.5,
                    color: ReviewHudColors.text,
                  ),
                  decoration: InputDecoration(
                    hintText: 'Tìm tên, SĐT, MST, ID…',
                    counterText: '',
                    isDense: true,
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 8,
                    ),
                    prefixIcon: const Icon(
                      Icons.search_rounded,
                      size: 16,
                      color: ReviewHudColors.cyan,
                    ),
                    suffixIcon: searchController.text.isEmpty
                        ? null
                        : IconButton(
                            tooltip: 'Xóa',
                            icon: const Icon(
                              Icons.close_rounded,
                              size: 14,
                              color: ReviewHudColors.textMuted,
                            ),
                            onPressed: () {
                              searchController.clear();
                              controller.filter(query: '');
                            },
                          ),
                  ),
                  onChanged: (value) => controller.filter(query: value),
                ),
              );

              final roleTabs = Container(
                padding: const EdgeInsets.all(2.5),
                decoration: BoxDecoration(
                  color: const Color(0xFF040D1E),
                  borderRadius: BorderRadius.circular(6),
                  border: Border.all(color: ReviewHudColors.borderSubtle),
                ),
                child: Wrap(
                  spacing: 2,
                  runSpacing: 2,
                  children: [
                    for (final (value, label) in _roles)
                      ReviewHudPillButton(
                        key: ValueKey('admin-users-role-${value.isEmpty ? 'all' : value}'),
                        label: label,
                        selected: (controller.role ?? '') == value,
                        onTap: () => controller.filter(roleValue: value),
                      ),
                  ],
                ),
              );

              if (compact) {
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    searchBox,
                    const SizedBox(height: 8),
                    roleTabs,
                  ],
                );
              }
              return Row(
                children: [
                  Expanded(child: searchBox),
                  const SizedBox(width: 10),
                  roleTabs,
                ],
              );
            },
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            crossAxisAlignment: WrapCrossAlignment.center,
            alignment: WrapAlignment.spaceBetween,
            children: [
              Wrap(
                spacing: 6,
                runSpacing: 6,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  if (showCustomerKinds)
                    for (final (kind, label) in _customerKinds)
                      _MicroChip(
                        key: ValueKey('admin-users-kind-$kind'),
                        label: label,
                        selected: controller.customerType == kind,
                        accent: ReviewHudColors.blue,
                        onTap: () => controller.filter(
                          customerTypeValue: controller.customerType == kind
                              ? ''
                              : kind,
                        ),
                      ),
                  _MicroChip(
                    key: const ValueKey('admin-users-disabled-toggle'),
                    label: disabledCount > 0
                        ? 'Đang khóa ($disabledCount)'
                        : 'Đang khóa',
                    dot: true,
                    selected: controller.disabledOnly,
                    accent: ReviewHudColors.red,
                    onTap: () =>
                        controller.filter(disabled: !controller.disabledOnly),
                  ),
                ],
              ),
              if (hasAnyFilter)
                InkWell(
                  key: const ValueKey('admin-users-clear-filters'),
                  onTap: onReset,
                  borderRadius: BorderRadius.circular(4),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 6,
                      vertical: 3,
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(
                          Icons.refresh_rounded,
                          size: 13,
                          color: ReviewHudColors.textMuted,
                        ),
                        const SizedBox(width: 4),
                        Text(
                          'Xóa lọc',
                          style: AppTextStyles.labelSmall.copyWith(
                            fontSize: 11,
                            letterSpacing: 0,
                            color: ReviewHudColors.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

class _MicroChip extends StatelessWidget {
  const _MicroChip({
    required this.label,
    required this.selected,
    required this.accent,
    required this.onTap,
    this.dot = false,
    super.key,
  });

  final String label;
  final bool selected, dot;
  final Color accent;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Material(
    color: selected ? accent.withValues(alpha: 0.18) : const Color(0xFF040D1E),
    borderRadius: BorderRadius.circular(5),
    clipBehavior: Clip.antiAlias,
    child: InkWell(
      onTap: onTap,
      hoverColor: accent.withValues(alpha: 0.10),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4.5),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(5),
          border: Border.all(
            color: selected
                ? accent.withValues(alpha: 0.78)
                : ReviewHudColors.borderSubtle,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (dot) ...[
              Container(
                width: 6,
                height: 6,
                decoration: BoxDecoration(
                  color: selected ? accent : accent.withValues(alpha: 0.65),
                  shape: BoxShape.circle,
                ),
              ),
              const SizedBox(width: 6),
            ],
            Text(
              label,
              style: AppTextStyles.labelSmall.copyWith(
                fontSize: 11,
                fontWeight: FontWeight.w600,
                letterSpacing: 0,
                color: selected ? accent : ReviewHudColors.textSecondary,
              ),
            ),
          ],
        ),
      ),
    ),
  );
}
