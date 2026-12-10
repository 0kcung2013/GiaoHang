import 'package:flutter/material.dart';
import 'package:giaohang_design/giaohang_design.dart';

import '../../support/widgets/support_work_theme.dart';
import '../../support_reviews/twin/review_hud_theme.dart';
import '../constants/transaction_strings.dart';
import '../data/transaction_controller.dart';
import '../models/support_transaction.dart';
import '../utils/transaction_ui.dart';
import 'transaction_hud.dart';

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
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        TextField(
          key: const Key('transaction-search'),
          controller: widget.searchController,
          maxLength: 120,
          onChanged: controller.changeSearch,
          style: isDark
              ? AppTextStyles.bodySmall.copyWith(color: ReviewHudColors.text)
              : SupportWorkText.sans(fontSize: 13, color: SupportWorkColors.text),
          decoration: InputDecoration(
            isDense: true,
            hintText: TransactionStrings.search,
            hintStyle: isDark
                ? AppTextStyles.bodySmall.copyWith(
                    color: ReviewHudColors.textMuted,
                  )
                : SupportWorkText.sans(
                    fontSize: 13,
                    color: SupportWorkColors.textMuted,
                  ),
            counterText: '',
            prefixIcon: Icon(
              Icons.search_rounded,
              size: 18,
              color: isDark ? ReviewHudColors.cyan : SupportWorkColors.textMuted,
            ),
            suffixIcon: widget.searchController.text.isEmpty
                ? null
                : IconButton(
                    tooltip: TransactionStrings.clearSearch,
                    onPressed: () {
                      widget.searchController.clear();
                      controller.changeSearch('');
                    },
                    icon: Icon(
                      Icons.close_rounded,
                      size: 17,
                      color: isDark
                          ? ReviewHudColors.textSecondary
                          : SupportWorkColors.textSecondary,
                    ),
                  ),
            filled: true,
            fillColor: isDark
                ? ReviewHudColors.surfaceSubtle
                : SupportWorkColors.bgPage,
            focusColor: isDark
                ? ReviewHudColors.surfaceSubtle
                : SupportWorkColors.bgPage,
            hoverColor: isDark
                ? const Color(0xFF0A1D3D)
                : SupportWorkColors.panelElevated,
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 10,
              vertical: 10,
            ),
            border: OutlineInputBorder(
              borderRadius: isDark
                  ? BorderRadius.circular(5)
                  : SupportWorkRadius.controlBorder,
              borderSide: BorderSide(
                color: isDark
                    ? ReviewHudColors.border
                    : SupportWorkColors.borderStrong,
              ),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: isDark
                  ? BorderRadius.circular(5)
                  : SupportWorkRadius.controlBorder,
              borderSide: BorderSide(
                color: isDark
                    ? ReviewHudColors.border
                    : SupportWorkColors.borderStrong,
              ),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: isDark
                  ? BorderRadius.circular(5)
                  : SupportWorkRadius.controlBorder,
              borderSide: BorderSide(
                color: isDark ? ReviewHudColors.cyan : SupportWorkColors.cyan,
                width: 1.5,
              ),
            ),
          ),
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 6,
          runSpacing: 6,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            TransactionHudMenu<TransactionGroup>(
              key: const Key('transaction-group-filter'),
              tooltip: TransactionStrings.groupLabel,
              icon: Icons.category_outlined,
              value: controller.group,
              choices: {
                for (final group in TransactionGroup.values)
                  group: TransactionUi.group(group),
              },
              onSelected: controller.changeGroup,
            ),
            TransactionHudMenu<String>(
              tooltip: TransactionStrings.status,
              icon: Icons.flag_outlined,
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
            TransactionHudMenu<String>(
              tooltip: TransactionStrings.datesLabel,
              icon: Icons.date_range_outlined,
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
        ),
      ],
    );
  }
}
