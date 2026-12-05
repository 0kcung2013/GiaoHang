import 'package:flutter/material.dart';
import 'package:giaohang_design/giaohang_design.dart';

import '../../admin/widgets/admin_isometric_reveal.dart';
import '../../admin/widgets/lookup_charts/admin_lookup_viz_kit.dart';
import '../../support_orders/utils/support_order_ui.dart';
import '../../support_reviews/twin/review_hud_theme.dart';
import '../constants/support_monitoring_strings.dart';
import '../constants/support_ticket_strings.dart';
import '../models/support_queue_scope.dart';
import '../models/support_ticket.dart';
import '../widgets/admin_incidents_selector.dart';
import '../widgets/support_ticket_states.dart';

/// Giao diện phân tích biểu đồ & bảng phân trang tối giản cho Admin Sự cố giao hàng.
class AdminMonitoringIncidentsView extends StatefulWidget {
  const AdminMonitoringIncidentsView({
    required this.allTickets,
    required this.filteredTickets,
    required this.scope,
    required this.currentUserId,
    required this.searchController,
    required this.loading,
    required this.refreshing,
    required this.hasLoaded,
    required this.error,
    required this.onSearchChanged,
    required this.onScopeChanged,
    required this.onRefresh,
    required this.onOpenTicket,
    super.key,
  });

  final List<SupportTicket> allTickets;
  final List<SupportTicket> filteredTickets;
  final SupportQueueScope scope;
  final String currentUserId;
  final TextEditingController searchController;
  final bool loading;
  final bool refreshing;
  final bool hasLoaded;
  final String? error;
  final ValueChanged<String> onSearchChanged;
  final ValueChanged<SupportQueueScope> onScopeChanged;
  final VoidCallback onRefresh;
  final ValueChanged<SupportTicket> onOpenTicket;

  @override
  State<AdminMonitoringIncidentsView> createState() =>
      _AdminMonitoringIncidentsViewState();
}

class _AdminMonitoringIncidentsViewState
    extends State<AdminMonitoringIncidentsView> {
  static const _pageSize = 15;
  int _page = 0;
  AdminIncidentFocus _focus = AdminIncidentFocus.all;

  @override
  void didUpdateWidget(covariant AdminMonitoringIncidentsView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.scope != widget.scope &&
        widget.scope != SupportQueueScope.active) {
      _focus = AdminIncidentFocus.all;
    }
    if (oldWidget.scope != widget.scope ||
        oldWidget.filteredTickets.length != widget.filteredTickets.length) {
      final visibleCount = _applyFocus(widget.filteredTickets).length;
      final maxPage = visibleCount == 0
          ? 0
          : (visibleCount - 1) ~/ _pageSize;
      if (_page > maxPage) _page = 0;
    }
  }

  List<SupportTicket> _applyFocus(List<SupportTicket> tickets) {
    if (widget.scope != SupportQueueScope.active) return tickets;
    return switch (_focus) {
      AdminIncidentFocus.all => tickets,
      AdminIncidentFocus.overdue =>
        tickets.where((t) => t.responseOverdue).toList(),
      AdminIncidentFocus.waitingAdmin =>
        tickets
            .where(
              (t) =>
                  !t.status.isClosed &&
                  t.status == SupportTicketStatus.waitingAdmin,
            )
            .toList(),
    };
  }

  void _selectScopeWithFocus(
    SupportQueueScope scope, {
    AdminIncidentFocus focus = AdminIncidentFocus.all,
  }) {
    setState(() {
      _focus = focus;
      _page = 0;
    });
    if (widget.scope != scope) {
      widget.onScopeChanged(scope);
    }
  }

  static const _scopes = [
    SupportQueueScope.active,
    SupportQueueScope.mine,
    SupportQueueScope.finished,
    SupportQueueScope.automatic,
  ];

  String _scopeLabel(SupportQueueScope scope) => switch (scope) {
    SupportQueueScope.active => SupportMonitoringStrings.intervention,
    SupportQueueScope.finished => SupportTicketStrings.finished,
    _ => scope.label,
  };

  int _classifyGroup(SupportTicket ticket) {
    final lower = ticket.subject.toLowerCase();
    if (lower.contains('xuất phát') || lower.contains('chuẩn bị')) return 0;
    if (lower.contains('gps') || lower.contains('tín hiệu')) return 1;
    if (lower.contains('thu hồi') || lower.contains('thay thế')) return 2;
    return 3;
  }

  @override
  Widget build(BuildContext context) {
    final all = widget.allTickets;
    final emptyLoading = widget.loading && !widget.hasLoaded;

    final activeList = all
        .where((t) => SupportQueueScope.active.includes(t, widget.currentUserId))
        .toList();
    final overdueCount = activeList.where((t) => t.responseOverdue).length;
    final waitingAdminCount = all
        .where((t) => !t.status.isClosed && t.status == SupportTicketStatus.waitingAdmin)
        .length;
    final autoCount = all.where((t) => t.isAutomaticMonitoringNotice).length;

    // 4 nhóm sự cố × 3 mức độ: [Cao/Khẩn, Thường, Tự động]
    const groupNames = ['Chưa đi', 'Mất GPS', 'Thu hồi', 'Khác'];
    final buckets = List.generate(4, (_) => [0, 0, 0]);
    for (final t in all) {
      final g = _classifyGroup(t);
      if (t.isAutomaticMonitoringNotice) {
        buckets[g][2] += 1;
      } else if (t.priority == SupportTicketPriority.high) {
        buckets[g][0] += 1;
      } else {
        buckets[g][1] += 1;
      }
    }

    final nonAuto = all.where((t) => !t.isAutomaticMonitoringNotice).toList();
    final onTimeCount = nonAuto.where((t) => !t.responseOverdue).length;
    final slaOnTimeRatio = nonAuto.isEmpty ? 1.0 : onTimeCount / nonAuto.length;
    final overdueRatio = activeList.isEmpty
        ? 0.0
        : overdueCount / activeList.length;

    final filtered = _applyFocus(widget.filteredTickets);
    final totalPages = filtered.isEmpty
        ? 1
        : ((filtered.length - 1) ~/ _pageSize) + 1;
    final currentPage = _page.clamp(0, totalPages - 1);
    final start = currentPage * _pageSize;
    final pageRows = filtered.skip(start).take(_pageSize).toList();

    return RefreshIndicator(
      onRefresh: () async => widget.onRefresh(),
      child: ListView(
        key: const Key('support-ticket-scroll-view'),
        padding: const EdgeInsets.all(16),
        children: [
          Row(
            children: [
              Container(
                width: 3,
                height: 18,
                margin: const EdgeInsets.only(right: 10),
                decoration: BoxDecoration(
                  color: ReviewHudColors.cyan,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              Expanded(
                child: Text(
                  SupportMonitoringStrings.casesTitle,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTextStyles.headingMedium.copyWith(
                    color: Colors.white,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: ReviewHudColors.cyan.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(4),
                  border: Border.all(
                    color: ReviewHudColors.cyan.withValues(alpha: 0.35),
                  ),
                ),
                child: Text(
                  '${all.length} hồ sơ',
                  style: AppTextStyles.mono.copyWith(
                    fontSize: 10.5,
                    fontWeight: FontWeight.w700,
                    color: ReviewHudColors.cyan,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              IconButton(
                tooltip: SupportTicketStrings.refreshQueue,
                color: ReviewHudColors.cyan,
                onPressed: widget.loading || widget.refreshing
                    ? null
                    : widget.onRefresh,
                icon: const Icon(Icons.refresh_rounded, size: 19),
              ),
            ],
          ),
          const SizedBox(height: 12),
          AdminIncidentsSelector(
            scope: widget.scope,
            focus: _focus,
            showCounts: !emptyLoading,
            activeCount: activeList.length,
            overdueCount: overdueCount,
            waitingAdminCount: waitingAdminCount,
            autoCount: autoCount,
            onSelectActive: () =>
                _selectScopeWithFocus(SupportQueueScope.active),
            onSelectOverdue: () => _selectScopeWithFocus(
              SupportQueueScope.active,
              focus:
                  widget.scope == SupportQueueScope.active &&
                      _focus == AdminIncidentFocus.overdue
                  ? AdminIncidentFocus.all
                  : AdminIncidentFocus.overdue,
            ),
            onSelectWaitingAdmin: () => _selectScopeWithFocus(
              SupportQueueScope.active,
              focus:
                  widget.scope == SupportQueueScope.active &&
                      _focus == AdminIncidentFocus.waitingAdmin
                  ? AdminIncidentFocus.all
                  : AdminIncidentFocus.waitingAdmin,
            ),
            onSelectAutomatic: () =>
                _selectScopeWithFocus(SupportQueueScope.automatic),
          ),
          const SizedBox(height: 12),
          AdminIsometricReveal(
            selection: '${widget.scope.name}:${_focus.name}',
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                LayoutBuilder(
                  builder: (context, constraints) {
                    final groupedCard = LookupChartCard(
                      title: 'Sự cố theo nhóm & mức độ',
                      trailing: const Wrap(
                        spacing: 10,
                        children: [
                          _DotLabel(color: ReviewHudColors.red, label: 'Cao'),
                          _DotLabel(
                            color: ReviewHudColors.amber,
                            label: 'Thường',
                          ),
                          _DotLabel(
                            color: ReviewHudColors.cyan,
                            label: 'Tự động',
                          ),
                        ],
                      ),
                      child: LookupGroupedBarChart(
                        height: 132,
                        colors: const [
                          ReviewHudColors.red,
                          ReviewHudColors.amber,
                          ReviewHudColors.cyan,
                        ],
                        groups: [
                          for (var i = 0; i < groupNames.length; i++)
                            (label: groupNames[i], values: buckets[i]),
                        ],
                      ),
                    );

                    final slaCard = LookupChartCard(
                      title: 'Chỉ số SLA phản hồi',
                      child: Padding(
                        padding: const EdgeInsets.symmetric(vertical: 8),
                        child: Wrap(
                          alignment: WrapAlignment.spaceEvenly,
                          spacing: 16,
                          runSpacing: 12,
                          children: [
                            LookupRadialGauge(
                              ratio: nonAuto.isEmpty ? 0 : slaOnTimeRatio,
                              centerText: nonAuto.isEmpty
                                  ? '—'
                                  : '${(slaOnTimeRatio * 100).round()}%',
                              caption: 'ĐÚNG HẠN',
                              subText: '$onTimeCount / ${nonAuto.length}',
                              color: ReviewHudColors.emerald,
                              size: 94,
                            ),
                            LookupRadialGauge(
                              ratio: overdueRatio,
                              centerText: activeList.isEmpty
                                  ? '—'
                                  : '${(overdueRatio * 100).round()}%',
                              caption: 'QUÁ SLA',
                              subText: '$overdueCount đang mở',
                              color: ReviewHudColors.red,
                              size: 94,
                            ),
                          ],
                        ),
                      ),
                    );

                    if (constraints.maxWidth >= 900) {
                      return Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(flex: 7, child: groupedCard),
                          const SizedBox(width: 12),
                          Expanded(flex: 5, child: slaCard),
                        ],
                      );
                    }
                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        groupedCard,
                        const SizedBox(height: 10),
                        slaCard,
                      ],
                    );
                  },
                ),
                const SizedBox(height: 12),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 10,
                  ),
                  decoration: BoxDecoration(
                    color: const Color(0xEB071428),
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: ReviewHudColors.border),
                  ),
                  child: Wrap(
                    spacing: 10,
                    runSpacing: 8,
                    alignment: WrapAlignment.spaceBetween,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      Wrap(
                        spacing: 6,
                        runSpacing: 6,
                        children: [
                          for (final scope in _scopes)
                            _ScopePill(
                              key: ValueKey('support-queue-${scope.name}'),
                              label:
                                  '${_scopeLabel(scope)} · ${all.where((t) => scope.includes(t, widget.currentUserId)).length}',
                              selected:
                                  widget.scope == scope &&
                                  (scope != SupportQueueScope.active ||
                                      _focus == AdminIncidentFocus.all),
                              onTap: () => _selectScopeWithFocus(scope),
                            ),
                        ],
                      ),
                      SizedBox(
                        width: 270,
                        child: TextField(
                          key: const Key('support-ticket-search'),
                          controller: widget.searchController,
                          onChanged: widget.onSearchChanged,
                          style: AppTextStyles.bodySmall.copyWith(
                            color: ReviewHudColors.text,
                          ),
                          decoration: InputDecoration(
                            isDense: true,
                            hintText: SupportTicketStrings.searchHint,
                            prefixIcon: const Icon(
                              Icons.search_rounded,
                              size: 17,
                              color: ReviewHudColors.cyan,
                            ),
                            suffixIcon: widget.searchController.text.isEmpty
                                ? null
                                : IconButton(
                                    onPressed: () {
                                      widget.searchController.clear();
                                      widget.onSearchChanged('');
                                    },
                                    icon: const Icon(
                                      Icons.close_rounded,
                                      size: 15,
                                    ),
                                  ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 10),
                if (widget.loading || widget.refreshing)
                  const LinearProgressIndicator(
                    minHeight: 2,
                    color: ReviewHudColors.cyan,
                    backgroundColor: ReviewHudColors.surfaceSubtle,
                  ),
                if (widget.error != null && !widget.hasLoaded)
                  Padding(
                    padding: const EdgeInsets.all(24),
                    child: SupportTicketEmpty(
                      title: widget.error!,
                      subtitle: SupportTicketStrings.retryHint,
                      onRetry: widget.onRefresh,
                    ),
                  )
                else if (!widget.loading && filtered.isEmpty)
                  Container(
                    padding: const EdgeInsets.all(28),
                    decoration: BoxDecoration(
                      color: const Color(0xEB071428),
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: ReviewHudColors.border),
                    ),
                    child: Center(
                      child: Text(
                        widget.scope == SupportQueueScope.active &&
                                _focus == AdminIncidentFocus.all
                            ? SupportMonitoringStrings.empty
                            : SupportTicketStrings.queueEmpty,
                        style: AppTextStyles.bodySmall.copyWith(
                          color: ReviewHudColors.textSecondary,
                        ),
                      ),
                    ),
                  )
                else if (pageRows.isNotEmpty)
                  RepaintBoundary(
                    child: Container(
                      decoration: BoxDecoration(
                        color: const Color(0xEB071428),
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: ReviewHudColors.border),
                      ),
                      child: LayoutBuilder(
                        builder: (context, constraints) {
                          final wide = constraints.maxWidth >= 820;
                          return Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              if (wide)
                                Container(
                                  color: const Color(0x88040D1E),
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 14,
                                    vertical: 9,
                                  ),
                                  child: Row(
                                    children: [
                                      _hdr('MÃ ĐƠN', 2),
                                      _hdr('LOẠI SỰ CỐ', 4),
                                      _hdr('MỨC ĐỘ', 1),
                                      _hdr('SLA / CẬP NHẬT', 2),
                                      _hdr('TRẠNG THÁI', 2),
                                      const SizedBox(width: 24),
                                    ],
                                  ),
                                ),
                              for (final ticket in pageRows) ...[
                                const Divider(
                                  height: 1,
                                  color: ReviewHudColors.borderSubtle,
                                ),
                                _IncidentRow(
                                  ticket: ticket,
                                  wide: wide,
                                  onTap: () => widget.onOpenTicket(ticket),
                                ),
                              ],
                              const Divider(
                                height: 1,
                                color: ReviewHudColors.borderSubtle,
                              ),
                              LookupPaginationBar(
                                summary:
                                    '${start + 1}–${start + pageRows.length} / ${filtered.length} sự cố',
                                pageText:
                                    'Trang ${currentPage + 1} / $totalPages',
                                previousLabel: 'Trang trước',
                                nextLabel: 'Trang sau',
                                canPrevious: currentPage > 0,
                                canNext: currentPage + 1 < totalPages,
                                onPrevious: () =>
                                    setState(() => _page = currentPage - 1),
                                onNext: () =>
                                    setState(() => _page = currentPage + 1),
                              ),
                            ],
                          );
                        },
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _hdr(String label, int flex) => Expanded(
    flex: flex,
    child: Text(
      label,
      style: AppTextStyles.mono.copyWith(
        fontSize: 10,
        letterSpacing: 0.6,
        color: ReviewHudColors.textMuted,
      ),
    ),
  );
}

class _IncidentRow extends StatelessWidget {
  const _IncidentRow({
    required this.ticket,
    required this.wide,
    required this.onTap,
  });

  final SupportTicket ticket;
  final bool wide;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final code = ticket.trackingCode?.isNotEmpty == true
        ? ticket.trackingCode!
        : (ticket.orderId != null && ticket.orderId!.length >= 8
              ? ticket.orderId!.substring(0, 8).toUpperCase()
              : '—');
    final priorityColor = switch (ticket.priority) {
      SupportTicketPriority.high => ReviewHudColors.red,
      SupportTicketPriority.normal => ReviewHudColors.amber,
      SupportTicketPriority.low => ReviewHudColors.cyan,
    };
    final priorityLabel = switch (ticket.priority) {
      SupportTicketPriority.high => 'Cao',
      SupportTicketPriority.normal => 'Thường',
      SupportTicketPriority.low => 'Thấp',
    };
    final statusColor = ticket.status.isClosed
        ? ReviewHudColors.emerald
        : ticket.status == SupportTicketStatus.waitingAdmin
        ? ReviewHudColors.amber
        : ReviewHudColors.cyan;
    final statusLabel = switch (ticket.status) {
      SupportTicketStatus.open => 'Mới mở',
      SupportTicketStatus.inProgress => 'Đang xử lý',
      SupportTicketStatus.waitingCustomer => 'Chờ phản hồi',
      SupportTicketStatus.waitingAdmin => 'Chờ Admin',
      SupportTicketStatus.resolved => 'Đã giải quyết',
      SupportTicketStatus.closed => 'Đã đóng',
    };
    final cleanSubject = ticket.subject.replaceFirst(
      RegExp(r'^Giám sát:\s*'),
      '',
    );

    final priorityChip = _Tag(label: priorityLabel, color: priorityColor);
    final statusChip = _Tag(
      label: ticket.isAutomaticMonitoringNotice ? 'Tự động' : statusLabel,
      color: ticket.isAutomaticMonitoringNotice
          ? ReviewHudColors.emerald
          : statusColor,
    );
    final slaText = ticket.responseOverdue
        ? 'Quá SLA'
        : SupportOrderUi.formatDateTime(ticket.updatedAt);

    return InkWell(
      key: ValueKey('admin-incident-${ticket.id}'),
      onTap: onTap,
      hoverColor: ReviewHudColors.cyan.withValues(alpha: 0.06),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        child: wide
            ? Row(
                children: [
                  Expanded(
                    flex: 2,
                    child: Text(
                      code,
                      style: AppTextStyles.mono.copyWith(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: ReviewHudColors.cyan,
                      ),
                    ),
                  ),
                  Expanded(
                    flex: 4,
                    child: Text(
                      cleanSubject,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTextStyles.bodySmall.copyWith(
                        color: Colors.white,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  Expanded(
                    flex: 1,
                    child: Align(
                      alignment: Alignment.centerLeft,
                      child: priorityChip,
                    ),
                  ),
                  Expanded(
                    flex: 2,
                    child: Text(
                      slaText,
                      style: AppTextStyles.mono.copyWith(
                        fontSize: 10.5,
                        fontWeight: ticket.responseOverdue
                            ? FontWeight.w700
                            : FontWeight.w500,
                        color: ticket.responseOverdue
                            ? ReviewHudColors.red
                            : ReviewHudColors.textSecondary,
                      ),
                    ),
                  ),
                  Expanded(
                    flex: 2,
                    child: Align(
                      alignment: Alignment.centerLeft,
                      child: statusChip,
                    ),
                  ),
                  const SizedBox(
                    width: 24,
                    child: Icon(
                      Icons.chevron_right_rounded,
                      size: 18,
                      color: ReviewHudColors.cyan,
                    ),
                  ),
                ],
              )
            : Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Wrap(
                    spacing: 6,
                    runSpacing: 4,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      Text(
                        code,
                        style: AppTextStyles.mono.copyWith(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: ReviewHudColors.cyan,
                        ),
                      ),
                      priorityChip,
                      statusChip,
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text(
                    cleanSubject,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTextStyles.bodySmall.copyWith(
                      color: Colors.white,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    slaText,
                    style: AppTextStyles.mono.copyWith(
                      fontSize: 10.5,
                      color: ticket.responseOverdue
                          ? ReviewHudColors.red
                          : ReviewHudColors.textMuted,
                    ),
                  ),
                ],
              ),
      ),
    );
  }
}

class _ScopePill extends StatelessWidget {
  const _ScopePill({
    required this.label,
    required this.selected,
    required this.onTap,
    super.key,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => InkWell(
    onTap: onTap,
    borderRadius: BorderRadius.circular(4),
    child: Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
      decoration: BoxDecoration(
        color: selected
            ? ReviewHudColors.cyan.withValues(alpha: 0.18)
            : ReviewHudColors.surfaceSubtle,
        borderRadius: BorderRadius.circular(4),
        border: Border.all(
          color: selected ? ReviewHudColors.cyan : ReviewHudColors.border,
        ),
      ),
      child: Text(
        label,
        style: AppTextStyles.labelSmall.copyWith(
          fontSize: 11,
          letterSpacing: 0,
          color: selected
              ? ReviewHudColors.cyan
              : ReviewHudColors.textSecondary,
        ),
      ),
    ),
  );
}

class _Tag extends StatelessWidget {
  const _Tag({required this.label, required this.color});
  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2.5),
    decoration: BoxDecoration(
      color: color.withValues(alpha: 0.16),
      borderRadius: BorderRadius.circular(4),
      border: Border.all(color: color.withValues(alpha: 0.45)),
    ),
    child: Text(
      label,
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
      style: AppTextStyles.labelSmall.copyWith(
        fontSize: 10.5,
        letterSpacing: 0,
        color: color,
      ),
    ),
  );
}

class _DotLabel extends StatelessWidget {
  const _DotLabel({required this.color, required this.label});
  final Color color;
  final String label;

  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      Container(
        width: 7,
        height: 7,
        decoration: BoxDecoration(color: color, shape: BoxShape.circle),
      ),
      const SizedBox(width: 4),
      Text(
        label,
        style: AppTextStyles.mono.copyWith(
          fontSize: 9.5,
          color: ReviewHudColors.textMuted,
        ),
      ),
    ],
  );
}
