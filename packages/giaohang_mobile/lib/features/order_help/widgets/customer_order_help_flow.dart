import 'package:flutter/material.dart';
import 'package:giaohang_domain/giaohang_domain.dart';

import '../../../core/models/order_model.dart';
import '../../../core/utils/customer_order_feedback_window.dart';
import '../../risk_reports/data/participant_risk_report_query_repository.dart';
import '../../risk_reports/data/risk_report_repository.dart';
import '../../risk_reports/widgets/risk_report_sheet.dart';
import '../data/customer_support_ticket_repository.dart';
import '../models/order_help_option.dart';
import '../models/order_help_receipt.dart';
import 'order_help_category_sheet.dart';
import 'order_help_receipt_sheet.dart';
import 'support_chat/support_chat_sheet.dart';

Future<bool> showCustomerOrderHelpFlow(
  BuildContext context, {
  required OrderModel order,
  OrderHelpOption? initialOption,
  ParticipantSupportTicketRepository? supportRepository,
  ParticipantRiskReportRepository? riskCommandRepository,
  ParticipantRiskReportQueryRepository? riskQueryRepository,
}) async {
  final delivered = order.status == 'delivered';
  final option =
      initialOption ??
      await showOrderHelpCategorySheet(
        context,
        options: delivered
            ? [customerMissingDeliveryOption, ...customerOrderHelpOptions]
            : customerOrderHelpOptions,
      );
  if (option == null || !context.mounted) return false;
  if (!delivered && option == customerMissingDeliveryOption) return false;
  if (delivered &&
      !CustomerOrderFeedbackWindow.isOpen(order.actualDeliveredAt)) {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text(CustomerOrderFeedbackWindow.expiredMessage)),
    );
    return false;
  }

  if (option.channel == OrderHelpChannel.support) {
    final support =
        supportRepository ?? SupabaseParticipantSupportTicketRepository();
    final existing = await _findExistingSupport(support, order, option.label);
    if (!context.mounted) return false;
    final ticket = await showParticipantSupportChatSheet(
      context,
      requesterId: order.customerId,
      requesterRole: 'customer',
      orderId: order.id,
      orderCode: order.trackingCode,
      subject: option.label,
      priority: option.priority,
      repository: support,
      initialTicket: existing,
    );
    return ticket != null;
  }

  final riskQuery =
      riskQueryRepository ?? SupabaseParticipantRiskReportQueryRepository();
  OrderHelpReceipt? receipt;
  final existing = await riskQuery.findActive(order.id, option.category);
  if (!context.mounted) return false;
  if (existing != null) {
    receipt = OrderHelpReceipt(
      id: existing.id,
      type: OrderHelpRecordType.riskReport,
      riskStatus: existing.status,
      created: false,
    );
  } else {
    final result = await showRiskReportSheet(
      context,
      order: order,
      role: RiskReporterRole.customer,
      initialCategory: option.category,
      repository:
          riskCommandRepository ?? SupabaseParticipantRiskReportRepository(),
    );
    if (result != null) {
      receipt = OrderHelpReceipt(
        id: result.reportId,
        type: OrderHelpRecordType.riskReport,
        riskStatus: result.status,
        created: true,
      );
    }
  }

  if (receipt == null || !context.mounted) return false;
  await showOrderHelpReceiptSheet(context, receipt);
  return true;
}

Future<SupportTicket?> _findExistingSupport(
  ParticipantSupportTicketRepository repository,
  OrderModel order,
  String subject,
) async {
  try {
    final tickets = await repository.fetchForOrder(order.id);
    for (final ticket in tickets) {
      if (ticket.requesterId == order.customerId &&
          !ticket.status.isClosed &&
          ticket.subject.trim() == subject) {
        return ticket;
      }
    }
  } catch (_) {
    // Không chặn người dùng tạo yêu cầu nếu bước dò trùng tạm thời thất bại.
  }
  return null;
}
