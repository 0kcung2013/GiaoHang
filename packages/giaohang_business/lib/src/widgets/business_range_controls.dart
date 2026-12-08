import 'package:flutter/material.dart';
import 'package:giaohang_domain/giaohang_domain.dart';

import '../business_format.dart';
import '../business_sections.dart';
import '../dialogs/business_date_range_dialog.dart';
import 'business_form_controls.dart';

class BusinessRangeControls extends StatelessWidget {
  const BusinessRangeControls({
    super.key,
    required this.range,
    required this.change,
  });

  final DateTimeRange range;
  final ValueChanged<DateTimeRange> change;

  Future<void> _pick(BuildContext context) async {
    final today = VietnamTime.dateOnly(VietnamTime.now());
    final value = await showBusinessDateRangeDialog(
      context,
      range: range,
      firstDate: DateTime(2020),
      lastDate: today,
      currentDate: today,
    );
    if (context.mounted && value != null) {
      if (businessReportBoundary(
            value.end,
          ).difference(businessReportBoundary(value.start)).inDays >=
          366) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Chọn khoảng thời gian tối đa 366 ngày.'),
          ),
        );
        return;
      }
      change(value);
    }
  }

  @override
  Widget build(BuildContext context) => Wrap(
    spacing: 8,
    runSpacing: 8,
    children: [
      for (final period in [BusinessPeriod.today, BusinessPeriod.month])
        BusinessChoice(
          label: period.label,
          selected: period.range() == range,
          onPressed: () => change(period.range()),
        ),
      OutlinedButton.icon(
        key: const ValueKey('business-custom-date-range'),
        style: businessControlStyle(
          compact: true,
          selected: ![
            BusinessPeriod.today,
            BusinessPeriod.month,
          ].any((period) => period.range() == range),
        ),
        onPressed: () => _pick(context),
        icon: const Icon(Icons.calendar_today_outlined, size: 16),
        label: Text(
          range.start == range.end
              ? businessDay(range.start)
              : '${businessDay(range.start)} – ${businessDay(range.end)}',
        ),
      ),
    ],
  );
}
