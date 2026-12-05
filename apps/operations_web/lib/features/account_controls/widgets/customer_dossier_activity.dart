import 'package:flutter/material.dart';
import 'package:giaohang_design/giaohang_design.dart';
import 'package:go_router/go_router.dart';

import '../../support/models/support_ticket.dart';
import '../../support/utils/support_ticket_ui.dart';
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
    try {
      final detail = await repository.order(order.id);
      if (!context.mounted) return;
      await showSupportOrderDetailDialog(
        context,
        order: detail,
        repository: orderRepository,
        asPanel: isDark,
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
          style: AppTextStyles.labelLarge.copyWith(
            color: isDark ? ReviewHudColors.cyan : AppColors.textPrimary,
          ),
        ),
        subtitle: Text(
          '${SupportOrderUi.statusLabel(order.status)}\n${order.pickupAddress}\n${order.deliveryAddress}',
          style: AppTextStyles.bodySmall.copyWith(
            color: isDark
                ? ReviewHudColors.textSecondary
                : AppColors.textSecondary,
          ),
        ),
        trailing: Icon(
          Icons.chevron_right_rounded,
          color: isDark ? ReviewHudColors.textMuted : null,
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
          style: AppTextStyles.labelLarge.copyWith(
            color: isDark ? ReviewHudColors.text : AppColors.textPrimary,
          ),
        ),
        subtitle: Text(
          '${SupportTicketUi.statusLabel(ticket.status)} · ${SupportTicketUi.dateTimeLabel(ticket.updatedAt)}',
          style: AppTextStyles.bodySmall.copyWith(
            color: isDark
                ? ReviewHudColors.textSecondary
                : AppColors.textSecondary,
          ),
        ),
        trailing: Icon(
          Icons.chevron_right_rounded,
          color: isDark ? ReviewHudColors.textMuted : null,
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
