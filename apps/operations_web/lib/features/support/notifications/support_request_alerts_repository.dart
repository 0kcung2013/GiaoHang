import 'package:supabase_flutter/supabase_flutter.dart';

import '../../risk_reports/data/risk_report_selection.dart';
import '../../risk_reports/models/risk_report.dart';
import '../models/support_ticket.dart';
import '../data/support_ticket_repository.dart';

abstract interface class SupportRequestAlertsRepository {
  Stream<List<SupportTicket>> watchOpenRequests();
}

abstract interface class SupportRiskAlertsRepository {
  Stream<List<RiskReport>> watchOpenRiskReports();
}

class SupabaseSupportRequestAlertsRepository
    implements SupportRequestAlertsRepository {
  const SupabaseSupportRequestAlertsRepository(this.client);
  final SupabaseClient client;

  @override
  Stream<List<SupportTicket>> watchOpenRequests() => client
      .from('support_tickets')
      .stream(primaryKey: ['id'])
      .order('created_at', ascending: false)
      // Keep status-changing UPDATE events so accepted cases leave the inbox.
      // Read the existing conversation summary as well: a requester replying
      // to an automatic notice must surface as work even after another system
      // message. No notification or ticket rows are changed here.
      .asyncMap((_) => SupabaseSupportTicketRepository(client).fetchTickets());
}

class SupabaseSupportRiskAlertsRepository
    implements SupportRiskAlertsRepository {
  const SupabaseSupportRiskAlertsRepository(this.client);
  final SupabaseClient client;

  @override
  Stream<List<RiskReport>> watchOpenRiskReports() => client
      .from('risk_reports')
      .stream(primaryKey: ['id'])
      .order('created_at', ascending: false)
      .asyncMap((_) async {
        final rows = await client
            .from('risk_reports')
            .select(riskReportSelection)
            .eq('status', 'open')
            .isFilter('assigned_to', null)
            .order('created_at', ascending: false)
            .limit(50);
        return List<Map<String, dynamic>>.from(
          rows,
        ).map(RiskReport.fromJson).toList();
      });
}
