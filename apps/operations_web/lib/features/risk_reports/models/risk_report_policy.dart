import 'risk_report.dart';

class RiskReportPolicy {
  const RiskReportPolicy._();

  static List<RiskStatus> allowedTransitions({
    required RiskStatus status,
    required RiskSeverity severity,
    required bool isAdmin,
    RiskInterventionState? interventionState,
  }) {
    if (interventionState == RiskInterventionState.returnRequired ||
        interventionState == RiskInterventionState.handoffRequired) {
      return const [];
    }

    final transitions = switch (status) {
      RiskStatus.open => [RiskStatus.investigating],
      RiskStatus.resolved || RiskStatus.dismissed => [RiskStatus.investigating],
      _ => [RiskStatus.resolved],
    };

    return transitions;
  }

  static bool requiresResolution(RiskStatus status) => status.isClosed;

  static bool hasPendingOrderWork(
    RiskReport report,
    RiskInterventionState? interventionState,
  ) =>
      !report.status.isClosed &&
      interventionState != null &&
      (interventionState == RiskInterventionState.returnRequired ||
          interventionState == RiskInterventionState.handoffRequired ||
          report.order.status == 'risk_hold' ||
          hasInlineFirstAction(
            orderStatus: report.order.status,
            interventionState: interventionState,
          ));

  static bool hasInlineFirstAction({
    required String orderStatus,
    RiskInterventionState? interventionState,
  }) {
    if (interventionState != RiskInterventionState.awaitingTriage) return false;
    return orderStatus == 'assigned' ||
        orderStatus == 'picking_up' ||
        orderStatus == 'delivering';
  }
}
