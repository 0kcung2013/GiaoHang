import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/models/notification_model.dart';
import '../../../core/services/notification_service.dart';
import '../../order_help/data/customer_support_ticket_repository.dart';
import '../../order_help/widgets/order_help_progress_sheet.dart';
import '../../risk_reports/data/participant_risk_report_query_repository.dart';
import '../../risk_reports/widgets/risk_chat_sheet.dart';

Future<bool> openNotificationCase(
  BuildContext context,
  NotificationModel notification,
) async {
  try {
    if (notification.supportTicketId != null) {
      final repository = SupabaseParticipantSupportTicketRepository();
      final ticket = await repository.fetchById(notification.supportTicketId!);
      if (!context.mounted) return false;
      await showSupportTicketProgressSheet(context, ticket, repository);
      return true;
    } else if (notification.riskReportId != null) {
      final repository = SupabaseParticipantRiskReportQueryRepository();
      final report = await repository.fetchById(notification.riskReportId!);
      if (!context.mounted) return false;
      final currentUserId = Supabase.instance.client.auth.currentUser?.id;
      if (notification.type == NotificationTypes.riskReportMessage &&
          currentUserId != null) {
        var orderCode = '';
        try {
          final orderRow = await Supabase.instance.client
              .from('orders')
              .select('tracking_code')
              .eq('id', report.orderId)
              .maybeSingle();
          orderCode = orderRow?['tracking_code']?.toString().trim() ?? '';
        } catch (_) {}
        if (!context.mounted) return false;
        await showParticipantRiskChatSheet(
          context,
          report: report,
          requesterId: currentUserId,
          orderCode: orderCode,
          repository: repository,
        );
        return true;
      }
      await showRiskReportProgressSheet(context, report, repository);
      return true;
    }
  } catch (_) {
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Không mở được hồ sơ. Vui lòng thử lại.')),
      );
    }
  }
  return false;
}
