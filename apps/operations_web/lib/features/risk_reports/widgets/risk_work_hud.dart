import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

import '../../support/widgets/support_work_filter_menu.dart';
import '../../support/widgets/support_work_theme.dart';
import '../constants/risk_report_strings.dart';
import '../models/risk_queue_scope.dart';
import '../models/risk_report.dart';
import '../utils/risk_report_ui.dart';

/// Bộ lọc đầy đủ 9 danh mục sự cố theo `RiskCategory`.
enum RiskCategoryFilter {
  all(null),
  deliveryDelay(RiskCategory.deliveryDelay),
  suspiciousAddress(RiskCategory.suspiciousAddress),
  contactIssue(RiskCategory.contactIssue),
  cargoIssue(RiskCategory.cargoIssue),
  repeatedCancellation(RiskCategory.repeatedCancellation),
  payment(RiskCategory.payment),
  safety(RiskCategory.safety),
  system(RiskCategory.system),
  other(RiskCategory.other);

  const RiskCategoryFilter(this.category);
  final RiskCategory? category;

  String get label => category == null
      ? 'Tất cả'
      : RiskReportUi.categoryLabel(category!);

  IconData get icon => category == null
      ? CupertinoIcons.square_grid_2x2
      : RiskReportUi.categoryIcon(category!);

  String get assetPath => switch (this) {
    all => 'assets/support_tabs/tab_all.webp',
    deliveryDelay => 'assets/support_tabs/tab_risk_delay.webp',
    suspiciousAddress => 'assets/support_tabs/tab_risk_address.webp',
    contactIssue => 'assets/support_tabs/tab_risk_contact.webp',
    cargoIssue => 'assets/support_tabs/tab_risk_cargo.webp',
    repeatedCancellation => 'assets/support_tabs/tab_risk_cancel.webp',
    payment => 'assets/support_tabs/tab_risk_payment.webp',
    safety => 'assets/support_tabs/tab_risk_safety.webp',
    system => 'assets/support_tabs/tab_risk_system.webp',
    other => 'assets/support_tabs/tab_risk_other.webp',
  };

  bool matches(RiskReport report) =>
      category == null || report.category == category;
}

/// Bộ lọc ưu tiên & trạng thái trong hàng đợi Sự cố CSKH.
enum RiskWorkFilter {
  all('Tất cả'),
  overdue('Quá hạn SLA'),
  urgent('Khẩn cấp / Cao'),
  unassigned('Chưa nhận');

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
  RiskSeverity.critical => SupportWorkColors.error,
  RiskSeverity.high => SupportWorkColors.warning,
  RiskSeverity.medium => SupportWorkColors.cyan,
  RiskSeverity.low => SupportWorkColors.textSecondary,
};

({String label, Color tone, bool urgent}) riskWorkSlaBadge(
  RiskReport report, {
  DateTime? now,
}) {
  if (report.status.isClosed) {
    return (
      label: 'Đã kết thúc',
      tone: SupportWorkColors.success,
      urgent: false,
    );
  }
  if (report.interventionState == RiskInterventionState.returnRequired) {
    return (
      label: 'Chờ hoàn hàng',
      tone: SupportWorkColors.warning,
      urgent: true,
    );
  }
  if (report.interventionState == RiskInterventionState.handoffRequired) {
    return (
      label: 'Chờ bàn giao',
      tone: SupportWorkColors.warning,
      urgent: true,
    );
  }
  final due = report.triageDueAt;
  if (report.status == RiskStatus.open && due != null) {
    final current = (now ?? DateTime.now()).toUtc();
    final diff = due.toUtc().difference(current);
    if (diff.isNegative) {
      return (
        label: 'Quá hạn ${_shortDuration(diff.abs())}',
        tone: SupportWorkColors.error,
        urgent: true,
      );
    }
    if (diff.inMinutes <= 15) {
      return (
        label: 'Còn ${diff.inMinutes < 1 ? '<1p' : '${diff.inMinutes}p'}',
        tone: SupportWorkColors.warning,
        urgent: true,
      );
    }
    return (
      label: 'Hạn ${_shortDuration(diff)}',
      tone: SupportWorkColors.cyan,
      urgent: false,
    );
  }
  return (
    label: RiskReportUi.statusLabel(report.status),
    tone: SupportWorkColors.cyan,
    urgent: false,
  );
}

String _shortDuration(Duration d) {
  if (d.inMinutes < 1) return '<1p';
  if (d.inMinutes < 60) return '${d.inMinutes}p';
  if (d.inHours < 24) return '${d.inHours}h';
  return '${d.inDays}d';
}

/// Tìm kiếm và lọc hàng đợi Sự cố — đồng bộ giao diện Clean Dark Operations với Công việc.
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
    this.showHeader = true,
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
  final bool showHeader;

  @override
  Widget build(BuildContext context) => Container(
    decoration: const BoxDecoration(
      color: SupportWorkColors.panel,
      border: Border(bottom: BorderSide(color: SupportWorkColors.border)),
    ),
    padding: EdgeInsets.fromLTRB(14, showHeader ? 14 : 12, 14, 12),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (showHeader) ...[
          Row(
            children: [
              Expanded(
                child: Text(
                  'HÀNG ĐỢI SỰ CỐ',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: SupportWorkText.sans(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 0.5,
                    color: SupportWorkColors.text,
                  ),
                ),
              ),
              _RiskToolbarIconButton(
                tooltip: 'Làm mới',
                onPressed: onRefresh,
                icon: CupertinoIcons.arrow_2_circlepath,
              ),
              const SizedBox(width: 4),
              _RiskToolbarIconButton(
                buttonKey: const Key('support-create-risk-button'),
                tooltip: 'Tạo báo cáo sự cố',
                onPressed: onCreate,
                icon: CupertinoIcons.plus,
              ),
            ],
          ),
          const SizedBox(height: 12),
        ],
        TextField(
          key: const Key('risk-search-field'),
          controller: searchController,
          onChanged: onSearchChanged,
          style: SupportWorkText.sans(
            fontSize: 13.5,
            color: SupportWorkColors.text,
          ),
          decoration: InputDecoration(
            isDense: true,
            hintText: RiskReportStrings.searchHint,
            hintStyle: SupportWorkText.sans(
              fontSize: 13,
              color: SupportWorkColors.textMuted,
            ),
            prefixIcon: const Icon(
              CupertinoIcons.search,
              size: 15,
              color: SupportWorkColors.textMuted,
            ),
            prefixIconConstraints: const BoxConstraints(
              minWidth: 36,
              minHeight: 38,
            ),
            filled: true,
            fillColor: SupportWorkColors.bgPage,
            border: const OutlineInputBorder(
              borderRadius: SupportWorkRadius.controlBorder,
              borderSide: BorderSide(color: SupportWorkColors.border),
            ),
            enabledBorder: const OutlineInputBorder(
              borderRadius: SupportWorkRadius.controlBorder,
              borderSide: BorderSide(color: SupportWorkColors.border),
            ),
            focusedBorder: const OutlineInputBorder(
              borderRadius: SupportWorkRadius.controlBorder,
              borderSide: BorderSide(color: SupportWorkColors.cyan, width: 1.5),
            ),
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 10,
              vertical: 10,
            ),
          ),
        ),
        const SizedBox(height: 10),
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
              SupportWorkTag(
                label: filter.label,
                foreground: SupportWorkColors.cyan,
                background: SupportWorkColors.cyanSoft,
              ),
            ?sampleAction,
          ],
        ),
      ],
    ),
  );
}

/// Dòng sự cố phẳng, rõ cấp bậc thông tin, đồng bộ với SupportWorkRow.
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
    final isOrderRef =
        !report.isSystemIncident && report.order.trackingCode.isNotEmpty;
    final unassigned = report.assignedTo == null && !report.status.isClosed;
    final preview = report.description.trim().replaceAll(RegExp(r'\s+'), ' ');

    return Semantics(
      selected: selected,
      button: true,
      child: Material(
        color: selected ? SupportWorkColors.selectedRow : Colors.transparent,
        child: InkWell(
          onTap: onOpen,
          hoverColor: SupportWorkColors.panelElevated,
          focusColor: SupportWorkColors.cyanSoft,
          child: Container(
            width: double.infinity,
            decoration: const BoxDecoration(
              border: Border(
                bottom: BorderSide(color: SupportWorkColors.border),
              ),
            ),
            child: IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  AnimatedContainer(
                    duration: supportWorkMotion(context, 120),
                    width: 3,
                    color: selected
                        ? SupportWorkColors.cyan
                        : sla.urgent
                        ? sla.tone
                        : Colors.transparent,
                  ),
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(12, 12, 14, 12),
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
                                  style: SupportWorkText.sans(
                                    fontSize: 14,
                                    fontWeight: selected
                                        ? FontWeight.w700
                                        : FontWeight.w600,
                                    color: SupportWorkColors.text,
                                    height: 1.35,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 8),
                              SupportWorkTag(
                                label: sla.label,
                                foreground: sla.tone,
                                background: sla.tone.withValues(alpha: 0.14),
                              ),
                            ],
                          ),
                          if (preview.isNotEmpty) ...[
                            const SizedBox(height: 4),
                            Text(
                              preview,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: SupportWorkText.sans(
                                fontSize: 12.5,
                                color: SupportWorkColors.textSecondary,
                                height: 1.35,
                              ),
                            ),
                          ],
                          const SizedBox(height: 8),
                          Wrap(
                            spacing: 6,
                            runSpacing: 5,
                            crossAxisAlignment: WrapCrossAlignment.center,
                            children: [
                              if (reference.isNotEmpty)
                                Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Icon(
                                      isOrderRef
                                          ? CupertinoIcons.cube_box
                                          : CupertinoIcons.person,
                                      size: 13,
                                      color: SupportWorkColors.textMuted,
                                    ),
                                    const SizedBox(width: 4),
                                    Text(
                                      reference,
                                      style: isOrderRef
                                          ? SupportWorkText.mono(
                                              fontSize: 12,
                                              fontWeight: FontWeight.w500,
                                              color: SupportWorkColors
                                                  .textSecondary,
                                            )
                                          : SupportWorkText.sans(
                                              fontSize: 12,
                                              color: SupportWorkColors
                                                  .textSecondary,
                                            ),
                                    ),
                                  ],
                                ),
                              SupportWorkTag(
                                label: RiskReportUi.severityLabel(
                                  report.severity,
                                ),
                                foreground: sevColor,
                                background: sevColor.withValues(alpha: 0.14),
                              ),
                              SupportWorkTag(
                                label: RiskReportUi.categoryLabel(
                                  report.category,
                                ),
                                foreground: SupportWorkColors.textSecondary,
                                background: SupportWorkColors.neutralSoft,
                              ),
                              if (unassigned)
                                const SupportWorkTag(
                                  label: 'Chưa tiếp nhận',
                                  foreground: SupportWorkColors.warning,
                                  background: SupportWorkColors.warningSoft,
                                ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _RiskToolbarIconButton extends StatefulWidget {
  const _RiskToolbarIconButton({
    required this.tooltip,
    required this.onPressed,
    required this.icon,
    this.buttonKey,
  });

  final String tooltip;
  final VoidCallback? onPressed;
  final IconData icon;
  final Key? buttonKey;

  @override
  State<_RiskToolbarIconButton> createState() => _RiskToolbarIconButtonState();
}

class _RiskToolbarIconButtonState extends State<_RiskToolbarIconButton> {
  bool _hovered = false;
  bool _focused = false;

  @override
  Widget build(BuildContext context) {
    final enabled = widget.onPressed != null;
    final highlight = enabled && (_hovered || _focused);
    return Tooltip(
      message: widget.tooltip,
      child: Material(
        key: widget.buttonKey,
        color: highlight ? SupportWorkColors.panelElevated : Colors.transparent,
        borderRadius: SupportWorkRadius.controlBorder,
        child: InkWell(
          onTap: widget.onPressed,
          onHover: (value) => setState(() => _hovered = value),
          onFocusChange: (value) => setState(() => _focused = value),
          borderRadius: SupportWorkRadius.controlBorder,
          child: Container(
            width: 32,
            height: 32,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              borderRadius: SupportWorkRadius.controlBorder,
              border: _focused
                  ? Border.all(color: SupportWorkColors.cyan, width: 2)
                  : null,
            ),
            child: Icon(
              widget.icon,
              size: 16,
              color: !enabled
                  ? SupportWorkColors.textMuted
                  : highlight
                  ? SupportWorkColors.text
                  : SupportWorkColors.textSecondary,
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
    color: SupportWorkColors.panel,
    offset: const Offset(0, 36),
    onSelected: onSelected,
    itemBuilder: (_) => [
      for (final entry in _choices.entries)
        PopupMenuItem<RiskQueueScope>(
          key: Key('risk-queue-${entry.key.name}'),
          value: entry.key,
          height: 38,
          child: Row(
            children: [
              Expanded(
                child: Text(
                  entry.value,
                  style: SupportWorkText.sans(
                    fontSize: 13.5,
                    color: entry.key == value
                        ? SupportWorkColors.cyan
                        : SupportWorkColors.text,
                    fontWeight: entry.key == value
                        ? FontWeight.w700
                        : FontWeight.w500,
                  ),
                ),
              ),
              if (entry.key == value)
                const Icon(
                  CupertinoIcons.checkmark,
                  size: 14,
                  color: SupportWorkColors.cyan,
                ),
            ],
          ),
        ),
    ],
    child: Container(
      height: 34,
      padding: const EdgeInsets.symmetric(horizontal: 10),
      decoration: BoxDecoration(
        color: SupportWorkColors.panelElevated,
        borderRadius: SupportWorkRadius.controlBorder,
        border: Border.all(color: SupportWorkColors.border),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            _choices[value] ?? 'Cần xử lý',
            style: SupportWorkText.sans(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: SupportWorkColors.text,
            ),
          ),
          const SizedBox(width: 6),
          const Icon(
            CupertinoIcons.chevron_down,
            size: 12,
            color: SupportWorkColors.textMuted,
          ),
        ],
      ),
    ),
  );
}
