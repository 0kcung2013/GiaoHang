import 'package:supabase_flutter/supabase_flutter.dart';

import '../../support/data/case_pagination.dart';
import '../../support/data/support_ticket_repository.dart';
import '../../support/models/support_ticket.dart';
import '../../support_orders/data/support_order_selection.dart';
import '../constants/support_returns_strings.dart';
import '../models/support_return_record.dart';

abstract interface class SupportReturnsRepository {
  Future<List<SupportReturnRecord>> fetchReturns();
  Future<void> createDispute(SupportTicketDraft draft);
}

class SupabaseSupportReturnsRepository implements SupportReturnsRepository {
  SupabaseSupportReturnsRepository(this._client);
  final SupabaseClient _client;

  @override
  Future<List<SupportReturnRecord>> fetchReturns() async {
    final rows = await readCasePages((afterId) async {
      var query = _client.from('order_returns').select('''
        *, driver:users!order_returns_driver_id_fkey(full_name),
        order:orders!order_returns_order_id_fkey!inner(
          $supportOrderSelection,
          tickets:support_tickets!support_tickets_order_id_fkey(
            ${SupabaseSupportTicketRepository.selection}
          )
        )
      ''');
      if (afterId != null) query = query.gt('id', afterId);
      return query.order('id').limit(100);
    });
    final result = rows.map(SupportReturnRecord.fromJson).toList();
    result.sort((a, b) {
      final priority = (a.openDisputes.isEmpty ? 1 : 0).compareTo(
        b.openDisputes.isEmpty ? 1 : 0,
      );
      return priority != 0
          ? priority
          : b.mission.updatedAt.compareTo(a.mission.updatedAt);
    });
    return result;
  }

  @override
  Future<void> createDispute(SupportTicketDraft draft) async {
    final actor = _client.auth.currentUser?.id;
    if (actor == null ||
        draft.orderId == null ||
        draft.subject != SupportReturnsStrings.disputeSubject) {
      throw StateError('Invalid return dispute');
    }
    // Existing ticket insert enforces staff permissions and preserves audit.
    await SupabaseSupportTicketRepository(_client).createTicket(draft, actor);
  }
}
