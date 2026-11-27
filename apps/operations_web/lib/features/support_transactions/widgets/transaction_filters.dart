import 'package:flutter/material.dart';
import 'package:giaohang_design/giaohang_design.dart';
import '../../support/widgets/support_lookup_rows.dart';
import '../constants/transaction_strings.dart';
import '../data/transaction_controller.dart';
import '../models/support_transaction.dart';
import '../utils/transaction_ui.dart';

class TransactionFilters extends StatefulWidget {
  const TransactionFilters({
    required this.controller,
    required this.searchController,
    super.key,
  });
  final TransactionController controller;
  final TextEditingController searchController;
  @override
  State<TransactionFilters> createState() => _TransactionFiltersState();
}

class _TransactionFiltersState extends State<TransactionFilters> {
  String _date = 'all';
  DateTimeRange? _range;
  Future<void> _dates(String value) async {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    DateTime? start, end;
    if (value == 'custom') {
      final range = await showDateRangePicker(
        context: context,
        initialDateRange: _range,
        firstDate: DateTime(2020),
        lastDate: today,
        helpText: TransactionStrings.datesLabel,
      );
      if (!mounted || range == null) return;
      _range = range;
      start = range.start;
      end = DateTime(range.end.year, range.end.month, range.end.day + 1);
    } else if (value != 'all') {
      start = DateTime(
        today.year,
        today.month,
        today.day -
            (value == 'today'
                ? 0
                : value == '7'
                ? 6
                : 29),
      );
      end = DateTime(today.year, today.month, today.day + 1);
    }
    setState(() => _date = value);
    widget.controller.changeDates(start, end);
  }

  @override
  Widget build(BuildContext context) {
    final controller = widget.controller;
    return Wrap(
      spacing: AppSpacing.sm,
      runSpacing: AppSpacing.sm,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        SizedBox(
          width: 360,
          child: TextField(
            key: const Key('transaction-search'),
            controller: widget.searchController,
            maxLength: 120,
            onChanged: controller.changeSearch,
            decoration: InputDecoration(
              hintText: TransactionStrings.search,
              counterText: '',
              prefixIcon: const Icon(Icons.search_rounded),
              suffixIcon: widget.searchController.text.isEmpty
                  ? null
                  : IconButton(
                      tooltip: TransactionStrings.clearSearch,
                      onPressed: () {
                        widget.searchController.clear();
                        controller.changeSearch('');
                      },
                      icon: const Icon(Icons.close_rounded),
                    ),
            ),
          ),
        ),
        SupportCompactFilter<TransactionGroup>(
          key: const Key('transaction-group-filter'),
          tooltip: TransactionStrings.groupLabel,
          value: controller.group,
          choices: {
            for (final group in TransactionGroup.values)
              group: TransactionUi.group(group),
          },
          onSelected: controller.changeGroup,
        ),
        SupportCompactFilter<String>(
          tooltip: TransactionStrings.status,
          value: controller.status,
          choices: {
            'all': TransactionStrings.allStatuses,
            for (final status in [
              'pending',
              'completed',
              'failed',
              'expired',
              'refund_required',
              'refunded',
              'reversed',
            ])
              status: TransactionUi.status(status),
          },
          onSelected: controller.changeStatus,
        ),
        SupportCompactFilter<String>(
          tooltip: TransactionStrings.datesLabel,
          value: _date,
          choices: const {
            'all': TransactionStrings.allDates,
            'today': TransactionStrings.today,
            '7': TransactionStrings.sevenDays,
            '30': TransactionStrings.thirtyDays,
            'custom': TransactionStrings.customDates,
          },
          onSelected: _dates,
        ),
      ],
    );
  }
}
