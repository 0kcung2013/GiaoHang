import 'package:flutter/material.dart';
import 'package:giaohang_design/giaohang_design.dart';
import 'package:giaohang_domain/giaohang_domain.dart';

import '../business_strings.dart';
import '../utils/business_activity_formatters.dart';
import 'business_ui.dart';

/// Bộ lọc nhanh theo trạng thái đơn và mã vận đơn. Chỉ lọc trong các bản ghi
/// đã tải, không thêm truy vấn.
enum BusinessOrderStatusFilter { all, active, done, cancelled }

bool businessOrderMatches(
  Map<String, dynamic> row, {
  required BusinessOrderStatusFilter status,
  required String query,
}) {
  final value = '${row['status']}';
  final statusOk = switch (status) {
    BusinessOrderStatusFilter.all => true,
    BusinessOrderStatusFilter.active => const {
      'pending',
      'confirmed',
      'assigned',
      'picking_up',
      'delivering',
    }.contains(value),
    BusinessOrderStatusFilter.done => value == 'delivered',
    BusinessOrderStatusFilter.cancelled => value == 'cancelled',
  };
  return statusOk &&
      (query.isEmpty ||
          '${row['tracking_code'] ?? ''}'.toLowerCase().contains(query));
}

class BusinessOrderQuickFilters extends StatelessWidget {
  const BusinessOrderQuickFilters({
    super.key,
    required this.status,
    required this.onStatusChanged,
    required this.onQueryChanged,
  });
  final BusinessOrderStatusFilter status;
  final ValueChanged<BusinessOrderStatusFilter> onStatusChanged;
  final ValueChanged<String> onQueryChanged;

  static const _labels = {
    BusinessOrderStatusFilter.all: BusinessText.statusAll,
    BusinessOrderStatusFilter.active: BusinessText.inProgress,
    BusinessOrderStatusFilter.done: BusinessText.statusDone,
    BusinessOrderStatusFilter.cancelled: BusinessText.statusCancelled,
  };

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      TextField(
        onChanged: (value) => onQueryChanged(value.trim().toLowerCase()),
        textInputAction: TextInputAction.search,
        style: AppTextStyles.bodyMedium,
        decoration: InputDecoration(
          hintText: BusinessText.searchTracking,
          hintStyle: AppTextStyles.bodyMedium.copyWith(
            color: AppColors.textMuted,
          ),
          prefixIcon: const Icon(Icons.search_rounded),
          filled: true,
          fillColor: AppColors.bgCard,
          contentPadding: const EdgeInsets.all(AppSpacing.md),
          enabledBorder: const OutlineInputBorder(
            borderRadius: AppRadius.md,
            borderSide: BorderSide(color: AppColors.border),
          ),
          focusedBorder: const OutlineInputBorder(
            borderRadius: AppRadius.md,
            borderSide: BorderSide(color: AppColors.borderFocus),
          ),
        ),
      ),
      const SizedBox(height: AppSpacing.sm),
      Wrap(
        spacing: AppSpacing.sm,
        runSpacing: AppSpacing.sm,
        children: [
          for (final entry in _labels.entries)
            ChoiceChip(
              label: Text(entry.value),
              selected: status == entry.key,
              onSelected: (_) => onStatusChanged(entry.key),
              showCheckmark: false,
              selectedColor: AppColors.primary,
              backgroundColor: AppColors.bgCard,
              labelStyle: AppTextStyles.bodySmall.copyWith(
                color: status == entry.key
                    ? AppColors.textOnDark
                    : AppColors.textSecondary,
              ),
              side: const BorderSide(color: AppColors.border),
              shape: const RoundedRectangleBorder(borderRadius: AppRadius.sm),
              materialTapTargetSize: MaterialTapTargetSize.padded,
            ),
        ],
      ),
    ],
  );
}

class BusinessActivityFilters extends StatelessWidget {
  const BusinessActivityFilters({
    super.key,
    required this.workspace,
    required this.range,
    required this.actor,
    required this.busy,
    required this.onChooseRange,
    required this.onActorChanged,
    required this.onRangeChanged,
  });
  final BusinessWorkspace workspace;
  final DateTimeRange range;
  final String? actor;
  final bool busy;
  final VoidCallback onChooseRange;
  final ValueChanged<String?> onActorChanged;
  final ValueChanged<DateTimeRange> onRangeChanged;

  @override
  Widget build(BuildContext context) {
    final today = VietnamTime.dateOnly(VietnamTime.now());
    final actors = <String, String>{
      workspace.ownerId!: BusinessText.owner,
      for (final member in workspace.members)
        if (member.memberId != null && member.memberId != workspace.ownerId)
          member.memberId!: member.email,
    };
    if (actor != null && !actors.containsKey(actor)) {
      actors[actor!] = BusinessText.formerEmployee;
    }
    final sameDay = DateUtils.isSameDay(range.start, range.end);
    return BusinessSurface(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            OutlinedButton.icon(
              onPressed: busy ? null : onChooseRange,
              style: OutlinedButton.styleFrom(
                foregroundColor: AppColors.primary,
                side: const BorderSide(color: AppColors.border),
                backgroundColor: AppColors.bgLight,
                shape: const RoundedRectangleBorder(borderRadius: AppRadius.md),
                minimumSize: const Size(48, 52),
                padding: const EdgeInsets.all(AppSpacing.md),
                alignment: AlignmentDirectional.centerStart,
                textStyle: AppTextStyles.labelMedium,
              ),
              icon: const Icon(Icons.calendar_today_outlined, size: 20),
              label: Text(
                sameDay
                    ? businessDay(range.start)
                    : '${businessDay(range.start)} – ${businessDay(range.end)}',
              ),
            ),
            const SizedBox(height: AppSpacing.sm),
            Wrap(
              spacing: AppSpacing.sm,
              runSpacing: AppSpacing.sm,
              children: [
                for (final preset in [
                  (BusinessText.today, today),
                  (
                    BusinessText.thisMonth,
                    DateTime(today.year, today.month, 1),
                  ),
                ])
                  ChoiceChip(
                    label: Text(preset.$1),
                    selected:
                        DateUtils.isSameDay(range.start, preset.$2) &&
                        DateUtils.isSameDay(range.end, today),
                    onSelected: busy
                        ? null
                        : (_) => onRangeChanged(
                            DateTimeRange(start: preset.$2, end: today),
                          ),
                    showCheckmark: false,
                    selectedColor: AppColors.primary,
                    backgroundColor: AppColors.bgCard,
                    labelStyle: AppTextStyles.bodySmall.copyWith(
                      color:
                          DateUtils.isSameDay(range.start, preset.$2) &&
                              DateUtils.isSameDay(range.end, today)
                          ? AppColors.textOnDark
                          : AppColors.textSecondary,
                    ),
                    side: const BorderSide(color: AppColors.border),
                    shape: const RoundedRectangleBorder(
                      borderRadius: AppRadius.sm,
                    ),
                    materialTapTargetSize: MaterialTapTargetSize.padded,
                  ),
              ],
            ),
            const SizedBox(height: AppSpacing.sm),
            DropdownButtonFormField<String>(
              key: ValueKey(actor),
              initialValue: actor ?? '',
              isExpanded: true,
              style: AppTextStyles.bodyMedium.copyWith(
                color: AppColors.textPrimary,
              ),
              dropdownColor: AppColors.bgCard,
              borderRadius: AppRadius.md,
              decoration: InputDecoration(
                labelText: BusinessText.allEmployees,
                labelStyle: AppTextStyles.bodySmall.copyWith(
                  color: AppColors.textSecondary,
                ),
                filled: true,
                fillColor: AppColors.bgLight,
                contentPadding: const EdgeInsets.all(AppSpacing.md),
                enabledBorder: const OutlineInputBorder(
                  borderRadius: AppRadius.md,
                  borderSide: BorderSide(color: AppColors.border),
                ),
                focusedBorder: const OutlineInputBorder(
                  borderRadius: AppRadius.md,
                  borderSide: BorderSide(color: AppColors.borderFocus),
                ),
              ),
              items: [
                const DropdownMenuItem(
                  value: '',
                  child: Text(BusinessText.allEmployees),
                ),
                for (final entry in actors.entries)
                  DropdownMenuItem(
                    value: entry.key,
                    child: Text(
                      entry.value,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
              ],
              onChanged: busy
                  ? null
                  : (value) => onActorChanged(value == '' ? null : value),
            ),
          ],
        ),
      ),
    );
  }
}
