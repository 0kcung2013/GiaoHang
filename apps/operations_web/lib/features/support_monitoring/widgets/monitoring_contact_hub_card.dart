import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:giaohang_domain/giaohang_domain.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../support/data/support_order_context_repository.dart';
import '../../support/widgets/support_work_theme.dart';

/// Trung tâm liên hệ trực tiếp cho sự cố giám sát:
/// hiển thị đầy đủ Tài xế phụ trách, Tài xế trước đó (nếu đơn đã phân công lại),
/// Khách đặt đơn và Người nhận hàng kèm nút Gọi điện, Sao chép SĐT và Nhắn tin CSKH.
class MonitoringContactHubCard extends StatelessWidget {
  const MonitoringContactHubCard({
    required this.order,
    this.ticket,
    this.onContactDriver,
    this.onContactCustomer,
    this.linkedTickets = const [],
    this.currentTicketId,
    this.onSelectLinkedTicket,
    super.key,
  });

  final RiskOrderSummary order;
  final SupportTicket? ticket;
  final VoidCallback? onContactDriver;
  final VoidCallback? onContactCustomer;
  final List<SupportOrderLinkedTicket> linkedTickets;
  final String? currentTicketId;
  final ValueChanged<String>? onSelectLinkedTicket;

  RiskContact? _resolveContact(String? partyId, RiskContact? contact) {
    final currentTicket = ticket;
    if (contact != null &&
        ((contact.phone?.trim().isNotEmpty ?? false) ||
            (contact.name?.trim().isNotEmpty ?? false))) {
      return contact;
    }
    if (currentTicket == null ||
        partyId == null ||
        partyId != currentTicket.requesterId) {
      return contact;
    }
    return RiskContact(
      name: currentTicket.requesterName ?? contact?.name,
      phone: currentTicket.requesterPhone ?? contact?.phone,
      email: currentTicket.requesterEmail ?? contact?.email,
      avatarUrl: contact?.avatarUrl,
    );
  }

  bool get _hasFormerDriverRequester {
    final currentTicket = ticket;
    if (currentTicket == null || !currentTicket.isDriverRequester) return false;
    if (currentTicket.requesterId.isEmpty) return false;
    return order.driverId != currentTicket.requesterId;
  }

  bool get _driverHoldingCargo =>
      order.status == 'delivering' || order.status == 'returning';

  @override
  Widget build(BuildContext context) {
    final driverContact = _resolveContact(order.driverId, order.driver);
    final customerContact = _resolveContact(order.customerId, order.customer);
    final otherTickets = linkedTickets
        .where((item) => item.id != currentTicketId)
        .toList();

    return Container(
      key: const Key('monitoring-contact-hub'),
      decoration: BoxDecoration(
        color: SupportWorkColors.bgPage,
        borderRadius: SupportWorkRadius.controlBorder,
        border: Border.all(color: SupportWorkColors.cyanBorder),
        boxShadow: const [
          BoxShadow(
            color: Color(0x2200D8FF),
            blurRadius: 10,
            offset: Offset(0, 3),
          ),
        ],
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 8),
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.centerLeft,
                end: Alignment.centerRight,
                colors: [Color(0xFF0D2342), Color(0xFF08172E)],
              ),
              border: Border(
                bottom: BorderSide(color: SupportWorkColors.borderStrong),
              ),
            ),
            child: Row(
              children: [
                Container(
                  width: 24,
                  height: 24,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: SupportWorkColors.cyanSoft,
                    borderRadius: BorderRadius.circular(6),
                    border: Border.all(color: SupportWorkColors.cyanBorder),
                  ),
                  child: const Icon(
                    CupertinoIcons.phone_circle_fill,
                    size: 14,
                    color: SupportWorkColors.cyan,
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Liên hệ nhanh các bên',
                    style: SupportWorkText.sans(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w700,
                      color: SupportWorkColors.text,
                    ),
                  ),
                ),
                const SupportWorkTag(
                  label: 'Trực tiếp',
                  foreground: SupportWorkColors.cyan,
                  background: SupportWorkColors.cyanSoft,
                  border: SupportWorkColors.cyanBorder,
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(10),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (_hasFormerDriverRequester) ...[
                  _ContactPartyCard(
                    partyKey: 'former-driver',
                    roleLabel: 'Tài xế trước đó',
                    statusBadge: 'Người yêu cầu',
                    statusColor: SupportWorkColors.warning,
                    icon: CupertinoIcons.car_detailed,
                    accent: SupportWorkColors.warning,
                    name: ticket?.requesterName,
                    phone: ticket?.requesterPhone,
                    email: ticket?.requesterEmail,
                    emptyName: 'Không có hồ sơ tài xế cũ',
                  ),
                  const SizedBox(height: 8),
                ],
                _ContactPartyCard(
                  partyKey: 'driver',
                  roleLabel: 'Tài xế phụ trách',
                  statusBadge: _driverHoldingCargo
                      ? 'Đang giữ hàng'
                      : (order.driverId != null &&
                                order.driverId == ticket?.requesterId
                            ? 'Người yêu cầu'
                            : null),
                  statusColor: _driverHoldingCargo
                      ? SupportWorkColors.error
                      : SupportWorkColors.cyan,
                  icon: CupertinoIcons.car_detailed,
                  accent: _driverHoldingCargo
                      ? SupportWorkColors.error
                      : SupportWorkColors.cyan,
                  name: driverContact?.name,
                  phone: driverContact?.phone,
                  email: driverContact?.email,
                  emptyName: order.driverId == null
                      ? 'Chưa có tài xế nhận đơn'
                      : 'Chưa cập nhật tên tài xế',
                  onMessage: onContactDriver,
                ),
                const SizedBox(height: 8),
                _ContactPartyCard(
                  partyKey: 'customer',
                  roleLabel: 'Khách đặt đơn',
                  statusBadge:
                      order.customerId != null &&
                          order.customerId == ticket?.requesterId
                      ? 'Người yêu cầu'
                      : null,
                  statusColor: SupportWorkColors.cyan,
                  icon: CupertinoIcons.person_fill,
                  accent: SupportWorkColors.cyan,
                  name: customerContact?.name,
                  phone: customerContact?.phone,
                  email: customerContact?.email,
                  emptyName: 'Chưa cập nhật tên khách',
                  onMessage: onContactCustomer,
                ),
                const SizedBox(height: 8),
                _ContactPartyCard(
                  partyKey: 'recipient',
                  roleLabel: 'Người nhận hàng',
                  icon: CupertinoIcons.location_solid,
                  accent: SupportWorkColors.success,
                  name: order.recipientName,
                  phone: order.recipientPhone,
                  emptyName: 'Chưa có thông tin người nhận',
                ),
                if (otherTickets.isNotEmpty) ...[
                  const SizedBox(height: 10),
                  const Divider(height: 1, color: SupportWorkColors.border),
                  const SizedBox(height: 8),
                  Text(
                    'HỘI THOẠI CÙNG ĐƠN',
                    style: SupportWorkText.mono(
                      fontSize: 10,
                      fontWeight: FontWeight.w700,
                      color: SupportWorkColors.textMuted,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: [
                      for (final linked in otherTickets)
                        _LinkedThreadChip(
                          ticket: linked,
                          onTap: onSelectLinkedTicket == null
                              ? null
                              : () => onSelectLinkedTicket!(linked.id),
                        ),
                    ],
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _ContactPartyCard extends StatelessWidget {
  const _ContactPartyCard({
    required this.partyKey,
    required this.roleLabel,
    required this.icon,
    required this.accent,
    required this.name,
    required this.phone,
    required this.emptyName,
    this.email,
    this.statusBadge,
    this.statusColor,
    this.onMessage,
  });

  final String partyKey;
  final String roleLabel;
  final IconData icon;
  final Color accent;
  final String? name;
  final String? phone;
  final String? email;
  final String emptyName;
  final String? statusBadge;
  final Color? statusColor;
  final VoidCallback? onMessage;

  Future<void> _callPhone(BuildContext context, String rawPhone) async {
    final normalized = rawPhone.replaceAll(RegExp(r'[^0-9+]'), '');
    final uri = Uri(scheme: 'tel', path: normalized.isEmpty ? rawPhone : normalized);
    var launched = false;
    try {
      launched = await launchUrl(uri);
    } catch (_) {
      launched = false;
    }
    if (!launched && context.mounted) {
      await Clipboard.setData(ClipboardData(text: rawPhone));
      if (!context.mounted) return;
      ScaffoldMessenger.maybeOf(context)
        ?..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            content: Text(
              'Thiết bị chưa hỗ trợ gọi trực tiếp. Đã sao chép SĐT $rawPhone',
            ),
            duration: const Duration(seconds: 3),
          ),
        );
    }
  }

  void _copyPhone(BuildContext context, String rawPhone) {
    Clipboard.setData(ClipboardData(text: rawPhone));
    ScaffoldMessenger.maybeOf(context)
      ?..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text('Đã sao chép SĐT $rawPhone'),
          duration: const Duration(seconds: 2),
        ),
      );
  }

  @override
  Widget build(BuildContext context) {
    final cleanName = name?.trim();
    final cleanPhone = phone?.trim();
    final cleanEmail = email?.trim();
    final hasPhone = cleanPhone != null && cleanPhone.isNotEmpty;
    final hasEmail = cleanEmail != null && cleanEmail.isNotEmpty;
    final badgeTone = statusColor ?? accent;

    return Container(
      key: ValueKey('monitoring-contact-$partyKey'),
      padding: const EdgeInsets.all(9),
      decoration: BoxDecoration(
        color: SupportWorkColors.panel,
        borderRadius: SupportWorkRadius.controlBorder,
        border: Border.all(
          color: statusBadge != null
              ? badgeTone.withValues(alpha: 0.45)
              : SupportWorkColors.border,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 30,
                height: 30,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: accent.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(7),
                  border: Border.all(color: accent.withValues(alpha: 0.42)),
                ),
                child: Icon(icon, size: 15, color: accent),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Wrap(
                      spacing: 6,
                      runSpacing: 3,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        Text(
                          roleLabel,
                          style: SupportWorkText.sans(
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                            color: SupportWorkColors.textMuted,
                          ),
                        ),
                        if (statusBadge != null)
                          SupportWorkTag(
                            label: statusBadge!,
                            foreground: badgeTone,
                            background: badgeTone.withValues(alpha: 0.14),
                            border: badgeTone.withValues(alpha: 0.42),
                          ),
                      ],
                    ),
                    const SizedBox(height: 2),
                    Text(
                      cleanName == null || cleanName.isEmpty
                          ? emptyName
                          : cleanName,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: SupportWorkText.sans(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        color: SupportWorkColors.text,
                      ),
                    ),
                    const SizedBox(height: 2),
                    SelectableText(
                      hasPhone ? cleanPhone : 'Chưa có số điện thoại',
                      style: SupportWorkText.mono(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: hasPhone
                            ? SupportWorkColors.cyan
                            : SupportWorkColors.textMuted,
                      ),
                    ),
                    if (hasEmail) ...[
                      const SizedBox(height: 1),
                      Text(
                        cleanEmail,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: SupportWorkText.sans(
                          fontSize: 11,
                          color: SupportWorkColors.textSecondary,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
          if (hasPhone || onMessage != null) ...[
            const SizedBox(height: 8),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: [
                if (hasPhone)
                  _ContactMethodButton(
                    key: ValueKey('monitoring-call-$partyKey'),
                    icon: CupertinoIcons.phone_fill,
                    label: 'Gọi điện',
                    tone: SupportWorkColors.success,
                    onTap: () => _callPhone(context, cleanPhone),
                  ),
                if (hasPhone)
                  _ContactMethodButton(
                    key: ValueKey('monitoring-copy-$partyKey'),
                    icon: CupertinoIcons.doc_on_doc,
                    label: 'Chép SĐT',
                    tone: SupportWorkColors.textSecondary,
                    onTap: () => _copyPhone(context, cleanPhone),
                  ),
                if (onMessage != null)
                  _ContactMethodButton(
                    key: ValueKey('monitoring-message-$partyKey'),
                    icon: CupertinoIcons.chat_bubble_text_fill,
                    label: 'Nhắn CSKH',
                    tone: SupportWorkColors.cyan,
                    onTap: onMessage!,
                  ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

class _ContactMethodButton extends StatelessWidget {
  const _ContactMethodButton({
    required this.icon,
    required this.label,
    required this.tone,
    required this.onTap,
    super.key,
  });

  final IconData icon;
  final String label;
  final Color tone;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Material(
    color: tone.withValues(alpha: 0.12),
    borderRadius: SupportWorkRadius.controlBorder,
    child: InkWell(
      onTap: onTap,
      borderRadius: SupportWorkRadius.controlBorder,
      hoverColor: tone.withValues(alpha: 0.22),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
        decoration: BoxDecoration(
          borderRadius: SupportWorkRadius.controlBorder,
          border: Border.all(color: tone.withValues(alpha: 0.38)),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 12.5, color: tone),
            const SizedBox(width: 5),
            Text(
              label,
              style: SupportWorkText.sans(
                fontSize: 11.5,
                fontWeight: FontWeight.w600,
                color: tone,
              ),
            ),
          ],
        ),
      ),
    ),
  );
}

class _LinkedThreadChip extends StatelessWidget {
  const _LinkedThreadChip({required this.ticket, this.onTap});

  final SupportOrderLinkedTicket ticket;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final role = switch (ticket.requesterRole) {
      'driver' => 'Tài xế',
      'customer' => 'Khách hàng',
      _ => 'Người yêu cầu',
    };
    return Material(
      color: SupportWorkColors.cyanSoft,
      borderRadius: SupportWorkRadius.controlBorder,
      child: InkWell(
        key: ValueKey('monitoring-linked-ticket-${ticket.id}'),
        onTap: onTap,
        borderRadius: SupportWorkRadius.controlBorder,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
          decoration: BoxDecoration(
            borderRadius: SupportWorkRadius.controlBorder,
            border: Border.all(color: SupportWorkColors.cyanBorder),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(
                CupertinoIcons.chat_bubble_2_fill,
                size: 12,
                color: SupportWorkColors.cyan,
              ),
              const SizedBox(width: 5),
              Flexible(
                child: Text(
                  '$role: ${ticket.subject}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: SupportWorkText.sans(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w600,
                    color: SupportWorkColors.cyan,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
