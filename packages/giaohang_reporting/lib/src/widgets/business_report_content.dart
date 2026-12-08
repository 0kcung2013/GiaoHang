import 'package:flutter/material.dart';
import 'package:giaohang_design/giaohang_design.dart';
import 'package:giaohang_domain/giaohang_domain.dart';
import '../business_report_strings.dart';
import '../utils/report_cash_flow.dart';
import '../utils/report_format.dart';
import 'report_detail_list.dart';
import 'report_cash_flow_details.dart';
import 'report_summary.dart';

class BusinessReportContent extends StatefulWidget {
  const BusinessReportContent({
    super.key,
    required this.report,
    required this.onExport,
    required this.exporting,
    this.staffView = false,
    this.filtered = false,
    this.portalLayout = false,
    this.filters,
    this.controlColor,
  });
  final BusinessReport report;
  final VoidCallback? onExport;
  final bool exporting, staffView, filtered, portalLayout;
  final Widget? filters;
  final Color? controlColor;

  @override
  State<BusinessReportContent> createState() => _BusinessReportContentState();
}

class _BusinessReportContentState extends State<BusinessReportContent> {
  int _tab = 0;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      if (widget.portalLayout) ...[
        _statementHeading(),
        const SizedBox(height: AppSpacing.md),
        ?widget.filters,
      ] else ...[
        ReportSummary(report: widget.report, staffView: widget.staffView),
        const SizedBox(height: AppSpacing.lg),
        LayoutBuilder(
          builder: (context, constraints) => Align(
            alignment: Alignment.centerRight,
            child: SizedBox(
              width: constraints.maxWidth >= 720 ? 240 : constraints.maxWidth,
              child: _exportButton(),
            ),
          ),
        ),
        const SizedBox(height: AppSpacing.xl2),
      ],
      Row(
        children: [
          for (final tab in [
            BusinessReportStrings.orders,
            BusinessReportStrings.movements,
          ].indexed)
            Expanded(
              child: Semantics(
                selected: _tab == tab.$1,
                child: TextButton(
                  onPressed: () => setState(() => _tab = tab.$1),
                  style: TextButton.styleFrom(
                    minimumSize: const Size(48, 48),
                    padding: const EdgeInsets.symmetric(
                      vertical: AppSpacing.md,
                      horizontal: AppSpacing.sm,
                    ),
                    foregroundColor: _tab == tab.$1
                        ? widget.controlColor ?? AppColors.primary
                        : AppColors.textSecondary,
                    backgroundColor: _tab == tab.$1
                        ? widget.controlColor?.withValues(alpha: .08)
                        : null,
                    shape: widget.controlColor == null
                        ? const RoundedRectangleBorder()
                        : const RoundedRectangleBorder(
                            borderRadius: AppRadius.sm,
                          ),
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        tab.$2,
                        style: AppTextStyles.labelMedium,
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: AppSpacing.md),
                      Container(
                        height: 2,
                        color: _tab == tab.$1
                            ? widget.controlColor ?? AppColors.accent
                            : AppColors.border,
                      ),
                    ],
                  ),
                ),
              ),
            ),
        ],
      ),
      const SizedBox(height: AppSpacing.sm),
      if (widget.portalLayout &&
          _tab == 1 &&
          widget.report.movements.isNotEmpty)
        ReportCashFlowDetails(
          cashFlow: ReportCashFlow(widget.report.movements),
        ),
      ReportDetailList(
        key: ValueKey(_tab),
        report: widget.report,
        movements: _tab == 1,
        staffView: widget.staffView,
        filtered: widget.filtered,
        portalLayout: widget.portalLayout,
      ),
      if (_tab == 1 || !widget.portalLayout) ...[
        const SizedBox(height: AppSpacing.md),
        Wrap(
          spacing: AppSpacing.lg,
          runSpacing: AppSpacing.xs,
          children: [
            if (_tab == 1 && widget.portalLayout)
              _subtotal(
                BusinessReportStrings.codCreditsShort,
                widget.report.walletCodCredits,
              ),
            if (_tab == 1 && !widget.portalLayout)
              _subtotal(
                BusinessReportStrings.refundShort,
                widget.report.walletRefunds,
              )
            else if (_tab != 1)
              _subtotal(
                BusinessReportStrings.recipientCharges,
                widget.report.recipientCharges,
              ),
          ],
        ),
      ] else if (widget.filtered && widget.report.orders.isNotEmpty) ...[
        const SizedBox(height: AppSpacing.md),
        Wrap(
          spacing: AppSpacing.lg,
          runSpacing: AppSpacing.xs,
          children: [
            Text(
              BusinessReportStrings.filteredTotals,
              style: AppTextStyles.labelMedium,
            ),
            _subtotal(
              BusinessReportStrings.shippingExpense,
              widget.report.senderCharges,
            ),
            _subtotal(
              BusinessReportStrings.collectedCod,
              widget.report.deliveredCod,
            ),
          ],
        ),
      ],
    ],
  );

  Widget _statementHeading() => LayoutBuilder(
    builder: (context, constraints) {
      final title = Semantics(
        header: true,
        child: Text(
          BusinessReportStrings.statementDetails,
          style: AppTextStyles.headingLarge.copyWith(
            color: AppColors.textPrimary,
          ),
        ),
      );
      if (constraints.maxWidth < 540 ||
          MediaQuery.textScalerOf(context).scale(1) > 1.3) {
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            title,
            const SizedBox(height: AppSpacing.sm),
            _exportButton(),
          ],
        );
      }
      return Row(
        children: [
          Expanded(child: title),
          const SizedBox(width: AppSpacing.md),
          SizedBox(width: 200, child: _exportButton()),
        ],
      );
    },
  );

  Widget _exportButton() => FilledButton.icon(
    onPressed: widget.onExport,
    style: FilledButton.styleFrom(
      foregroundColor: AppColors.textOnAccent,
      backgroundColor: widget.controlColor ?? AppColors.accent,
      minimumSize: const Size.fromHeight(52),
      padding: const EdgeInsets.all(AppSpacing.lg),
      shape: const RoundedRectangleBorder(borderRadius: AppRadius.md),
    ),
    icon: widget.exporting
        ? const SizedBox.square(
            dimension: 20,
            child: CircularProgressIndicator(
              strokeWidth: 2,
              color: AppColors.textOnAccent,
            ),
          )
        : const Icon(Icons.file_download_outlined, size: 22),
    label: Text(
      widget.exporting
          ? BusinessReportStrings.exporting
          : widget.filtered
          ? BusinessReportStrings.exportFiltered
          : BusinessReportStrings.export,
      style: AppTextStyles.labelLarge,
    ),
  );

  Widget _subtotal(String label, int amount) => Text(
    '$label: ${widget.portalLayout ? reportMoney(amount) : formatVnd(amount)}',
    style: AppTextStyles.bodySmall.copyWith(color: AppColors.textSecondary),
  );
}
