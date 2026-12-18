import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

import '../../support/utils/support_ticket_ui.dart';
import '../../support/widgets/support_work_theme.dart';
import '../models/monitoring_order_case.dart';

/// Dòng sự kiện giám sát hợp nhất theo đơn hàng:
/// gộp toàn bộ cảnh báo (chưa xuất phát, thu hồi tự động, mất GPS...) của cùng một đơn
/// vào một timeline rõ ràng, có thể bấm mở rộng chi tiết từng mốc.
class MonitoringOrderTimelineCard extends StatefulWidget {
  const MonitoringOrderTimelineCard({
    required this.orderCase,
    this.activeTicketId,
    this.onSelectTicket,
    super.key,
  });

  final MonitoringOrderCase orderCase;
  final String? activeTicketId;
  final ValueChanged<String>? onSelectTicket;

  @override
  State<MonitoringOrderTimelineCard> createState() =>
      _MonitoringOrderTimelineCardState();
}

class _MonitoringOrderTimelineCardState
    extends State<MonitoringOrderTimelineCard> {
  final _expanded = <String>{};

  @override
  void initState() {
    super.initState();
    _seedExpanded();
  }

  @override
  void didUpdateWidget(covariant MonitoringOrderTimelineCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.orderCase.id != widget.orderCase.id) {
      _expanded.clear();
      _seedExpanded();
    }
  }

  void _seedExpanded() {
    if (widget.orderCase.events.isNotEmpty) {
      _expanded.add(widget.orderCase.events.first.id);
    }
  }

  void _toggle(String eventId) {
    setState(() {
      if (!_expanded.add(eventId)) {
        _expanded.remove(eventId);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final events = widget.orderCase.events;
    if (events.isEmpty) return const SizedBox.shrink();

    final urgentCount = events.where((e) => e.needsIntervention).length;

    return Container(
      key: const Key('monitoring-order-timeline'),
      decoration: BoxDecoration(
        color: SupportWorkColors.panel,
        borderRadius: SupportWorkRadius.modalBorder,
        border: Border.all(
          color: urgentCount > 0
              ? SupportWorkColors.errorBorder
              : SupportWorkColors.border,
        ),
        boxShadow: SupportWorkColors.cardShadow,
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
            decoration: BoxDecoration(
              color: urgentCount > 0
                  ? SupportWorkColors.errorSoft.withValues(alpha: 0.45)
                  : SupportWorkColors.bgPage,
              border: const Border(
                bottom: BorderSide(color: SupportWorkColors.border),
              ),
            ),
            child: Row(
              children: [
                Icon(
                  urgentCount > 0
                      ? CupertinoIcons.exclamationmark_triangle_fill
                      : CupertinoIcons.clock_fill,
                  size: 14.5,
                  color: urgentCount > 0
                      ? SupportWorkColors.error
                      : SupportWorkColors.cyan,
                ),
                const SizedBox(width: 7),
                Expanded(
                  child: Text(
                    'Dòng sự kiện giám sát của đơn',
                    style: SupportWorkText.sans(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w700,
                      color: SupportWorkColors.text,
                    ),
                  ),
                ),
                SupportWorkTag(
                  label: '${events.length} sự kiện',
                  foreground: urgentCount > 0
                      ? SupportWorkColors.error
                      : SupportWorkColors.textSecondary,
                  background: urgentCount > 0
                      ? SupportWorkColors.errorSoft
                      : SupportWorkColors.panel,
                  border: urgentCount > 0
                      ? SupportWorkColors.errorBorder
                      : SupportWorkColors.border,
                  mono: true,
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (var i = 0; i < events.length; i++)
                  _TimelineEventRow(
                    event: events[i],
                    isLast: i == events.length - 1,
                    expanded: _expanded.contains(events[i].id),
                    activeTicketId: widget.activeTicketId,
                    onToggle: () => _toggle(events[i].id),
                    onSelectTicket: widget.onSelectTicket,
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _TimelineEventRow extends StatelessWidget {
  const _TimelineEventRow({
    required this.event,
    required this.isLast,
    required this.expanded,
    required this.onToggle,
    this.activeTicketId,
    this.onSelectTicket,
  });

  final MonitoringOrderEvent event;
  final bool isLast;
  final bool expanded;
  final VoidCallback onToggle;
  final String? activeTicketId;
  final ValueChanged<String>? onSelectTicket;

  ({Color fg, Color bg, Color border, String statusText}) _tone() {
    if (event.needsIntervention) {
      return (
        fg: SupportWorkColors.error,
        bg: SupportWorkColors.errorSoft,
        border: SupportWorkColors.errorBorder,
        statusText: 'Cần xác minh',
      );
    }
    if (event.isAutomatic) {
      return (
        fg: SupportWorkColors.cyan,
        bg: SupportWorkColors.cyanSoft,
        border: SupportWorkColors.cyanBorder,
        statusText: 'Tự động',
      );
    }
    if (event.isClosed) {
      // Sự cố đã đóng: dùng màu trung tính để nhãn sự cố (vd. "Mất GPS")
      // không bị đọc thành trạng thái tốt.
      return (
        fg: SupportWorkColors.textSecondary,
        bg: SupportWorkColors.neutralSoft,
        border: SupportWorkColors.neutralBorder,
        statusText: 'Đã xong',
      );
    }
    return (
      fg: SupportWorkColors.warning,
      bg: SupportWorkColors.warningSoft,
      border: SupportWorkColors.warningBorder,
      statusText: 'Theo dõi',
    );
  }

  @override
  Widget build(BuildContext context) {
    final tone = _tone();
    final parties = event.partyLabels;
    final hasActiveTicket =
        activeTicketId != null &&
        event.tickets.any((ticket) => ticket.id == activeTicketId);

    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(
            width: 18,
            child: Column(
              children: [
                const SizedBox(height: 5),
                Container(
                  width: 9,
                  height: 9,
                  decoration: BoxDecoration(
                    color: tone.fg,
                    shape: BoxShape.circle,
                    border: Border.all(color: tone.bg, width: 2),
                  ),
                ),
                if (!isLast)
                  Expanded(
                    child: Container(
                      width: 1.5,
                      margin: const EdgeInsets.symmetric(vertical: 3),
                      color: SupportWorkColors.border,
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Padding(
              padding: EdgeInsets.only(bottom: isLast ? 0 : 10),
              child: Material(
                color: hasActiveTicket
                    ? SupportWorkColors.selectedRow.withValues(alpha: 0.65)
                    : SupportWorkColors.bgPage,
                borderRadius: SupportWorkRadius.controlBorder,
                clipBehavior: Clip.antiAlias,
                child: InkWell(
                  onTap: onToggle,
                  hoverColor: SupportWorkColors.panelElevated,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 8,
                    ),
                    decoration: BoxDecoration(
                      borderRadius: SupportWorkRadius.controlBorder,
                      border: Border.all(
                        color: event.needsIntervention
                            ? SupportWorkColors.errorBorder
                            : hasActiveTicket
                            ? SupportWorkColors.cyanBorder
                            : SupportWorkColors.border,
                      ),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(
                              child: Wrap(
                                spacing: 6,
                                runSpacing: 4,
                                crossAxisAlignment: WrapCrossAlignment.center,
                                children: [
                                  Text(
                                    SupportTicketUi.dateTimeLabel(
                                      event.occurredAt,
                                    ),
                                    style: SupportWorkText.mono(
                                      fontSize: 11,
                                      fontWeight: FontWeight.w600,
                                      color: SupportWorkColors.textSecondary,
                                    ),
                                  ),
                                  SupportWorkTag(
                                    label: event.shortBadgeLabel,
                                    foreground: tone.fg,
                                    background: tone.bg,
                                    border: tone.border,
                                  ),
                                  SupportWorkTag(
                                    label: tone.statusText,
                                    foreground: SupportWorkColors.textSecondary,
                                    background: SupportWorkColors.panel,
                                    border: SupportWorkColors.border,
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(width: 4),
                            Icon(
                              expanded
                                  ? CupertinoIcons.chevron_up
                                  : CupertinoIcons.chevron_down,
                              size: 13,
                              color: SupportWorkColors.textMuted,
                            ),
                          ],
                        ),
                        const SizedBox(height: 5),
                        Text(
                          event.title,
                          style: SupportWorkText.sans(
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                            color: SupportWorkColors.text,
                          ),
                        ),
                        if (parties.isNotEmpty) ...[
                          const SizedBox(height: 3),
                          Text(
                            parties.join(' · '),
                            style: SupportWorkText.sans(
                              fontSize: 11.5,
                              color: SupportWorkColors.textSecondary,
                            ),
                          ),
                        ],
                        if (expanded && event.detail.isNotEmpty) ...[
                          const SizedBox(height: 6),
                          Container(
                            width: double.infinity,
                            padding: const EdgeInsets.all(8),
                            decoration: BoxDecoration(
                              color: SupportWorkColors.panel,
                              borderRadius: BorderRadius.circular(6),
                              border: Border.all(
                                color: SupportWorkColors.border,
                              ),
                            ),
                            child: SelectableText(
                              event.detail,
                              style: SupportWorkText.sans(
                                fontSize: 12,
                                color: SupportWorkColors.textSecondary,
                                height: 1.45,
                              ),
                            ),
                          ),
                        ],
                        if (expanded &&
                            onSelectTicket != null &&
                            event.tickets.length > 1) ...[
                          const SizedBox(height: 6),
                          Wrap(
                            spacing: 6,
                            runSpacing: 4,
                            children: [
                              for (final ticket in event.tickets)
                                _EventTicketChip(
                                  label: MonitoringOrderCase.channelChipLabel(
                                    ticket,
                                    event.tickets,
                                  ),
                                  active: ticket.id == activeTicketId,
                                  onTap: () => onSelectTicket!(ticket.id),
                                ),
                            ],
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _EventTicketChip extends StatelessWidget {
  const _EventTicketChip({
    required this.label,
    required this.active,
    required this.onTap,
  });

  final String label;
  final bool active;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Material(
    color: active ? SupportWorkColors.cyanSoft : SupportWorkColors.panel,
    borderRadius: SupportWorkRadius.pillBorder,
    child: InkWell(
      onTap: onTap,
      borderRadius: SupportWorkRadius.pillBorder,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
        decoration: BoxDecoration(
          borderRadius: SupportWorkRadius.pillBorder,
          border: Border.all(
            color: active
                ? SupportWorkColors.cyanBorder
                : SupportWorkColors.border,
          ),
        ),
        child: Text(
          label,
          style: SupportWorkText.sans(
            fontSize: 11,
            fontWeight: active ? FontWeight.w700 : FontWeight.w500,
            color: active
                ? SupportWorkColors.cyan
                : SupportWorkColors.textSecondary,
          ),
        ),
      ),
    ),
  );
}
