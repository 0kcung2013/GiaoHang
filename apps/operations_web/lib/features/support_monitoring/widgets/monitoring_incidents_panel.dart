import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

import '../../support/constants/support_monitoring_strings.dart';
import '../../support/constants/support_ticket_strings.dart';
import '../../support/data/support_ticket_repository.dart';
import '../../support/dialogs/support_ticket_detail_dialog.dart';
import '../../support/models/support_ticket.dart';
import '../../support/widgets/support_work_theme.dart';
import '../models/monitoring_order_case.dart';
import 'custody_case_cockpit.dart';
import 'monitoring_channel_switcher.dart';
import 'monitoring_hud_header.dart';
import 'monitoring_order_timeline_card.dart';

/// Chế độ "Cần xử lý" theo Style A (High-Contrast Light Ops):
/// Gộp toàn bộ cảnh báo/hội thoại cùng đơn thành 1 hồ sơ đơn hàng (MonitoringOrderCase).
class MonitoringIncidentsPanel extends StatefulWidget {
  const MonitoringIncidentsPanel({
    required this.orderCases,
    required this.interventionFilter,
    required this.query,
    required this.searchController,
    required this.selectedCaseId,
    required this.selectedTicketId,
    required this.currentUserId,
    required this.isAdmin,
    required this.loading,
    required this.refreshing,
    required this.error,
    required this.repository,
    required this.onInterventionFilterChanged,
    required this.onQueryChanged,
    required this.onSelectCase,
    required this.onRefresh,
    required this.onTicketChanged,
    this.onOpenJourneyReplay,
    this.onSelectLinkedTicket,
    super.key,
  });

  final List<MonitoringOrderCase> orderCases;
  final MonitoringInterventionFilter interventionFilter;
  final String query;
  final TextEditingController searchController;
  final String? selectedCaseId;
  final String? selectedTicketId;
  final String currentUserId;
  final bool isAdmin;
  final bool loading;
  final bool refreshing;
  final String? error;
  final SupportTicketRepository? repository;
  final ValueChanged<MonitoringInterventionFilter> onInterventionFilterChanged;
  final ValueChanged<String> onQueryChanged;
  final void Function(MonitoringOrderCase? orderCase, {String? ticketId})
  onSelectCase;
  final VoidCallback onRefresh;
  final VoidCallback onTicketChanged;
  final ValueChanged<String>? onOpenJourneyReplay;
  final ValueChanged<String>? onSelectLinkedTicket;

  @override
  State<MonitoringIncidentsPanel> createState() =>
      _MonitoringIncidentsPanelState();
}

class _MonitoringIncidentsPanelState extends State<MonitoringIncidentsPanel> {
  static const _filters = [
    MonitoringInterventionFilter.all,
    MonitoringInterventionFilter.mine,
    MonitoringInterventionFilter.finished,
  ];

  String _filterLabel(MonitoringInterventionFilter filter) => switch (filter) {
    MonitoringInterventionFilter.all => 'Tất cả',
    MonitoringInterventionFilter.mine => 'Của tôi',
    MonitoringInterventionFilter.finished => 'Đã xong',
  };

  int _countForFilter(MonitoringInterventionFilter filter) => widget.orderCases
      .where((c) => c.matchesInterventionFilter(filter, widget.currentUserId))
      .length;

  List<MonitoringOrderCase> get _filteredCases => widget.orderCases
      .where(
        (orderCase) =>
            orderCase.matchesInterventionFilter(
              widget.interventionFilter,
              widget.currentUserId,
            ) &&
            orderCase.matchesQuery(widget.query),
      )
      .toList();

  MonitoringOrderCase? get _selectedCase {
    final id = widget.selectedCaseId;
    if (id == null) return null;
    for (final orderCase in widget.orderCases) {
      if (orderCase.id == id) return orderCase;
    }
    return null;
  }

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      final scale = MediaQuery.textScalerOf(context).scale(14) / 14;
      final splitListAndDetail = constraints.maxWidth >= 1060 * scale;
      final selectedCase = _selectedCase;
      final items = _filteredCases;

      final detailWidget = _buildDetailPane(selectedCase);

      if (!splitListAndDetail && selectedCase != null) {
        return Padding(
          padding: const EdgeInsets.all(10),
          child: Column(
            key: const ValueKey('monitoring-compact-detail'),
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              SupportWorkPanel(
                showCorners: false,
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 6,
                    vertical: 2,
                  ),
                  child: Align(
                    alignment: Alignment.centerLeft,
                    child: TextButton.icon(
                      key: const Key('monitoring-incident-back'),
                      onPressed: () => widget.onSelectCase(null),
                      icon: const Icon(
                        CupertinoIcons.chevron_left,
                        size: 15,
                        color: SupportWorkColors.cyan,
                      ),
                      label: Text(
                        'Về danh sách đơn giám sát',
                        style: SupportWorkText.sans(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: SupportWorkColors.cyan,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 8),
              Expanded(child: detailWidget),
            ],
          ),
        );
      }

      final queuePanel = SupportWorkPanel(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _buildToolbar(),
            if (widget.refreshing)
              const LinearProgressIndicator(
                minHeight: 2,
                color: SupportWorkColors.cyan,
                backgroundColor: Colors.transparent,
              ),
            Expanded(child: _buildListBody(items, selectedCase)),
          ],
        ),
      );

      return Padding(
        padding: const EdgeInsets.all(10),
        child: splitListAndDetail
            ? Row(
                key: const ValueKey('monitoring-incidents-split'),
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  SizedBox(width: 308, child: queuePanel),
                  const SizedBox(width: 10),
                  Expanded(child: detailWidget),
                ],
              )
            : queuePanel,
      );
    },
  );

  Widget _buildDetailPane(MonitoringOrderCase? selectedCase) {
    if (selectedCase == null || widget.repository == null) {
      return const SupportWorkPanel(
        child: SupportWorkEmptyDetail(
          title: 'Chọn đơn hàng giám sát để liên hệ & xử lý',
          subtitle:
              'Xem dòng sự kiện gộp của đơn, liên hệ nhanh Tài xế/Khách hàng, bản đồ GPS cuối và chuyển kênh hội thoại ngay tại chỗ.',
        ),
      );
    }

    final activeTicket =
        selectedCase.ticketById(widget.selectedTicketId) ??
        selectedCase.primaryTicket;

    final extraBadges = <Widget>[
      if (selectedCase.distinctEventCount > 1)
        SupportWorkTag(
          label: '${selectedCase.distinctEventCount} sự kiện',
          foreground: selectedCase.needsIntervention
              ? SupportWorkColors.error
              : SupportWorkColors.textSecondary,
          background: selectedCase.needsIntervention
              ? SupportWorkColors.errorSoft
              : SupportWorkColors.panelElevated,
          border: selectedCase.needsIntervention
              ? SupportWorkColors.errorBorder
              : SupportWorkColors.border,
          mono: true,
        ),
      if (selectedCase.tickets.length > 1)
        SupportWorkTag(
          label: '${selectedCase.tickets.length} kênh',
          foreground: SupportWorkColors.textSecondary,
          background: SupportWorkColors.panelElevated,
          border: SupportWorkColors.border,
          mono: true,
        ),
    ];

    return SupportWorkPanel(
      child: SupportTicketDetailDialog(
        key: GlobalObjectKey(activeTicket),
        ticket: activeTicket,
        currentUserId: widget.currentUserId,
        isAdmin: widget.isAdmin,
        repository: widget.repository!,
        embedded: true,
        workQueue: true,
        defaultShowContext: true,
        desktopSplitBreakpoint: 760.0,
        titleOverride: selectedCase.primaryEvent.title,
        headerExtraBadges: extraBadges,
        monitoringTimeline: _buildCaseTools(selectedCase, activeTicket),
        channelSwitcher: MonitoringChannelSwitcher(
          orderCase: selectedCase,
          activeTicketId: activeTicket.id,
          onSelectTicket: (ticket) =>
              widget.onSelectCase(selectedCase, ticketId: ticket.id),
        ),
        onOpenJourneyReplay: widget.onOpenJourneyReplay,
        onSelectLinkedTicket: widget.onSelectLinkedTicket,
        onChanged: widget.onTicketChanged,
        onClose: () => widget.onSelectCase(null),
      ),
    );
  }

  Widget _buildCaseTools(
    MonitoringOrderCase selectedCase,
    SupportTicket activeTicket,
  ) {
    final timeline = MonitoringOrderTimelineCard(
      orderCase: selectedCase,
      activeTicketId: activeTicket.id,
      onSelectTicket: (ticketId) =>
          widget.onSelectCase(selectedCase, ticketId: ticketId),
    );
    final repository = widget.repository;
    if (repository is! SupportTicketConversationRepository ||
        !CustodyCaseCockpit.appliesTo(selectedCase)) {
      return timeline;
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 12,
      children: [
        CustodyCaseCockpit(
          orderCase: selectedCase,
          repository: repository as SupportTicketConversationRepository,
          currentUserId: widget.currentUserId,
          onSelectTicket: (ticketId) =>
              widget.onSelectCase(selectedCase, ticketId: ticketId),
          onChanged: widget.onTicketChanged,
        ),
        timeline,
      ],
    );
  }

  Widget _buildToolbar() => Container(
    padding: const EdgeInsets.all(12),
    decoration: const BoxDecoration(
      color: SupportWorkColors.panel,
      border: Border(bottom: BorderSide(color: SupportWorkColors.border)),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        TextField(
          key: const Key('monitoring-incident-search'),
          controller: widget.searchController,
          onChanged: widget.onQueryChanged,
          style: SupportWorkText.sans(
            fontSize: 13,
            color: SupportWorkColors.text,
          ),
          decoration: InputDecoration(
            isDense: true,
            hintText: 'Tìm mã đơn, tài xế, khách hàng...',
            hintStyle: SupportWorkText.sans(
              fontSize: 12.5,
              color: SupportWorkColors.textMuted,
            ),
            prefixIcon: const Icon(
              CupertinoIcons.search,
              size: 15,
              color: SupportWorkColors.textSecondary,
            ),
            prefixIconConstraints: const BoxConstraints(
              minWidth: 34,
              minHeight: 36,
            ),
            suffixIcon: widget.searchController.text.isEmpty
                ? null
                : IconButton(
                    tooltip: SupportTicketStrings.clearSearch,
                    onPressed: () {
                      widget.searchController.clear();
                      widget.onQueryChanged('');
                    },
                    visualDensity: VisualDensity.compact,
                    icon: const Icon(
                      CupertinoIcons.xmark_circle_fill,
                      size: 14.5,
                      color: SupportWorkColors.textSecondary,
                    ),
                  ),
            filled: true,
            fillColor: SupportWorkColors.bgPage,
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 10,
              vertical: 9,
            ),
            border: const OutlineInputBorder(
              borderRadius: SupportWorkRadius.controlBorder,
              borderSide: BorderSide(color: SupportWorkColors.borderStrong),
            ),
            enabledBorder: const OutlineInputBorder(
              borderRadius: SupportWorkRadius.controlBorder,
              borderSide: BorderSide(color: SupportWorkColors.borderStrong),
            ),
            focusedBorder: const OutlineInputBorder(
              borderRadius: SupportWorkRadius.controlBorder,
              borderSide: BorderSide(color: SupportWorkColors.cyan, width: 1.5),
            ),
          ),
        ),
        const SizedBox(height: 10),
        Wrap(
          spacing: 6,
          runSpacing: 6,
          children: [
            for (final filter in _filters)
              _FilterChipPill(
                key: ValueKey('monitoring-filter-${filter.name}'),
                label: _filterLabel(filter),
                count: _countForFilter(filter),
                selected: widget.interventionFilter == filter,
                urgent: filter == MonitoringInterventionFilter.all,
                onTap: () => widget.onInterventionFilterChanged(filter),
              ),
          ],
        ),
      ],
    ),
  );

  Widget _buildListBody(
    List<MonitoringOrderCase> items,
    MonitoringOrderCase? selectedCase,
  ) {
    if (widget.loading && widget.orderCases.isEmpty) {
      return const MonitoringSkeletonList();
    }
    if (widget.error != null && widget.orderCases.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: SupportWorkColors.errorSoft,
              borderRadius: SupportWorkRadius.controlBorder,
              border: Border.all(color: SupportWorkColors.errorBorder),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(
                  CupertinoIcons.exclamationmark_triangle,
                  size: 22,
                  color: SupportWorkColors.error,
                ),
                const SizedBox(height: 8),
                Text(
                  widget.error!,
                  textAlign: TextAlign.center,
                  style: SupportWorkText.sans(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: SupportWorkColors.error,
                  ),
                ),
                const SizedBox(height: 10),
                OutlinedButton.icon(
                  onPressed: widget.onRefresh,
                  style: OutlinedButton.styleFrom(
                    foregroundColor: SupportWorkColors.error,
                    side: const BorderSide(
                      color: SupportWorkColors.errorBorder,
                    ),
                  ),
                  icon: const Icon(
                    CupertinoIcons.arrow_2_circlepath,
                    size: 14,
                    color: SupportWorkColors.error,
                  ),
                  label: const Text(SupportTicketStrings.retry),
                ),
              ],
            ),
          ),
        ),
      );
    }
    if (items.isEmpty) {
      final positiveEmpty =
          widget.interventionFilter == MonitoringInterventionFilter.all &&
          widget.query.trim().isEmpty;
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 44,
                height: 44,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: positiveEmpty
                      ? SupportWorkColors.successSoft
                      : SupportWorkColors.cyanSoft,
                  borderRadius: SupportWorkRadius.controlBorder,
                  border: Border.all(
                    color: positiveEmpty
                        ? SupportWorkColors.successBorder
                        : SupportWorkColors.cyanBorder,
                  ),
                ),
                child: Icon(
                  positiveEmpty
                      ? CupertinoIcons.checkmark_shield
                      : CupertinoIcons.tray,
                  size: 20,
                  color: positiveEmpty
                      ? SupportWorkColors.success
                      : SupportWorkColors.cyan,
                ),
              ),
              const SizedBox(height: 10),
              Text(
                widget.query.trim().isNotEmpty
                    ? SupportTicketStrings.noResults
                    : positiveEmpty
                    ? SupportMonitoringStrings.empty
                    : SupportTicketStrings.queueEmpty,
                textAlign: TextAlign.center,
                style: SupportWorkText.sans(
                  fontSize: 13.5,
                  fontWeight: FontWeight.w700,
                  color: positiveEmpty
                      ? SupportWorkColors.success
                      : SupportWorkColors.text,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                widget.query.trim().isNotEmpty
                    ? SupportTicketStrings.noResultsHint
                    : positiveEmpty
                    ? SupportMonitoringStrings.emptyHint
                    : SupportMonitoringStrings.logHint,
                textAlign: TextAlign.center,
                style: SupportWorkText.sans(
                  fontSize: 12,
                  color: SupportWorkColors.textSecondary,
                  height: 1.45,
                ),
              ),
            ],
          ),
        ),
      );
    }

    return ListView.builder(
      key: const PageStorageKey('monitoring-incidents-list'),
      padding: const EdgeInsets.symmetric(vertical: 6),
      itemCount: items.length,
      itemBuilder: (_, index) {
        final orderCase = items[index];
        return _MonitoringOrderCaseRow(
          orderCase: orderCase,
          selected: selectedCase?.id == orderCase.id,
          onTap: () => widget.onSelectCase(orderCase),
        );
      },
    );
  }
}

class _FilterChipPill extends StatelessWidget {
  const _FilterChipPill({
    required this.label,
    required this.count,
    required this.selected,
    required this.urgent,
    required this.onTap,
    super.key,
  });

  final String label;
  final int count;
  final bool selected;
  final bool urgent;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final showUrgent = urgent && count > 0;
    final fg = selected
        ? SupportWorkColors.cyan
        : showUrgent
        ? SupportWorkColors.error
        : SupportWorkColors.textSecondary;
    final bg = selected
        ? SupportWorkColors.cyanSoft
        : showUrgent
        ? SupportWorkColors.errorSoft
        : Colors.transparent;
    final border = selected
        ? SupportWorkColors.cyanBorder
        : showUrgent
        ? SupportWorkColors.errorBorder
        : SupportWorkColors.border;

    return Semantics(
      button: true,
      selected: selected,
      child: Material(
        color: bg,
        borderRadius: SupportWorkRadius.pillBorder,
        child: InkWell(
          onTap: onTap,
          borderRadius: SupportWorkRadius.pillBorder,
          hoverColor: SupportWorkColors.panelElevated,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
            decoration: BoxDecoration(
              borderRadius: SupportWorkRadius.pillBorder,
              border: Border.all(color: border),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  label,
                  style: SupportWorkText.sans(
                    fontSize: 12,
                    fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                    color: fg,
                  ),
                ),
                const SizedBox(width: 5),
                Text(
                  '$count',
                  style: SupportWorkText.mono(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: showUrgent && !selected
                        ? SupportWorkColors.error
                        : selected
                        ? SupportWorkColors.cyan
                        : SupportWorkColors.textMuted,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _MonitoringOrderCaseRow extends StatelessWidget {
  const _MonitoringOrderCaseRow({
    required this.orderCase,
    required this.selected,
    required this.onTap,
  });

  final MonitoringOrderCase orderCase;
  final bool selected;
  final VoidCallback onTap;

  ({String label, Color fg, Color bg, Color border, Color bar}) _visualStyle() {
    if (orderCase.needsIntervention) {
      if (orderCase.hasWaitingChannel && !orderCase.primaryEvent.isUrgentKind) {
        return (
          label: 'Chờ phản hồi',
          fg: SupportWorkColors.warning,
          bg: SupportWorkColors.warningSoft,
          border: SupportWorkColors.warningBorder,
          bar: SupportWorkColors.warning,
        );
      }
      return (
        label: orderCase.primaryEvent.shortBadgeLabel,
        fg: SupportWorkColors.error,
        bg: SupportWorkColors.errorSoft,
        border: SupportWorkColors.errorBorder,
        bar: SupportWorkColors.error,
      );
    }
    if (orderCase.isAutomaticOnly) {
      return (
        label: orderCase.primaryEvent.shortBadgeLabel,
        fg: SupportWorkColors.cyan,
        bg: SupportWorkColors.cyanSoft,
        border: SupportWorkColors.cyanBorder,
        bar: selected ? SupportWorkColors.cyan : Colors.transparent,
      );
    }
    return (
      label: 'Đã xong',
      fg: SupportWorkColors.success,
      bg: SupportWorkColors.successSoft,
      border: SupportWorkColors.successBorder,
      bar: selected ? SupportWorkColors.cyan : Colors.transparent,
    );
  }

  String _elapsedLabel() {
    final anchor = orderCase.needsIntervention
        ? orderCase.urgentSince
        : orderCase.latestUpdatedAt;
    final diff = DateTime.now().toUtc().difference(anchor.toUtc());
    if (diff.isNegative || diff.inMinutes < 1) return '<1p';
    if (diff.inMinutes < 60) return '${diff.inMinutes}p';
    if (diff.inHours < 24) return '${diff.inHours}g';
    return '${diff.inDays}n';
  }

  @override
  Widget build(BuildContext context) {
    final style = _visualStyle();
    final urgent = orderCase.needsIntervention;
    final extraEvents = orderCase.distinctEventCount - 1;
    final participants = [
      if (orderCase.driverSummary != null) 'TX: ${orderCase.driverSummary}',
      if (orderCase.customerSummary != null) 'KH: ${orderCase.customerSummary}',
    ];

    return Semantics(
      selected: selected,
      button: true,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(8, 3, 8, 3),
        child: Material(
          color: selected
              ? SupportWorkColors.selectedRow
              : SupportWorkColors.panel,
          borderRadius: SupportWorkRadius.controlBorder,
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            key: ValueKey('monitoring-order-${orderCase.id}'),
            onTap: onTap,
            hoverColor: SupportWorkColors.panelElevated,
            focusColor: SupportWorkColors.cyanSoft,
            child: Container(
              decoration: BoxDecoration(
                borderRadius: SupportWorkRadius.controlBorder,
                border: Border.all(
                  color: selected
                      ? SupportWorkColors.cyan
                      : urgent
                      ? SupportWorkColors.errorBorder
                      : SupportWorkColors.border,
                  width: selected ? 1.4 : 1,
                ),
              ),
              child: IntrinsicHeight(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    AnimatedContainer(
                      duration: supportWorkMotion(context, 120),
                      width: 4,
                      color: urgent
                          ? style.bar
                          : selected
                          ? SupportWorkColors.cyan
                          : Colors.transparent,
                    ),
                    Expanded(
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(10, 9, 10, 9),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Expanded(
                                  child: Text(
                                    orderCase.primaryEvent.title,
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                    style: SupportWorkText.sans(
                                      fontSize: 13,
                                      fontWeight: FontWeight.w700,
                                      color: SupportWorkColors.text,
                                      height: 1.3,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 6),
                                Container(
                                  padding: EdgeInsets.symmetric(
                                    horizontal: urgent ? 7 : 5,
                                    vertical: urgent ? 2.5 : 1.5,
                                  ),
                                  decoration: BoxDecoration(
                                    color: urgent
                                        ? SupportWorkColors.error
                                        : SupportWorkColors.panelElevated,
                                    borderRadius: SupportWorkRadius.pillBorder,
                                  ),
                                  child: Text(
                                    _elapsedLabel(),
                                    style: SupportWorkText.mono(
                                      fontSize: 10.5,
                                      fontWeight: FontWeight.w700,
                                      color: urgent
                                          ? Colors.white
                                          : SupportWorkColors.textMuted,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 6),
                            Wrap(
                              spacing: 5,
                              runSpacing: 4,
                              crossAxisAlignment: WrapCrossAlignment.center,
                              children: [
                                Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    const Icon(
                                      CupertinoIcons.cube_box,
                                      size: 12,
                                      color: SupportWorkColors.cyan,
                                    ),
                                    const SizedBox(width: 4),
                                    Text(
                                      orderCase.orderLabel,
                                      style: SupportWorkText.mono(
                                        fontSize: 11.5,
                                        fontWeight: FontWeight.w700,
                                        color: SupportWorkColors.text,
                                      ),
                                    ),
                                  ],
                                ),
                                SupportWorkTag(
                                  label: style.label,
                                  foreground: style.fg,
                                  background: style.bg,
                                  border: style.border,
                                ),
                                if (extraEvents > 0)
                                  SupportWorkTag(
                                    label: '+$extraEvents sự kiện',
                                    foreground: SupportWorkColors.textSecondary,
                                    background: SupportWorkColors.panelElevated,
                                    border: SupportWorkColors.border,
                                    mono: true,
                                  ),
                              ],
                            ),
                            if (participants.isNotEmpty) ...[
                              const SizedBox(height: 5),
                              Text(
                                participants.join(' · '),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: SupportWorkText.sans(
                                  fontSize: 11.5,
                                  color: SupportWorkColors.textSecondary,
                                ),
                              ),
                            ],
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
      ),
    );
  }
}
