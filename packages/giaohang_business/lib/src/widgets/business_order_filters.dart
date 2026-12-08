import 'package:flutter/material.dart';

import '../business_sections.dart';
import 'business_form_controls.dart';
import 'business_frame.dart';
import 'business_range_controls.dart';
import 'business_search_field.dart';

enum BusinessOrderSearchBy {
  tracking('Mã vận đơn', 'Ví dụ GH-10647'),
  recipient('Tên người nhận', 'Nhập tên trên đơn'),
  phone('Điện thoại người nhận', 'Nhập số trên đơn');

  const BusinessOrderSearchBy(this.label, this.hint);
  final String label, hint;
}

class BusinessOrderFilters extends StatelessWidget {
  const BusinessOrderFilters({
    super.key,
    required this.range,
    required this.attention,
    required this.trackingHistory,
    required this.searchBy,
    required this.search,
    required this.actor,
    required this.people,
    required this.phase,
    required this.onAttention,
    required this.onRange,
    required this.onSearchBy,
    required this.onQueryChange,
    required this.onSubmit,
    required this.onActor,
    required this.onPhase,
    this.reset,
    this.retryPeople,
  });

  final DateTimeRange range;
  final bool attention, trackingHistory;
  final BusinessOrderSearchBy searchBy;
  final TextEditingController search;
  final String? actor;
  final Map<String, String> people;
  final BusinessOrderPhase? phase;
  final ValueChanged<bool> onAttention;
  final ValueChanged<DateTimeRange> onRange;
  final ValueChanged<BusinessOrderSearchBy> onSearchBy;
  final ValueChanged<String> onQueryChange, onSubmit;
  final ValueChanged<String?> onActor;
  final ValueChanged<BusinessOrderPhase?> onPhase;
  final VoidCallback? reset, retryPeople;

  @override
  Widget build(BuildContext context) => BusinessSurface(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (trackingHistory)
          const Text(
            'Tra mã vận đơn trong lịch sử của bạn và doanh nghiệp',
            style: TextStyle(color: BusinessPalette.muted),
          )
        else
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            spacing: 16,
            runSpacing: 10,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  BusinessChoice(
                    label: BusinessText.allOrders,
                    icon: Icons.list_alt_rounded,
                    selected: !attention,
                    onPressed: () => onAttention(false),
                  ),
                  BusinessChoice(
                    label: BusinessText.needsAttention,
                    icon: Icons.flag_outlined,
                    selected: attention,
                    onPressed: () => onAttention(true),
                  ),
                ],
              ),
              if (!attention)
                BusinessRangeControls(range: range, change: onRange),
            ],
          ),
        if (attention && !trackingHistory)
          const Padding(
            padding: EdgeInsets.only(top: 10),
            child: Text(
              'Đơn đang giao quá giờ dự kiến hoặc đang trong quy trình hoàn hàng.',
              style: TextStyle(color: BusinessPalette.muted),
            ),
          ),
        const Divider(height: 28, color: BusinessPalette.line),
        BusinessFilterGrid(
          key: const ValueKey('business-order-filter-grid'),
          weights: const [2, 3, 2, 2],
          children: [
            BusinessSelect<BusinessOrderSearchBy>(
              key: const ValueKey('business-order-search-mode'),
              label: 'Tìm theo',
              value: searchBy,
              options: {
                for (final mode in BusinessOrderSearchBy.values)
                  mode: mode.label,
              },
              onChanged: onSearchBy,
            ),
            BusinessSearchField(
              key: const ValueKey('business-orders-search'),
              controller: search,
              caption: 'Từ khóa',
              label: searchBy.label,
              hint: searchBy.hint,
              keyboardType: searchBy == BusinessOrderSearchBy.phone
                  ? TextInputType.phone
                  : null,
              maxLength: 60,
              onChanged: onQueryChange,
              onSubmitted: onSubmit,
            ),
            BusinessSelect<String?>(
              label: 'Người tạo',
              value: trackingHistory ? null : actor,
              options: {
                null: 'Tất cả người tạo',
                ...people,
                if (actor != null && !people.containsKey(actor))
                  actor: 'Người tạo đã chọn',
              },
              onChanged: trackingHistory ? null : onActor,
            ),
            BusinessSelect<BusinessOrderPhase?>(
              label: 'Trạng thái',
              value: trackingHistory ? null : phase,
              options: {
                null: 'Tất cả trạng thái',
                for (final phase in BusinessOrderPhase.values)
                  phase: phase.label,
              },
              onChanged: trackingHistory ? null : onPhase,
            ),
          ],
        ),
        if (reset case final clear? when !trackingHistory)
          Align(
            alignment: AlignmentDirectional.centerEnd,
            child: TextButton.icon(
              onPressed: clear,
              icon: const Icon(Icons.filter_alt_off_outlined, size: 18),
              label: const Text('Xóa bộ lọc đơn hàng'),
            ),
          ),
        if (retryPeople case final retry?)
          BusinessLoadNote(
            message: 'Chưa tải được danh sách người tạo.',
            retry: retry,
          ),
      ],
    ),
  );
}
