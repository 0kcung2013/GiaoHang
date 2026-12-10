import 'package:flutter/material.dart';
import 'package:giaohang_design/giaohang_design.dart';
import 'package:giaohang_domain/giaohang_domain.dart';

import '../../support_reviews/twin/review_hud_theme.dart';
import '../constants/platform_fee_strings.dart';
import '../constants/transaction_strings.dart';
import '../data/platform_fee_report_repository.dart';
import '../models/platform_fee_report.dart';
import '../utils/transaction_ui.dart';
import 'admin_platform_fee_overview.dart';
import 'admin_transaction_overview.dart';
import 'platform_fee_report_entries.dart';
import 'transaction_hud.dart';

class AdminPlatformFeeReport extends StatefulWidget {
  const AdminPlatformFeeReport({required this.load, super.key});

  final PlatformFeeReportLoader load;

  @override
  State<AdminPlatformFeeReport> createState() => _AdminPlatformFeeReportState();
}

class _AdminPlatformFeeReportState extends State<AdminPlatformFeeReport> {
  late DateTimeRange _period;
  late Future<PlatformFeeReport> _report;
  PlatformFeeFilter _filter = PlatformFeeFilter.all;
  String _datePreset = '7';
  int _offset = 0;

  DateTime get _today {
    final now = VietnamTime.toWallClock(DateTime.now());
    return DateTime(now.year, now.month, now.day);
  }

  @override
  void initState() {
    super.initState();
    final today = _today;
    _period = DateTimeRange(
      start: DateTime(today.year, today.month, today.day - 6),
      end: today,
    );
    _report = _load();
  }

  Future<PlatformFeeReport> _load() => widget.load(
    start: _period.start,
    end: _period.end,
    filter: _filter,
    offset: _offset,
  );

  void _refresh() => setState(() {
    _report = _load();
  });

  Future<void> _selectPeriod(String preset) async {
    final today = _today;
    final range = switch (preset) {
      'custom' => await showDateRangePicker(
        context: context,
        initialDateRange: _period,
        firstDate: DateTime(2020),
        lastDate: today,
        currentDate: today,
        helpText: PlatformFeeStrings.period,
      ),
      _ => DateTimeRange(
        start: DateTime(
          today.year,
          today.month,
          today.day -
              (preset == 'today'
                  ? 0
                  : preset == '7'
                  ? 6
                  : 29),
        ),
        end: today,
      ),
    };
    if (range == null ||
        !mounted ||
        (_datePreset == preset && _period == range)) {
      return;
    }
    setState(() {
      _datePreset = preset;
      _period = range;
      _offset = 0;
      _report = _load();
    });
  }

  void _selectFilter(PlatformFeeFilter filter) => setState(() {
    _filter = filter;
    _offset = 0;
    _report = _load();
  });

  void _changePage(int offset) => setState(() {
    _offset = offset;
    _report = _load();
  });

  @override
  Widget build(BuildContext context) {
    String formatDate(DateTime date) =>
        '${date.day}/${date.month}/${date.year}';
    final start = formatDate(_period.start);
    final end = formatDate(_period.end);
    return FutureBuilder<PlatformFeeReport>(
      future: _report,
      builder: (context, snapshot) {
        final loading = snapshot.connectionState != ConnectionState.done;
        final report = snapshot.data;
        return ListView(
          padding: const EdgeInsets.all(16),
          children: [
            AdminTransactionHeading(
              title: PlatformFeeStrings.report,
              amount: report == null
                  ? null
                  : TransactionUi.money(report.netFee),
              countLabel: report == null
                  ? null
                  : '${report.filteredCount} ${PlatformFeeStrings.entries}',
              onRefresh: loading ? null : _refresh,
            ),
            const SizedBox(height: 12),
            if (report != null && !snapshot.hasError) ...[
              AdminPlatformFeeOverview(
                report: report,
                filter: _filter,
                onSelect: _selectFilter,
              ),
              const SizedBox(height: 12),
            ],
            AdminTransactionFilterPanel(
              child: Wrap(
                spacing: 8,
                runSpacing: 8,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  TransactionHudMenu<PlatformFeeFilter>(
                    tooltip: PlatformFeeStrings.feeFilter,
                    icon: Icons.tune_rounded,
                    value: _filter,
                    choices: const {
                      PlatformFeeFilter.all: PlatformFeeStrings.all,
                      PlatformFeeFilter.customer: PlatformFeeStrings.customer,
                      PlatformFeeFilter.driver: PlatformFeeStrings.driver,
                      PlatformFeeFilter.refund: PlatformFeeStrings.refunds,
                      PlatformFeeFilter.outstanding:
                          PlatformFeeStrings.outstanding,
                    },
                    onSelected: _selectFilter,
                  ),
                  TransactionHudMenu<String>(
                    tooltip: PlatformFeeStrings.period,
                    icon: Icons.date_range_outlined,
                    value: _datePreset,
                    choices: const {
                      'today': TransactionStrings.today,
                      '7': TransactionStrings.sevenDays,
                      '30': TransactionStrings.thirtyDays,
                      'custom': TransactionStrings.customDates,
                    },
                    onSelected: _selectPeriod,
                  ),
                  Tooltip(
                    message: PlatformFeeStrings.coverage,
                    child: Text(
                      start == end ? start : '$start – $end',
                      style: AppTextStyles.mono.copyWith(
                        color: ReviewHudColors.textSecondary,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            if (loading)
              const LinearProgressIndicator()
            else if (snapshot.hasError)
              ReviewHudPanel(
                padding: const EdgeInsets.all(16),
                child: Text(
                  PlatformFeeStrings.error,
                  style: TextStyle(color: ReviewHudColors.red),
                ),
              )
            else if (report != null)
              PlatformFeeReportEntries(
                report: report,
                offset: _offset,
                onChangePage: _changePage,
              ),
          ],
        );
      },
    );
  }
}
