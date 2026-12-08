import 'package:flutter/material.dart';
import 'package:giaohang_design/giaohang_design.dart';
import 'package:giaohang_domain/giaohang_domain.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../business_report_strings.dart';
import '../data/business_report_repository.dart';
import '../export/business_report_export.dart';
import '../export/share_business_report.dart';
import 'report_period_toolbar.dart';
import 'report_surface.dart';
import 'business_report_content.dart';
import 'report_export_sheet.dart';

class BusinessReportPanel extends StatefulWidget {
  const BusinessReportPanel({
    super.key,
    required this.customerId,
    this.repository,
    this.today,
    this.staffView = false,
    this.portalLayout = false,
    this.showGuide = true,
    this.filterBuilder,
    this.initialPeriod,
    this.summaryBuilder,
    this.pickDateRange,
    this.controlColor,
  });
  final String customerId;
  final BusinessReportRepository? repository;
  final DateTime? today;
  final bool staffView, showGuide, portalLayout;
  final DateTimeRange? initialPeriod;
  final Color? controlColor;
  final Future<DateTimeRange?> Function(
    BuildContext, {
    required DateTimeRange range,
    required DateTime firstDate,
    required DateTime lastDate,
    required DateTime currentDate,
  })?
  pickDateRange;
  final Widget Function(
    BuildContext,
    BusinessReport,
    ValueChanged<BusinessReport?>,
  )?
  filterBuilder;
  final Widget Function(BuildContext, BusinessReport, BusinessReportRepository)?
  summaryBuilder;
  @override
  State<BusinessReportPanel> createState() => _BusinessReportPanelState();
}

class _BusinessReportPanelState extends State<BusinessReportPanel> {
  late final _repository =
      widget.repository ??
      SupabaseBusinessReportRepository(Supabase.instance.client);
  late final _today = widget.today ?? VietnamTime.now();
  late DateTime _start =
      widget.initialPeriod?.start ?? DateTime(_today.year, _today.month);
  late DateTime _end = widget.initialPeriod == null
      ? DateTime(_today.year, _today.month + 1)
      : DateTime(
          widget.initialPeriod!.end.year,
          widget.initialPeriod!.end.month,
          widget.initialPeriod!.end.day + 1,
        );
  BusinessReport? _report;
  BusinessReport? _filtered;
  BusinessReport? get _visibleReport => _filtered ?? _report;
  String? _error;
  bool _loading = true, _exporting = false;
  int _generation = 0;
  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void didUpdateWidget(covariant BusinessReportPanel oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.customerId != widget.customerId) _load();
  }

  Future<void> _load() async {
    final generation = ++_generation;
    setState(() {
      _loading = true;
      _error = null;
      _report = null;
      _filtered = null;
    });
    try {
      final report = await _repository.fetch(widget.customerId, _start, _end);
      if (mounted && generation == _generation)
        setState(() => _report = report);
    } catch (e) {
      if (mounted && generation == _generation)
        setState(
          () => _error = switch (e) {
            PostgrestException(message: 'BUSINESS_REPORT_TOO_LARGE') =>
              BusinessReportStrings.tooLarge,
            PostgrestException(code: 'PGRST202') =>
              BusinessReportStrings.unavailable,
            PostgrestException(code: '42501') =>
              BusinessReportStrings.forbidden,
            _ => BusinessReportStrings.error,
          },
        );
    } finally {
      if (mounted && generation == _generation)
        setState(() => _loading = false);
    }
  }

  Future<void> _pick() async {
    final range = DateTimeRange(
      start: _start,
      end: DateTime(_end.year, _end.month, _end.day - 1),
    );
    final firstDate = DateTime(2020);
    final lastDate = DateTime(_today.year + 1, 1, 1);
    final picker = widget.pickDateRange;
    final selected = await (picker == null
        ? showDateRangePicker(
            context: context,
            firstDate: firstDate,
            lastDate: lastDate,
            initialDateRange: range,
            helpText: BusinessReportStrings.period,
            cancelText: BusinessReportStrings.cancel,
            saveText: BusinessReportStrings.choose,
            builder: (context, child) => Theme(
              data: Theme.of(context).copyWith(
                colorScheme: Theme.of(
                  context,
                ).colorScheme.copyWith(primary: AppColors.accent),
              ),
              child: child!,
            ),
          )
        : picker(
            context,
            range: range,
            firstDate: firstDate,
            lastDate: lastDate,
            currentDate: _today,
          ));
    if (!mounted || selected == null) return;
    final end = DateTime(
      selected.end.year,
      selected.end.month,
      selected.end.day + 1,
    );
    if (businessReportBoundary(
          end,
        ).difference(businessReportBoundary(selected.start)).inDays >
        366) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text(BusinessReportStrings.maxRange)),
      );
      return;
    }
    _start = selected.start;
    _end = end;
    await _load();
  }

  void _shift(int delta) {
    _start = DateTime(_start.year, _start.month + delta);
    _end = DateTime(_start.year, _start.month + 1);
    _load();
  }

  Future<void> _chooseExport() async {
    final report = _visibleReport;
    if (report == null || _exporting || _loading) return;
    final format = await showReportExportSheet(
      context,
      report,
      controlColor: widget.controlColor,
    );
    // A refresh or account change while the sheet is open invalidates its snapshot.
    if (!mounted || format == null || !identical(report, _visibleReport))
      return;
    await _export(format, report);
  }

  Future<void> _export(
    BusinessReportFormat format,
    BusinessReport report,
  ) async {
    if (_exporting) return;
    final box = context.findRenderObject()! as RenderBox;
    final origin = box.localToGlobal(Offset.zero) & box.size;
    setState(() => _exporting = true);
    try {
      await shareBusinessReport(
        report,
        format,
        origin,
        portalLayout: widget.portalLayout,
      );
    } catch (_) {
      if (mounted)
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text(BusinessReportStrings.exportError)),
        );
    } finally {
      if (mounted) setState(() => _exporting = false);
    }
  }

  @override
  Widget build(BuildContext context) => RefreshIndicator(
    onRefresh: _exporting ? () async {} : _load,
    color: widget.controlColor ?? AppColors.accent,
    child: ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.all(AppSpacing.screenH),
      children: [
        ReportPeriodToolbar(
          start: _start,
          end: _end,
          loading: _loading,
          exporting: _exporting,
          onPick: _pick,
          onPrevious: _exporting || !_start.isAfter(DateTime(2020))
              ? null
              : () => _shift(-1),
          onNext:
              _exporting ||
                  !_start.isBefore(DateTime(_today.year, _today.month))
              ? null
              : () => _shift(1),
          onRefresh: _load,
          showGuide: widget.showGuide,
          controlColor: widget.controlColor,
        ),
        const SizedBox(height: AppSpacing.md),
        if (_loading)
          const LinearProgressIndicator(
            color: AppColors.accent,
            backgroundColor: AppColors.accentLight,
          )
        else if (_error != null)
          ReportSurface(
            child: Column(
              children: [
                const Icon(
                  Icons.cloud_off_rounded,
                  size: 32,
                  color: AppColors.textSecondary,
                ),
                const SizedBox(height: AppSpacing.lg),
                Text(
                  _error!,
                  textAlign: TextAlign.center,
                  style: AppTextStyles.bodyMedium,
                ),
                const SizedBox(height: AppSpacing.sm),
                TextButton(
                  onPressed: _load,
                  child: const Text(BusinessReportStrings.retry),
                ),
              ],
            ),
          )
        else if (_report case final report?) ...[
          if (widget.summaryBuilder case final summary?)
            Padding(
              padding: const EdgeInsets.only(bottom: AppSpacing.lg),
              child: summary(context, report, _repository),
            ),
          if (!widget.portalLayout && widget.filterBuilder != null)
            _buildFilters(context, report),
          BusinessReportContent(
            key: ValueKey(report.generatedAt),
            report: _visibleReport!,
            exporting: _exporting,
            onExport: _exporting ? null : _chooseExport,
            staffView: widget.staffView,
            portalLayout: widget.portalLayout,
            filters: widget.portalLayout && widget.filterBuilder != null
                ? _buildFilters(context, report)
                : null,
            filtered: _filtered != null,
            controlColor: widget.controlColor,
          ),
        ],
      ],
    ),
  );

  Widget _buildFilters(BuildContext context, BusinessReport report) => Padding(
    padding: const EdgeInsets.only(bottom: AppSpacing.lg),
    child: widget.filterBuilder!(context, report, (value) {
      if (identical(report, _report)) setState(() => _filtered = value);
    }),
  );
}
