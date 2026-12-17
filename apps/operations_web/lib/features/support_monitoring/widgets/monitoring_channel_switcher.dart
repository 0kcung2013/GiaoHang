import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

import '../../support/models/support_ticket.dart';
import '../../support/widgets/support_work_theme.dart';
import '../models/monitoring_order_case.dart';

/// Thanh chuyển kênh hội thoại riêng biệt (Tài xế / Khách hàng / Tài xế cũ)
/// nằm gọn ngay đầu cột "Trao đổi trực tiếp" trong cùng 1 hồ sơ đơn hàng.
class MonitoringChannelSwitcher extends StatelessWidget {
  const MonitoringChannelSwitcher({
    required this.orderCase,
    required this.activeTicketId,
    required this.onSelectTicket,
    super.key,
  });

  final MonitoringOrderCase orderCase;
  final String activeTicketId;
  final ValueChanged<SupportTicket> onSelectTicket;

  @override
  Widget build(BuildContext context) {
    final channels = orderCase.tickets;
    if (channels.length <= 1) return const SizedBox.shrink();

    return Container(
      key: const Key('monitoring-channel-switcher'),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
      decoration: const BoxDecoration(
        color: SupportWorkColors.bgPage,
        border: Border(bottom: BorderSide(color: SupportWorkColors.border)),
      ),
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Row(
          children: [
            for (var i = 0; i < channels.length; i++) ...[
              if (i > 0) const SizedBox(width: 6),
              _ChannelPill(
                key: ValueKey('monitoring-channel-${channels[i].id}'),
                ticket: channels[i],
                label: MonitoringOrderCase.channelChipLabel(
                  channels[i],
                  channels,
                ),
                selected: channels[i].id == activeTicketId,
                onTap: () => onSelectTicket(channels[i]),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _ChannelPill extends StatelessWidget {
  const _ChannelPill({
    required this.ticket,
    required this.label,
    required this.selected,
    required this.onTap,
    super.key,
  });

  final SupportTicket ticket;
  final String label;
  final bool selected;
  final VoidCallback onTap;

  Color _dotColor() {
    if (ticket.status.isClosed) return SupportWorkColors.success;
    if (ticket.isAutomaticMonitoringNotice) return SupportWorkColors.textMuted;
    if (ticket.status == SupportTicketStatus.waitingCustomer) {
      return SupportWorkColors.warning;
    }
    return SupportWorkColors.error;
  }

  @override
  Widget build(BuildContext context) {
    final dotColor = _dotColor();
    return Semantics(
      button: true,
      selected: selected,
      child: Material(
        color: selected ? SupportWorkColors.panel : Colors.transparent,
        borderRadius: SupportWorkRadius.controlBorder,
        child: InkWell(
          onTap: onTap,
          borderRadius: SupportWorkRadius.controlBorder,
          hoverColor: SupportWorkColors.panel,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
            decoration: BoxDecoration(
              borderRadius: SupportWorkRadius.controlBorder,
              border: Border.all(
                color: selected
                    ? SupportWorkColors.cyan
                    : SupportWorkColors.borderStrong,
                width: selected ? 1.4 : 1,
              ),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  ticket.isDriverRequester
                      ? CupertinoIcons.car_detailed
                      : CupertinoIcons.person_fill,
                  size: 12.5,
                  color: selected
                      ? SupportWorkColors.cyan
                      : SupportWorkColors.textSecondary,
                ),
                const SizedBox(width: 5),
                ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 165),
                  child: Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: SupportWorkText.sans(
                      fontSize: 12,
                      fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                      color: selected
                          ? SupportWorkColors.text
                          : SupportWorkColors.textSecondary,
                    ),
                  ),
                ),
                const SizedBox(width: 6),
                Container(
                  width: 7,
                  height: 7,
                  decoration: BoxDecoration(
                    color: dotColor,
                    shape: BoxShape.circle,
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
