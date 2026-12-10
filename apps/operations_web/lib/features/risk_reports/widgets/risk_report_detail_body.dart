import 'package:flutter/material.dart';
import 'package:giaohang_design/giaohang_design.dart';
import 'package:giaohang_domain/giaohang_domain.dart' show ReturnApprovalDraft;

import '../data/risk_report_repository.dart';
import '../constants/risk_report_strings.dart';
import '../models/risk_message_evidence.dart';
import '../models/risk_report.dart';
import '../models/risk_report_policy.dart';
import 'risk_case_conversation.dart';
import 'risk_call_verification_card.dart';
import 'risk_contact_hub_card.dart';
import 'risk_intervention_panel.dart';
import 'risk_message_evidence_section.dart';
import 'risk_report_detail_content.dart';
import 'risk_report_evidence_card.dart';
import 'risk_reporter_profile_card.dart';
import 'risk_related_parties.dart';
import 'risk_case_overview.dart';
import 'support_risk_workspace.dart';
import '../../support/widgets/support_order_context.dart';
import '../../support/widgets/support_linked_tickets.dart';
import '../../support_orders/widgets/support_order_information.dart';

class RiskReportDetailBody extends StatelessWidget {
  const RiskReportDetailBody({
    required this.report,
    required this.currentUserId,
    required this.intervention,
    required this.notes,
    required this.attachments,
    required this.messageEvidence,
    required this.availableMessages,
    required this.evidenceLoading,
    required this.attachingEvidence,
    required this.onAttachEvidence,
    required this.caseMessages,
    required this.canReply,
    required this.onSendMessage,
    required this.events,
    required this.onHoldBeforePickup,
    required this.onDecision,
    required this.onApproveReturn,
    required this.onConfirmCustody,
    required this.onResumeOrder,
    required this.onAddNote,
    this.claimOnReply = false,
    this.submitting = false,
    this.showOrderContext = false,
    this.showOrderJourney = true,
    this.workbenchLayout = false,
    super.key,
  });

  final RiskReport report;
  final String currentUserId;
  final RiskIntervention? intervention;
  final List<RiskReportNote> notes;
  final List<RiskReportAttachmentView>? attachments;
  final List<RiskMessageEvidence>? messageEvidence;
  final List<RiskOrderMessage> availableMessages;
  final bool evidenceLoading;
  final bool attachingEvidence;
  final Future<void> Function(List<String>) onAttachEvidence;
  final List<CaseMessage>? caseMessages;
  final bool canReply;
  final RiskMessageSender onSendMessage;
  final bool claimOnReply;
  final bool submitting;
  final List<RiskReportEvent>? events;
  final Future<void> Function() onHoldBeforePickup;
  final RiskDecisionCallback onDecision;
  final Future<void> Function(ReturnApprovalDraft draft)? onApproveReturn;
  final Future<void> Function() onConfirmCustody;
  final Future<void> Function() onResumeOrder;
  final Future<void> Function(String body) onAddNote;
  final bool showOrderContext;
  final bool showOrderJourney;
  final bool workbenchLayout;

  @override
  Widget build(BuildContext context) {
    final hasConversation =
        report.reporterRole == RiskReporterRole.customer ||
        report.reporterRole == RiskReporterRole.driver;
    final canManage =
        !report.status.isClosed &&
        (report.assignedTo == null || report.assignedTo == currentUserId);
    final preferOperation =
        canManage &&
        RiskReportPolicy.hasPendingOrderWork(report, intervention?.state);

    return SingleChildScrollView(
      padding: const EdgeInsets.all(AppSpacing.lg),
      child: SupportRiskWorkspace(
        workbenchLayout: workbenchLayout,
        summary: RiskReportSummary(report: report),
        preferOperation: preferOperation,
        preferConversation: canReply,
        resolution: (report.resolution ?? '').isEmpty
            ? null
            : RiskResolutionBlock(text: report.resolution!),
        evidence: report.isSystemIncident
            ? null
            : RiskReportEvidenceCard(
                report: report,
                attachments: attachments,
                showJourney: showOrderJourney,
              ),
        contactHub: report.isSystemIncident
            ? null
            : RiskContactHubCard(report: report),
        verification: report.isSystemIncident
            ? null
            : RiskCallVerificationCard(
                key: ValueKey(report.id),
                report: report,
                enabled:
                    !report.status.isClosed &&
                    (report.assignedTo == null ||
                        report.assignedTo == currentUserId),
              ),
        operation: intervention == null
            ? null
            : RiskInterventionPanel(
                report: report,
                intervention: intervention!,
                orderStatus: report.order.status,
                showInternalNotes: false,
                submitting: submitting,
                canManage: canManage,
                managementBlockedMessage: report.status.isClosed
                    ? RiskReportStrings.reportClosed
                    : 'Hồ sơ đang do ${report.assignedToName ?? 'một nhân viên khác'} phụ trách.',
                onHoldBeforePickup: onHoldBeforePickup,
                onDecision: onDecision,
                onApproveReturn: onApproveReturn,
                onConfirmCustody: onConfirmCustody,
                onResumeOrder: onResumeOrder,
                onAddNote: onAddNote,
              ),
        conversation: !hasConversation
            ? null
            : RiskCaseConversation(
                publicRecipient: report.reporterRole == RiskReporterRole.driver
                    ? 'tài xế'
                    : 'khách hàng',
                recipientName: report.reporterName,
                allowInternal: false,
                messages: caseMessages
                    ?.where((message) => !message.isInternal)
                    .toList(),
                currentUserId: currentUserId,
                canReply: canReply,
                claimOnReply: claimOnReply,
                submitting: submitting,
                lockedMessage: report.status.isClosed
                    ? RiskReportStrings.reportClosed
                    : report.assignedTo != null &&
                          report.assignedTo != currentUserId
                    ? RiskReportStrings.assignedToOther
                    : null,
                onSend: onSendMessage,
              ),
        orderDetails: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            RiskReporterProfileCard(report: report),
            if (!report.isSystemIncident) ...[
              const SizedBox(height: AppSpacing.lg),
              RiskRelatedParties(report: report),
            ],
            if (!report.isSystemIncident && !showOrderContext) ...[
              const SizedBox(height: AppSpacing.lg),
              SupportOrderInformation(order: report.order),
            ],
            const SizedBox(height: AppSpacing.lg),
            RiskCaseOverview(report: report),
            if (showOrderContext) SupportLinkedTickets(riskReportId: report.id),
            if (showOrderContext && !report.isSystemIncident)
              SupportOrderContext(orderId: report.orderId),
          ],
        ),
        history: RiskEventTimeline(events: events),
        messageEvidence: report.isSystemIncident
            ? null
            : SupportRiskDetailsSection(
                title: 'Tin nhắn bằng chứng (${messageEvidence?.length ?? 0})',
                initiallyExpanded: messageEvidence?.isNotEmpty ?? false,
                icon: Icons.fact_check_outlined,
                child: RiskMessageEvidenceSection(
                  evidence: messageEvidence ?? const [],
                  availableMessages: availableMessages,
                  loading: evidenceLoading,
                  attaching: attachingEvidence,
                  onAttach: onAttachEvidence,
                ),
              ),
      ),
    );
  }
}
