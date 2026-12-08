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

typedef SupportSectionCounts = ({int pendingReturns, int pendingReviews});

abstract interface class SupportSectionCountsRepository {
  Stream<SupportSectionCounts> watchSectionCounts();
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

class SupabaseSupportSectionCountsRepository
    implements SupportSectionCountsRepository {
  const SupabaseSupportSectionCountsRepository(this.client);
  final SupabaseClient client;

  @override
  Stream<SupportSectionCounts> watchSectionCounts() async* {
    yield await _fetchCounts();
    yield* client
        .from('order_returns')
        .stream(primaryKey: ['id'])
        .asyncMap((_) => _fetchCounts());
  }

  Future<SupportSectionCounts> _fetchCounts() async {
    var pendingReturns = 0;
    var pendingReviews = 0;
    try {
      final returnRows = await client
          .from('order_returns')
          .select('id')
          .inFilter('status', ['approved', 'returning'])
          .limit(100);
      pendingReturns = (returnRows as List).length;
    } catch (_) {
      // Keep badge silent on transient network/permission issues.
    }
    try {
      final reviewResult = await client.rpc(
        'list_support_review_cases',
        params: const {'p_scope': 'pending', 'p_limit': 1, 'p_offset': 0},
      );
      if (reviewResult is Map && reviewResult['scopes'] is Map) {
        final scopes = reviewResult['scopes'] as Map;
        final raw = scopes['pending'] ?? scopes['active'] ?? scopes['open'];
        if (raw is num) pendingReviews = raw.toInt();
      }
    } catch (_) {
      // Keep badge silent on transient network/permission issues.
    }
    return (pendingReturns: pendingReturns, pendingReviews: pendingReviews);
  }
}
