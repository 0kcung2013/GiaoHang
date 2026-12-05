import 'package:flutter/material.dart';
import 'package:giaohang_design/giaohang_design.dart';

import '../../support/widgets/support_work_filter_menu.dart';
import '../../support_reviews/twin/review_hud_theme.dart';
import '../constants/risk_report_strings.dart';
import '../models/risk_queue_scope.dart';
import '../models/risk_report.dart';
import '../utils/risk_report_ui.dart';

/// Bộ lọc nhanh trong hàng đợi Sự cố CSKH.
enum RiskWorkFilter {
  all('Tất cả'),
  overdue('Quá hạn SLA'),
  urgent('Khẩn cấp / Cao'),
  unassigned('Chưa nhận'),
  cargoPayment('Hàng hóa & COD'),
  contact('Liên hệ');

  const RiskWorkFilter(this.label);
  final String label;

  bool matches(RiskReport report, {DateTime? now}) {
    final current = (now ?? DateTime.now()).toUtc();
    return switch (this) {
      all => true,
      overdue => isRiskTriageOverdue(report, now: current),
      urgent =>
        report.severity == RiskSeverity.critical ||
            report.severity == RiskSeverity.high,
      unassigned => report.assignedTo == null && !report.status.isClosed,
      cargoPayment =>
        report.category == RiskCategory.cargoIssue ||
            report.category == RiskCategory.payment,
      contact => report.category == RiskCategory.contactIssue,
    };
  }
}

bool isRiskTriageOverdue(RiskReport report, {DateTime? now}) {
  if (report.status.isClosed || report.status != RiskStatus.open) return false;
  final due = report.triageDueAt;
  if (due == null) return false;
  final current = (now ?? DateTime.now()).toUtc();
  return due.toUtc().isBefore(current);
}

int _severityRank(RiskSeverity severity) => switch (severity) {
  RiskSeverity.critical => 4,
  RiskSeverity.high => 3,
  RiskSeverity.medium => 2,
  RiskSeverity.low => 1,
};

/// Ưu tiên: Quá hạn SLA -> Mức độ rủi ro -> Chưa nhận -> Mới cập nhật.
int compareRiskPriority(RiskReport left, RiskReport right, {DateTime? now}) {
  final current = (now ?? DateTime.now()).toUtc();
  if (left.status.isClosed != right.status.isClosed) {
    return left.status.isClosed ? 1 : -1;
  }
  final leftOverdue = isRiskTriageOverdue(left, now: current);
  final rightOverdue = isRiskTriageOverdue(right, now: current);
  if (leftOverdue != rightOverdue) return leftOverdue ? -1 : 1;

  final severityDiff = _severityRank(
    right.severity,
  ).compareTo(_severityRank(left.severity));
  if (severityDiff != 0) return severityDiff;

  final leftUnassigned = left.assignedTo == null;
  final rightUnassigned = right.assignedTo == null;
  if (leftUnassigned != rightUnassigned) return leftUnassigned ? -1 : 1;

  return right.updatedAt.compareTo(left.updatedAt);
}

Color riskSeverityHudColor(RiskSeverity severity) => switch (severity) {
  RiskSeverity.critical => ReviewHudColors.red,
  RiskSeverity.high => ReviewHudColors.amber,
  RiskSeverity.medium => ReviewHudColors.cyan,
  RiskSeverity.low => ReviewHudColors.textMuted,
};

({String label, Color tone, bool urgent}) riskWorkSlaBadge(
  RiskReport report, {
  DateTime? now,
}) {
  if (report.status.isClosed) {
    return (label: 'Đã kết thúc', tone: ReviewHudColors.emerald, urgent: false);
  }
  if (report.interventionState == RiskInterventionState.returnRequired) {
    return (label: 'Chờ hoàn hàng', tone: ReviewHudColors.amber, urgent: true);
  }
  if (report.interventionState == RiskInterventionState.handoffRequired) {
    return (label: 'Chờ bàn giao', tone: ReviewHudColors.amber, urgent: true);
  }
  final due = report.triageDueAt;
  if (report.status == RiskStatus.open && due != null) {
    final current = (now ?? DateTime.now()).toUtc();
    final diff = due.toUtc().difference(current);
    if (diff.isNegative) {
      return (
        label: 'Quá hạn ${_shortDuration(diff.abs())}',
        tone: ReviewHudColors.red,
        urgent: true,
      );
    }
    if (diff.inMinutes <= 15) {
      return (
        label: 'Còn ${diff.inMinutes < 1 ? '<1p' : '${diff.inMinutes}p'}',
        tone: ReviewHudColors.amber,
        urgent: true,
      );
    }
    return (
      label: 'Hạn ${_shortDuration(diff)}',
      tone: ReviewHudColors.cyan,
      urgent: false,
    );
  }
  return (
    label: RiskReportUi.statusLabel(report.status),
    tone: ReviewHudColors.cyan,
    urgent: false,
  );
}

String _shortDuration(Duration d) {
  if (d.inMinutes < 1) return '<1p';
  if (d.inMinutes < 60) return '${d.inMinutes}p';
  if (d.inHours < 24) return '${d.inHours}h';
  return '${d.inDays}d';
}

/// Tìm kiếm và lọc hàng đợi Sự cố.
class RiskWorkHudToolbar extends StatelessWidget {
  const RiskWorkHudToolbar({
    required this.searchController,
    required this.onSearchChanged,
    required this.scope,
    required this.onScopeChanged,
    required this.filter,
    required this.filterCounts,
    required this.onFilterChanged,
    required this.onRefresh,
    required this.onCreate,
    required this.sampleAction,
    super.key,
  });

  final TextEditingController searchController;
  final ValueChanged<String> onSearchChanged;
  final RiskQueueScope scope;
  final ValueChanged<RiskQueueScope> onScopeChanged;
  final RiskWorkFilter filter;
  final Map<RiskWorkFilter, int> filterCounts;
  final ValueChanged<RiskWorkFilter> onFilterChanged;
  final VoidCallback? onRefresh;
  final VoidCallback onCreate;
  final Widget? sampleAction;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(
      AppSpacing.md,
      AppSpacing.md,
      AppSpacing.md,
      AppSpacing.sm,
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Container(
              width: 6,
              height: 6,
              decoration: const BoxDecoration(
                color: ReviewHudColors.cyan,
                boxShadow: [
                  BoxShadow(color: ReviewHudColors.cyan, blurRadius: 8),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                'HÀNG ĐỢI SỰ CỐ',
                style: AppTextStyles.labelLarge.copyWith(
                  color: ReviewHudColors.text,
                  letterSpacing: 0.6,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            IconButton(
              onPressed: onRefresh,
              tooltip: 'Làm mới',
              visualDensity: VisualDensity.compact,
              icon: const Icon(
                Icons.refresh_rounded,
                size: 19,
                color: ReviewHudColors.textSecondary,
              ),
            ),
            IconButton(
              onPressed: onCreate,
              key: const Key('support-create-risk-button'),
              tooltip: 'Tạo báo cáo sự cố',
              visualDensity: VisualDensity.compact,
              icon: const Icon(
                Icons.add_circle_outline_rounded,
                size: 19,
                color: ReviewHudColors.cyan,
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        TextField(
          key: const Key('risk-search-field'),
          controller: searchController,
          onChanged: onSearchChanged,
          style: AppTextStyles.bodySmall.copyWith(color: ReviewHudColors.text),
          decoration: InputDecoration(
            isDense: true,
            hintText: RiskReportStrings.searchHint,
            hintStyle: AppTextStyles.bodySmall.copyWith(
              color: ReviewHudColors.textMuted,
            ),
            prefixIcon: const Icon(
              Icons.search_rounded,
              size: 18,
              color: ReviewHudColors.cyan,
            ),
            filled: true,
            fillColor: ReviewHudColors.surfaceSubtle,
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(5),
              borderSide: const BorderSide(color: ReviewHudColors.border),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(5),
              borderSide: const BorderSide(color: ReviewHudColors.border),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(5),
              borderSide: const BorderSide(color: ReviewHudColors.cyan),
            ),
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 10,
              vertical: 10,
            ),
          ),
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 6,
          runSpacing: 6,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            _RiskScopeMenu(value: scope, onSelected: onScopeChanged),
            SupportWorkFilterMenu<RiskWorkFilter>(
              items: RiskWorkFilter.values,
              selected: filter,
              onSelected: onFilterChanged,
              labelFor: (item) => item.label,
              counts: filterCounts,
            ),
            if (filter != RiskWorkFilter.all)
              Text(filter.label, style: AppTextStyles.labelSmall),
            ?sampleAction,
          ],
        ),
      ],
    ),
  );
}

/// Dòng sự cố trong hàng đợi Dark HUD (có SLA, mức độ, danh mục và người nhận).
class RiskWorkQueueRow extends StatelessWidget {
  const RiskWorkQueueRow({
    required this.report,
    required this.selected,
    required this.onOpen,
    super.key,
  });

  final RiskReport report;
  final bool selected;
  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context) {
    final sla = riskWorkSlaBadge(report);
    final sevColor = riskSeverityHudColor(report.severity);
    final reference = report.isSystemIncident
        ? 'Hệ thống'
        : report.order.trackingCode.isNotEmpty
        ? report.order.trackingCode
        : (report.reporterName ?? '');
    final unassigned = report.assignedTo == null && !report.status.isClosed;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      child: Material(
        color: selected
            ? const Color(0x2800E5FF)
            : sla.urgent
            ? sla.tone.withValues(alpha: 0.06)
            : ReviewHudColors.surfaceSubtle,
        borderRadius: BorderRadius.circular(5),
        child: InkWell(
          onTap: onOpen,
          borderRadius: BorderRadius.circular(5),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 9),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(5),
              border: Border.all(
                color: selected
                    ? ReviewHudColors.cyan
                    : sla.urgent
                    ? sla.tone.withValues(alpha: 0.45)
                    : ReviewHudColors.borderSubtle,
                width: selected ? 1.3 : 1,
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Text(
                        report.title,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: AppTextStyles.labelMedium.copyWith(
                          color: ReviewHudColors.text,
                          fontWeight: FontWeight.w700,
                          fontSize: 12.5,
                        ),
                      ),
                    ),
                    const SizedBox(width: 6),
                    _RowPill(label: sla.label, tone: sla.tone),
                  ],
                ),
                const SizedBox(height: 6),
                Wrap(
                  spacing: 6,
                  runSpacing: 4,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    if (reference.isNotEmpty)
                      Text(
                        reference,
                        style: AppTextStyles.mono.copyWith(
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                          color: ReviewHudColors.cyan,
                        ),
                      ),
                    _RowPill(
                      label: RiskReportUi.severityLabel(report.severity),
                      tone: sevColor,
                    ),
                    _RowPill(
                      label: RiskReportUi.categoryLabel(report.category),
                      tone: ReviewHudColors.violet,
                    ),
                    if (unassigned)
                      const _RowPill(
                        label: 'Chưa tiếp nhận',
                        tone: ReviewHudColors.amber,
                      ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _RiskScopeMenu extends StatelessWidget {
  const _RiskScopeMenu({required this.value, required this.onSelected});

  final RiskQueueScope value;
  final ValueChanged<RiskQueueScope> onSelected;

  static const _choices = <RiskQueueScope, String>{
    RiskQueueScope.active: 'Cần xử lý',
    RiskQueueScope.mine: 'Của tôi',
    RiskQueueScope.closed: 'Đã xong',
  };

  @override
  Widget build(BuildContext context) => PopupMenuButton<RiskQueueScope>(
    key: const Key('risk-queue-filter'),
    tooltip: 'Lọc sự cố',
    color: ReviewHudColors.surfaceStrong,
    onSelected: onSelected,
    itemBuilder: (_) => [
      for (final entry in _choices.entries)
        PopupMenuItem<RiskQueueScope>(
          key: Key('risk-queue-${entry.key.name}'),
          value: entry.key,
          child: Text(
            entry.value,
            style: AppTextStyles.labelMedium.copyWith(
              color: entry.key == value
                  ? ReviewHudColors.cyan
                  : ReviewHudColors.text,
            ),
          ),
        ),
    ],
    child: Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: const Color(0x1E00E5FF),
        borderRadius: BorderRadius.circular(5),
        border: Border.all(color: ReviewHudColors.borderStrong),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            _choices[value] ?? 'Cần xử lý',
            style: AppTextStyles.labelSmall.copyWith(
              color: ReviewHudColors.cyan,
              fontWeight: FontWeight.w700,
              letterSpacing: 0,
            ),
          ),
          const SizedBox(width: 4),
          const Icon(
            Icons.keyboard_arrow_down_rounded,
            size: 16,
            color: ReviewHudColors.cyan,
          ),
        ],
      ),
    ),
  );
}

class _RowPill extends StatelessWidget {
  const _RowPill({required this.label, required this.tone});

  final String label;
  final Color tone;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 2),
    decoration: BoxDecoration(
      color: tone.withValues(alpha: 0.16),
      borderRadius: BorderRadius.circular(3),
      border: Border.all(color: tone.withValues(alpha: 0.45)),
    ),
    child: Text(
      label,
      style: AppTextStyles.labelSmall.copyWith(
        fontSize: 10,
        fontWeight: FontWeight.w700,
        letterSpacing: 0,
        color: tone,
      ),
    ),
  );
}
