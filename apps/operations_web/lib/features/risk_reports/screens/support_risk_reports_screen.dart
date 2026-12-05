import 'package:flutter/material.dart';

import '../../support/demo/support_sample_button.dart';
import '../../support/widgets/support_workspace_scaffold.dart';

import 'risk_reports_view.dart';

class SupportRiskReportsScreen extends StatelessWidget {
  const SupportRiskReportsScreen({this.initialReportId, super.key});

  final String? initialReportId;

  @override
  Widget build(BuildContext context) {
    return SupportWorkspaceScaffold(
      activeSection: SupportWorkspaceSection.risks,
      body: RiskReportsView(
        isAdmin: false,
        initialReportId: initialReportId,
        showSampleInQueue: showSamplesInLocalQueue,
      ),
    );
  }
}
