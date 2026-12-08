import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

import '../../support/constants/support_monitoring_strings.dart';
import '../../support/constants/support_ticket_strings.dart';
import '../../support/data/support_ticket_repository.dart';
import '../../support/dialogs/support_ticket_detail_dialog.dart';
import '../../support/models/support_queue_scope.dart';
import '../../support/models/support_ticket.dart';
import '../../support/utils/support_ticket_ui.dart';
import '../../support/widgets/support_work_theme.dart';
import 'monitoring_hud_header.dart';

/// Chế độ "Sự cố giám sát": layout split 3 cột Dark HUD (danh sách | chi tiết & chat | GPS & đối soát).
class MonitoringIncidentsPanel extends StatefulWidget {
  const MonitoringIncidentsPanel({
    required this.tickets,
    required this.scope,
    required this.query,
    required this.searchController,
    required this.selectedTicket,
    required this.currentUserId,
    required this.isAdmin,
    required this.loading,
    required this.refreshing,
    required this.error,
    required this.repository,
    required this.onScopeChanged,
    required this.onQueryChanged,
    required this.onSelectTicket,
    required this.onRefresh,
    required this.onTicketChanged,
    this.onOpenJourneyReplay,
    this.onSelectLinkedTicket,
    super.key,
  });

  final List<SupportTicket> tickets;
  final SupportQueueScope scope;
  final String query;
  final TextEditingController searchController;
  final SupportTicket? selectedTicket;
  final String currentUserId;
  final bool isAdmin;
  final bool loading;
  final bool refreshing;
  final String? error;
  final SupportTicketRepository? repository;
  final ValueChanged<SupportQueueScope> onScopeChanged;
  final ValueChanged<String> onQueryChanged;
  final ValueChanged<SupportTicket?> onSelectTicket;
  final VoidCallback onRefresh;
  final VoidCallback onTicketChanged;
  final ValueChanged<String>? onOpenJourneyReplay;
  final ValueChanged<String>? onSelectLinkedTicket;

  @override
  State<MonitoringIncidentsPanel> createState() =>
      _MonitoringIncidentsPanelState();
}

class _MonitoringIncidentsPanelState extends State<MonitoringIncidentsPanel> {
  final _searchFocus = FocusNode();
  bool _searchFocused = false;

  static const _scopes = [
    SupportQueueScope.active,
    SupportQueueScope.mine,
    SupportQueueScope.automatic,
    SupportQueueScope.finished,
  ];

  @override
  void initState() {
    super.initState();
    _searchFocus.addListener(_onFocus);
  }

  void _onFocus() {
    if (mounted && _searchFocused != _searchFocus.hasFocus) {
      setState(() => _searchFocused = _searchFocus.hasFocus);
    }
  }

  @override
  void dispose() {
    _searchFocus
      ..removeListener(_onFocus)
      ..dispose();
    super.dispose();
  }

  String _scopeLabel(SupportQueueScope value) => switch (value) {
    SupportQueueScope.active => SupportMonitoringStrings.intervention,
    SupportQueueScope.mine => SupportTicketStrings.mine,
    SupportQueueScope.automatic => 'Thông báo tự động',
    SupportQueueScope.finished => SupportTicketStrings.finished,
    _ => value.label,
  };

  int _countFor(SupportQueueScope value) => widget.tickets
      .where((ticket) => value.includes(ticket, widget.currentUserId))
      .length;

  List<SupportTicket> get _filtered {
    final q = widget.query.trim().toLowerCase();
    final items = widget.tickets.where((ticket) {
      if (!widget.scope.includes(ticket, widget.currentUserId)) return false;
      if (q.isEmpty) return true;
      return ticket.subject.toLowerCase().contains(q) ||
          (ticket.trackingCode?.toLowerCase().contains(q) ?? false) ||
          ticket.message.toLowerCase().contains(q) ||
          (ticket.requesterName?.toLowerCase().contains(q) ?? false) ||
          (ticket.orderId?.toLowerCase().contains(q) ?? false);
    }).toList();

    items.sort((a, b) {
      // Đưa mục cần can thiệp lên trên cùng.
      final aUrgent = _needsIntervention(a) ? 0 : 1;
      final bUrgent = _needsIntervention(b) ? 0 : 1;
      if (aUrgent != bUrgent) return aUrgent.compareTo(bUrgent);
      if (widget.scope == SupportQueueScope.finished ||
          widget.scope == SupportQueueScope.automatic) {
        return b.updatedAt.compareTo(a.updatedAt);
      }
      final prio = b.priority.index.compareTo(a.priority.index);
      if (prio != 0) return prio;
      return a.createdAt.compareTo(b.createdAt);
    });
    return items;
  }

  bool _needsIntervention(SupportTicket ticket) =>
      !ticket.status.isClosed && !ticket.isAutomaticMonitoringNotice;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      final scale = MediaQuery.textScalerOf(context).scale(14) / 14;
      // >= 1100px: hiện danh sách (288px) + nội dung; < 1100px: chuyển qua lại bằng nút Quay lại.
      final splitListAndDetail = constraints.maxWidth >= 1060 * scale;
      final selected = widget.selectedTicket;
      final items = _filtered;

      final detailWidget = selected != null && widget.repository != null
          ? SupportTicketDetailDialog(
              key: GlobalObjectKey(selected),
              ticket: selected,
              currentUserId: widget.currentUserId,
              isAdmin: widget.isAdmin,
              repository: widget.repository!,
              embedded: true,
              workQueue: true,
              defaultShowContext: true,
              desktopSplitBreakpoint: 760.0,
              onOpenJourneyReplay: widget.onOpenJourneyReplay,
              onSelectLinkedTicket: widget.onSelectLinkedTicket,
              onChanged: widget.onTicketChanged,
              onClose: () => widget.onSelectTicket(null),
            )
          : SupportWorkPanel(
              child: const SupportWorkEmptyDetail(
                title: 'Chọn hồ sơ giám sát để liên hệ & đối soát',
                subtitle:
                    'Xem ngay SĐT tài xế/khách/người nhận, bản đồ GPS cuối, quy trình xử lý 4 bước và hội thoại trực tiếp.',
              ),
            );

      if (!splitListAndDetail && selected != null) {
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
                      onPressed: () => widget.onSelectTicket(null),
                      icon: const Icon(
                        CupertinoIcons.chevron_left,
                        size: 15,
                        color: SupportWorkColors.cyan,
                      ),
                      label: Text(
                        'Về danh sách giám sát',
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
            Expanded(child: _buildListBody(items, selected)),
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
                  SizedBox(width: 288, child: queuePanel),
                  const SizedBox(width: 10),
                  Expanded(child: detailWidget),
                ],
              )
            : queuePanel,
      );
    },
  );

  Widget _buildToolbar() => Container(
    padding: const EdgeInsets.all(12),
    decoration: const BoxDecoration(
      color: SupportWorkColors.panel,
      border: Border(bottom: BorderSide(color: SupportWorkColors.border)),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                SupportMonitoringStrings.casesTitle,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: SupportWorkText.sans(
                  fontSize: 14.5,
                  fontWeight: FontWeight.w700,
                  color: SupportWorkColors.text,
                ),
              ),
            ),
            Tooltip(
              message: SupportTicketStrings.refreshQueue,
              child: Material(
                color: Colors.transparent,
                borderRadius: SupportWorkRadius.controlBorder,
                child: InkWell(
                  onTap: widget.loading || widget.refreshing
                      ? null
                      : widget.onRefresh,
                  borderRadius: SupportWorkRadius.controlBorder,
                  hoverColor: SupportWorkColors.cyanSoft,
                  child: Container(
                    width: 30,
                    height: 30,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      borderRadius: SupportWorkRadius.controlBorder,
                      border: Border.all(color: SupportWorkColors.border),
                    ),
                    child: const Icon(
                      CupertinoIcons.arrow_2_circlepath,
                      size: 14.5,
                      color: SupportWorkColors.cyan,
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        AnimatedContainer(
          duration: supportWorkMotion(context, 120),
          decoration: BoxDecoration(
            color: SupportWorkColors.bgPage,
            borderRadius: SupportWorkRadius.controlBorder,
            boxShadow: _searchFocused
                ? const [
                    BoxShadow(
                      color: SupportWorkColors.cyanGlow,
                      blurRadius: 8,
                    ),
                  ]
                : null,
          ),
          child: TextField(
            key: const Key('monitoring-incident-search'),
            focusNode: _searchFocus,
            controller: widget.searchController,
            onChanged: widget.onQueryChanged,
            style: SupportWorkText.sans(
              fontSize: 13,
              color: SupportWorkColors.text,
            ),
            decoration: InputDecoration(
              isDense: true,
              hintText: SupportTicketStrings.workSearchHint,
              hintStyle: SupportWorkText.sans(
                fontSize: 12.5,
                color: SupportWorkColors.textMuted,
              ),
              prefixIcon: const Icon(
                CupertinoIcons.search,
                size: 15,
                color: SupportWorkColors.cyan,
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
                        color: SupportWorkColors.cyan,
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
                borderSide: BorderSide(
                  color: SupportWorkColors.cyan,
                  width: 1.5,
                ),
              ),
            ),
          ),
        ),
        const SizedBox(height: 10),
        Wrap(
          spacing: 6,
          runSpacing: 6,
          children: [
            for (final value in _scopes)
              _MonitoringScopeChip(
                key: ValueKey('monitoring-scope-${value.name}'),
                label: _scopeLabel(value),
                count: _countFor(value),
                selected: widget.scope == value,
                danger: value == SupportQueueScope.active,
                onTap: () => widget.onScopeChanged(value),
              ),
          ],
        ),
      ],
    ),
  );

  Widget _buildListBody(List<SupportTicket> items, SupportTicket? selected) {
    if (widget.loading && widget.tickets.isEmpty) {
      return const MonitoringSkeletonList();
    }
    if (widget.error != null && widget.tickets.isEmpty) {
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
                    color: SupportWorkColors.cyan,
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
          widget.scope == SupportQueueScope.active &&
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
        final ticket = items[index];
        return _MonitoringIncidentRow(
          ticket: ticket,
          selected: selected?.id == ticket.id,
          urgent: _needsIntervention(ticket),
          onTap: () => widget.onSelectTicket(ticket),
        );
      },
    );
  }
}

class _MonitoringScopeChip extends StatelessWidget {
  const _MonitoringScopeChip({
    required this.label,
    required this.count,
    required this.selected,
    required this.danger,
    required this.onTap,
    super.key,
  });

  final String label;
  final int count;
  final bool selected;
  final bool danger;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final showDanger = danger && count > 0;
    final fg = selected
        ? SupportWorkColors.cyan
        : showDanger
        ? SupportWorkColors.error
        : SupportWorkColors.textSecondary;
    final bg = selected
        ? SupportWorkColors.cyanSoft
        : showDanger
        ? SupportWorkColors.errorSoft
        : Colors.transparent;
    final border = selected
        ? SupportWorkColors.cyanBorder
        : showDanger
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
            padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
            decoration: BoxDecoration(
              borderRadius: SupportWorkRadius.pillBorder,
              border: Border.all(color: border),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (danger) ...[
                  Container(
                    width: 6,
                    height: 6,
                    decoration: BoxDecoration(
                      color: showDanger
                          ? SupportWorkColors.error
                          : SupportWorkColors.textMuted,
                      shape: BoxShape.circle,
                    ),
                  ),
                  const SizedBox(width: 5),
                ],
                Text(
                  label,
                  style: SupportWorkText.sans(
                    fontSize: 11.5,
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
                    color: showDanger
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

class _MonitoringIncidentRow extends StatelessWidget {
  const _MonitoringIncidentRow({
    required this.ticket,
    required this.selected,
    required this.urgent,
    required this.onTap,
  });

  final SupportTicket ticket;
  final bool selected;
  final bool urgent;
  final VoidCallback onTap;

  ({String label, Color fg, Color bg, Color border}) _reasonBadge() {
    if (ticket.status.isClosed) {
      return (
        label: 'Đã xong',
        fg: SupportWorkColors.success,
        bg: SupportWorkColors.successSoft,
        border: SupportWorkColors.successBorder,
      );
    }
    if (ticket.isAutomaticMonitoringNotice) {
      return (
        label: 'Thông báo tự động',
        fg: SupportWorkColors.textSecondary,
        bg: SupportWorkColors.neutralSoft,
        border: SupportWorkColors.neutralBorder,
      );
    }
    if (ticket.status == SupportTicketStatus.waitingCustomer) {
      return (
        label: 'Chờ phản hồi',
        fg: SupportWorkColors.warning,
        bg: SupportWorkColors.warningSoft,
        border: SupportWorkColors.warningBorder,
      );
    }
    final lower = '${ticket.subject} ${ticket.message}'.toLowerCase();
    final label = lower.contains('mất gps')
        ? 'Mất GPS'
        : lower.contains('thu hồi') || lower.contains('phân công')
        ? 'Sự cố phân công'
        : 'Cần can thiệp';
    return (
      label: label,
      fg: SupportWorkColors.error,
      bg: SupportWorkColors.errorSoft,
      border: SupportWorkColors.errorBorder,
    );
  }

  String _elapsedLabel() {
    final diff = DateTime.now().toUtc().difference(ticket.createdAt.toUtc());
    if (diff.isNegative || diff.inMinutes < 1) return '<1p';
    if (diff.inMinutes < 60) return '${diff.inMinutes}p';
    if (diff.inHours < 24) return '${diff.inHours}g';
    return '${diff.inDays}n';
  }

  @override
  Widget build(BuildContext context) {
    final badge = _reasonBadge();
    final reference = ticket.orderId == null
        ? ticket.requesterName ??
              SupportTicketUi.requesterRoleLabel(ticket.requesterRole)
        : ticket.trackingCode ?? SupportTicketUi.shortId(ticket.orderId!);

    return Semantics(
      selected: selected,
      button: true,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(8, 3, 8, 3),
        child: Material(
          color: selected
              ? SupportWorkColors.panelElevated
              : SupportWorkColors.bgPage.withValues(alpha: 0.45),
          borderRadius: SupportWorkRadius.controlBorder,
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            key: ValueKey('monitoring-ticket-${ticket.id}'),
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
                          : urgent
                          ? SupportWorkColors.error
                          : Colors.transparent,
                    ),
                    Expanded(
                      child: Padding(
                        padding: const EdgeInsets.all(10),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Expanded(
                                  child: Text(
                                    ticket.subject,
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                    style: SupportWorkText.sans(
                                      fontSize: 13.5,
                                      fontWeight: FontWeight.w700,
                                      color: SupportWorkColors.text,
                                      height: 1.35,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 6),
                                Text(
                                  _elapsedLabel(),
                                  style: SupportWorkText.mono(
                                    fontSize: 11.5,
                                    color: SupportWorkColors.textMuted,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 6),
                            Wrap(
                              spacing: 6,
                              runSpacing: 4,
                              crossAxisAlignment: WrapCrossAlignment.center,
                              children: [
                                Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Icon(
                                      ticket.orderId != null
                                          ? CupertinoIcons.cube_box
                                          : CupertinoIcons.person,
                                      size: 12,
                                      color: SupportWorkColors.cyan,
                                    ),
                                    const SizedBox(width: 4),
                                    Text(
                                      reference,
                                      style: ticket.orderId != null
                                          ? SupportWorkText.mono(
                                              fontSize: 11.5,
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
                                  label: badge.label,
                                  foreground: badge.fg,
                                  background: badge.bg,
                                  border: badge.border,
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
      ),
    );
  }
}
