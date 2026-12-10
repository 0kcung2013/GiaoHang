import 'package:flutter/material.dart';
import 'package:giaohang_design/giaohang_design.dart';
import 'package:go_router/go_router.dart';

import '../../support/models/support_ticket.dart';
import '../../support/utils/support_ticket_ui.dart';
import '../../support/widgets/support_work_theme.dart';
import '../../support_orders/data/support_order_repository.dart';
import '../../support_orders/dialogs/support_order_detail_dialog.dart';
import '../../support_orders/models/support_order.dart';
import '../../support_orders/utils/support_order_ui.dart';
import '../../support_reviews/twin/review_hud_theme.dart';
import '../constants/customer_dossier_strings.dart';
import '../data/customer_dossier_repository.dart';
import 'customer_dossier_list.dart';

class CustomerDossierOrders extends StatelessWidget {
  const CustomerDossierOrders({
    super.key,
    required this.userId,
    required this.repository,
    required this.orderRepository,
  });
  final String userId;
  final CustomerDossierRepository repository;
  final SupportOrderRepository orderRepository;
  Future<void> _open(BuildContext context, SupportOrder order) async {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final asPanel =
        isDark || Theme.of(context).colorScheme.primary == SupportWorkColors.cyan;
    try {
      final detail = await repository.order(order.id);
      if (!context.mounted) return;
      await showSupportOrderDetailDialog(
        context,
        order: detail,
        repository: orderRepository,
        asPanel: asPanel,
        darkHud: isDark,
      );
    } catch (_) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text(CustomerDossierStrings.detailError)),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return CustomerDossierList<SupportOrder>(
      load: (offset) => repository.orders(userId, offset: offset),
      itemBuilder: (order) => ListTile(
        contentPadding: EdgeInsets.zero,
        title: Text(
          order.trackingCode,
          style: isDark
              ? AppTextStyles.labelLarge.copyWith(color: ReviewHudColors.cyan)
              : SupportWorkText.mono(
                  fontSize: 13.5,
                  fontWeight: FontWeight.w700,
                  color: SupportWorkColors.cyan,
                ),
        ),
        subtitle: Text(
          '${SupportOrderUi.statusLabel(order.status)}\n${order.pickupAddress}\n${order.deliveryAddress}',
          style: isDark
              ? AppTextStyles.bodySmall.copyWith(
                  color: ReviewHudColors.textSecondary,
                )
              : SupportWorkText.sans(
                  fontSize: 12.5,
                  color: SupportWorkColors.textSecondary,
                  height: 1.4,
                ),
        ),
        trailing: Icon(
          Icons.chevron_right_rounded,
          color: isDark
              ? ReviewHudColors.textMuted
              : SupportWorkColors.textMuted,
        ),
        onTap: () => _open(context, order),
      ),
    );
  }
}

class CustomerDossierTickets extends StatelessWidget {
  const CustomerDossierTickets({
    super.key,
    required this.userId,
    required this.repository,
    required this.isAdmin,
  });
  final String userId;
  final CustomerDossierRepository repository;
  final bool isAdmin;
  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return CustomerDossierList<SupportTicket>(
      load: (offset) => repository.tickets(userId, offset: offset),
      itemBuilder: (ticket) => ListTile(
        contentPadding: EdgeInsets.zero,
        leading: Icon(
          SupportTicketUi.statusIcon(ticket.status),
          color: SupportTicketUi.statusColor(ticket.status),
        ),
        title: Text(
          ticket.subject,
          style: isDark
              ? AppTextStyles.labelLarge.copyWith(color: ReviewHudColors.text)
              : SupportWorkText.sans(
                  fontSize: 13.5,
                  fontWeight: FontWeight.w600,
                  color: SupportWorkColors.text,
                ),
        ),
        subtitle: Text(
          '${SupportTicketUi.statusLabel(ticket.status)} · ${SupportTicketUi.dateTimeLabel(ticket.updatedAt)}',
          style: isDark
              ? AppTextStyles.bodySmall.copyWith(
                  color: ReviewHudColors.textSecondary,
                )
              : SupportWorkText.sans(
                  fontSize: 12,
                  color: SupportWorkColors.textSecondary,
                ),
        ),
        trailing: Icon(
          Icons.chevron_right_rounded,
          color: isDark
              ? ReviewHudColors.textMuted
              : SupportWorkColors.textMuted,
        ),
        onTap: () {
          final router = GoRouter.of(context);
          if (ModalRoute.of(context) is PopupRoute) Navigator.pop(context);
          router.push(
            (isAdmin ? '/admin-ticket/' : '/support-ticket/') + ticket.id,
          );
        },
      ),
    );
  }
}
