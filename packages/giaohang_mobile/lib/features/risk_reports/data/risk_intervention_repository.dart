import 'package:giaohang_domain/giaohang_domain.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

abstract interface class RiskInterventionRepository {
  Future<List<RiskIntervention>> fetchForOrder(String orderId);
  Stream<List<RiskIntervention>> watchForOrder(String orderId);
  Future<void> confirmCustodyResolved(String reportId, {String? note});
}

class SupabaseRiskInterventionRepository implements RiskInterventionRepository {
  SupabaseRiskInterventionRepository({SupabaseClient? client})
    : _client = client ?? Supabase.instance.client;

  final SupabaseClient _client;

  @override
  Future<List<RiskIntervention>> fetchForOrder(String orderId) async {
    final rows = await _client
        .from('risk_report_interventions')
        .select()
        .eq('order_id', orderId)
        .limit(20);
    return rows.map(RiskIntervention.fromJson).toList();
  }

  @override
  Stream<List<RiskIntervention>> watchForOrder(String orderId) {
    return _client
        .from('risk_report_interventions')
        .stream(primaryKey: ['risk_report_id'])
        .eq('order_id', orderId)
        .map((rows) => rows.map(RiskIntervention.fromJson).toList());
  }

  @override
  Future<void> confirmCustodyResolved(String reportId, {String? note}) async {
    await _client.rpc(
      'confirm_risk_custody_resolved',
      params: {'p_report_id': reportId, 'p_note': note},
    );
  }
}

RiskIntervention? selectCurrentRiskInterventionForDriver(
  Iterable<RiskIntervention> values, {
  DateTime? assignmentAcceptedAt,
}) {
  // Lọc trước khi xếp ưu tiên để thu hồi cũ không che chỉ dẫn hiện tại.
  final interventions = values.where((intervention) {
    final releasedAt = intervention.driverReleasedAt;
    return assignmentAcceptedAt == null ||
        releasedAt == null ||
        !releasedAt.isBefore(assignmentAcceptedAt);
  }).toList();
  if (interventions.isEmpty) return null;
  interventions.sort(
    (left, right) =>
        _driverPriority(right.state).compareTo(_driverPriority(left.state)),
  );
  return interventions.first;
}

int _driverPriority(RiskInterventionState state) => switch (state) {
  RiskInterventionState.returnRequired ||
  RiskInterventionState.handoffRequired => 5,
  RiskInterventionState.heldBeforePickup || RiskInterventionState.released => 4,
  RiskInterventionState.awaitingTriage => 2,
  _ => 0,
};
