import 'package:flutter/material.dart';
import 'package:giaohang_design/giaohang_design.dart';
import 'package:giaohang_domain/giaohang_domain.dart';

import '../../support_reviews/twin/review_hud_theme.dart';
import '../constants/platform_fee_strings.dart';
import '../constants/transaction_strings.dart';
import '../data/platform_fee_report_repository.dart';
import '../models/platform_fee_report.dart';
import '../utils/transaction_ui.dart';
import 'platform_fee_report_entries.dart';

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

  Future<void> _selectPeriod() async {
    final range = await showDateRangePicker(
      context: context,
      initialDateRange: _period,
      firstDate: DateTime(2020),
      lastDate: _today,
      currentDate: _today,
      helpText: PlatformFeeStrings.period,
    );
    if (range == null || !mounted) return;
    setState(() {
      _period = range;
      _offset = 0;
      _report = _load();
    });
  }

  void _selectFilter(PlatformFeeFilter filter) => setState(() {
    _filter = filter == _filter ? PlatformFeeFilter.all : filter;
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
            Text(
              PlatformFeeStrings.period,
              style: AppTextStyles.labelLarge.copyWith(
                color: ReviewHudColors.textSecondary,
              ),
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 4,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                OutlinedButton.icon(
                  onPressed: _selectPeriod,
                  icon: const Icon(Icons.calendar_today_outlined, size: 16),
                  label: Text(start == end ? start : '$start – $end'),
                ),
                IconButton(
                  tooltip: TransactionStrings.refresh,
                  onPressed: loading ? null : _refresh,
                  icon: const Icon(Icons.refresh_rounded),
                ),
              ],
            ),
            const SizedBox(height: 4),
            Text(
              PlatformFeeStrings.coverage,
              style: AppTextStyles.bodySmall.copyWith(
                color: ReviewHudColors.textSecondary,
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
            else if (report != null) ...[
              _FeeTotals(
                report: report,
                filter: _filter,
                onSelect: _selectFilter,
              ),
              const SizedBox(height: 16),
              PlatformFeeReportEntries(
                report: report,
                filter: _filter,
                offset: _offset,
                onChangePage: _changePage,
              ),
            ],
          ],
        );
      },
    );
  }
}

class _FeeTotals extends StatelessWidget {
  const _FeeTotals({
    required this.report,
    required this.filter,
    required this.onSelect,
  });

  final PlatformFeeReport report;
  final PlatformFeeFilter filter;
  final ValueChanged<PlatformFeeFilter> onSelect;

  @override
  Widget build(BuildContext context) {
    final totals = [
      (
        PlatformFeeFilter.all,
        PlatformFeeStrings.net,
        report.netFee,
        ReviewHudColors.emerald,
        PlatformFeeStrings.netHint,
      ),
      (
        PlatformFeeFilter.customer,
        PlatformFeeStrings.customer,
        report.customerFee,
        ReviewHudColors.cyan,
        null,
      ),
      (
        PlatformFeeFilter.driver,
        PlatformFeeStrings.driver,
        report.driverFee,
        ReviewHudColors.blue,
        null,
      ),
      (
        PlatformFeeFilter.refund,
        PlatformFeeStrings.refunds,
        report.refunds,
        ReviewHudColors.violet,
        null,
      ),
      (
        PlatformFeeFilter.outstanding,
        PlatformFeeStrings.outstanding,
        report.outstanding,
        ReviewHudColors.amber,
        PlatformFeeStrings.outstandingHint,
      ),
    ];
    return LayoutBuilder(
      builder: (context, constraints) {
        const gap = 8.0;
        final width = constraints.maxWidth;
        final minWidth = MediaQuery.textScalerOf(context).scale(170);
        final columns = ((width + gap) / (minWidth + gap)).floor().clamp(1, 5);
        return Wrap(
          spacing: gap,
          runSpacing: gap,
          children: [
            for (final (kind, label, value, color, hint) in totals)
              SizedBox(
                width: (width - gap * (columns - 1)) / columns,
                child: ReviewHudPanel(
                  cornerColor: filter == kind ? color : Colors.transparent,
                  child: Material(
                    type: MaterialType.transparency,
                    child: Semantics(
                      selected: filter == kind,
                      child: InkWell(
                        onTap: () => onSelect(kind),
                        child: Padding(
                          padding: const EdgeInsets.all(12),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Wrap(
                                spacing: 4,
                                crossAxisAlignment: WrapCrossAlignment.center,
                                children: [
                                  Text(
                                    label,
                                    style: AppTextStyles.labelMedium.copyWith(
                                      color: ReviewHudColors.textSecondary,
                                    ),
                                  ),
                                  if (hint != null)
                                    Tooltip(
                                      message: hint,
                                      child: const Icon(
                                        Icons.info_outline,
                                        size: 15,
                                      ),
                                    ),
                                ],
                              ),
                              const SizedBox(height: 6),
                              Text(
                                TransactionUi.money(value),
                                style: AppTextStyles.mono.copyWith(
                                  fontSize: 17,
                                  fontWeight: FontWeight.w700,
                                  color: color,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
          ],
        );
      },
    );
  }
}
