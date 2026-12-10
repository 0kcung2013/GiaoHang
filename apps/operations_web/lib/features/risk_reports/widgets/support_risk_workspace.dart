import 'package:flutter/material.dart';
import 'package:giaohang_design/giaohang_design.dart';

import '../../support/widgets/support_work_theme.dart';
import '../constants/risk_report_strings.dart';

class SupportRiskWorkspace extends StatefulWidget {
  const SupportRiskWorkspace({
    required this.summary,
    required this.orderDetails,
    required this.history,
    required this.preferOperation,
    required this.preferConversation,
    this.operation,
    this.conversation,
    this.evidence,
    this.contactHub,
    this.verification,
    this.messageEvidence,
    this.resolution,
    this.workbenchLayout = false,
    super.key,
  });

  final Widget summary;
  final Widget? operation;
  final Widget? conversation;
  final Widget? evidence;
  final Widget? contactHub;
  final Widget? verification;
  final Widget orderDetails;
  final Widget history;
  final Widget? messageEvidence;
  final Widget? resolution;
  final bool preferOperation;
  final bool preferConversation;
  final bool workbenchLayout;

  @override
  State<SupportRiskWorkspace> createState() => _SupportRiskWorkspaceState();
}

class _SupportRiskWorkspaceState extends State<SupportRiskWorkspace> {
  final _conversationKey = GlobalKey();

  @override
  Widget build(BuildContext context) {
    final isDark = isSupportWorkSurface(context);
    final operation = widget.operation;
    final conversation = widget.conversation == null
        ? null
        : KeyedSubtree(key: _conversationKey, child: widget.conversation!);

    return LayoutBuilder(
      builder: (context, constraints) {
        final useDesktopSplit =
            (widget.workbenchLayout || isDark) && constraints.maxWidth >= 820;
        if (useDesktopSplit) {
          return _buildDesktopHudWorkspace(
            maxWidth: constraints.maxWidth,
            operation: operation,
            conversation: conversation,
          );
        }
        return _buildSingleColumnWorkspace(
          operation: operation,
          conversation: conversation,
        );
      },
    );
  }

  Widget _buildDesktopHudWorkspace({
    required double maxWidth,
    required Widget? operation,
    required Widget? conversation,
  }) {
    final sideWidth = (maxWidth * 0.34).clamp(300.0, 380.0);
    final hasOrderSideData =
        widget.contactHub != null || widget.verification != null;

    final primaryColumn = Column(
      key: const Key('risk-workspace-primary-column'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 12,
      children: [
        widget.summary,
        ?widget.resolution,
        ?operation,
        if (conversation != null)
          KeyedSubtree(
            key: const Key('risk-conversation-section'),
            child: conversation,
          ),
        if (widget.evidence != null)
          _HudSectionCard(
            key: const Key('risk-evidence-section'),
            title: 'Lộ trình & Bằng chứng',
            icon: Icons.route_outlined,
            child: widget.evidence!,
          ),
        ?widget.messageEvidence,
        if (!hasOrderSideData)
          SupportRiskDetailsSection(
            key: const Key('risk-order-details-section'),
            title: RiskReportStrings.orderAndContacts,
            icon: Icons.inventory_2_outlined,
            initiallyExpanded: false,
            child: widget.orderDetails,
          ),
      ],
    );

    final sideColumn = Column(
      key: const Key('risk-workspace-side-column'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 12,
      children: [
        ?widget.contactHub,
        if (widget.verification != null)
          SupportRiskDetailsSection(
            key: const Key('risk-verification-section'),
            title: RiskReportStrings.callVerification,
            icon: Icons.phone_in_talk_outlined,
            initiallyExpanded: false,
            child: widget.verification!,
          ),
        if (hasOrderSideData)
          SupportRiskDetailsSection(
            key: const Key('risk-order-details-section'),
            title: RiskReportStrings.orderAndContacts,
            icon: Icons.inventory_2_outlined,
            initiallyExpanded: false,
            child: widget.orderDetails,
          ),
        SupportRiskDetailsSection(
          key: const Key('risk-history-section'),
          title: RiskReportStrings.handlingHistory,
          icon: Icons.history_rounded,
          initiallyExpanded: false,
          child: widget.history,
        ),
      ],
    );

    return Align(
      alignment: Alignment.topCenter,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 1320),
        child: Row(
          key: const Key('risk-desktop-split-layout'),
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(child: primaryColumn),
            const SizedBox(width: 14),
            SizedBox(width: sideWidth, child: sideColumn),
          ],
        ),
      ),
    );
  }

  Widget _buildSingleColumnWorkspace({
    required Widget? operation,
    required Widget? conversation,
  }) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    spacing: AppSpacing.md,
    children: [
      widget.summary,
      ?widget.resolution,
      if (widget.preferOperation) ?operation,
      if (conversation != null)
        if (widget.preferConversation && !widget.preferOperation)
          conversation
        else
          SupportRiskDetailsSection(
            key: const Key('risk-conversation-section'),
            title: RiskReportStrings.conversationTab,
            icon: Icons.forum_outlined,
            maintainState: true,
            child: conversation,
          ),
      SupportRiskDetailsSection(
        key: const Key('risk-reference-section'),
        title: RiskReportStrings.referenceDetails,
        icon: Icons.fact_check_outlined,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: AppSpacing.md,
          children: [
            if (!widget.preferOperation) ?operation,
            ?widget.evidence,
            ?widget.messageEvidence,
            ?widget.contactHub,
            ?widget.verification,
            SupportRiskDetailsSection(
              title: RiskReportStrings.orderAndContacts,
              icon: Icons.inventory_2_outlined,
              child: widget.orderDetails,
            ),
            SupportRiskDetailsSection(
              title: RiskReportStrings.handlingHistory,
              icon: Icons.history_rounded,
              child: widget.history,
            ),
          ],
        ),
      ),
    ],
  );
}

class _HudSectionCard extends StatelessWidget {
  const _HudSectionCard({
    required this.title,
    required this.icon,
    required this.child,
    super.key,
  });

  final String title;
  final IconData icon;
  final Widget child;

  @override
  Widget build(BuildContext context) => Container(
    decoration: BoxDecoration(
      color: SupportWorkColors.panel,
      borderRadius: SupportWorkRadius.modalBorder,
      border: Border.all(color: SupportWorkColors.border),
      boxShadow: SupportWorkColors.cardShadow,
    ),
    clipBehavior: Clip.antiAlias,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
          decoration: const BoxDecoration(
            color: SupportWorkColors.panel,
            border: Border(bottom: BorderSide(color: SupportWorkColors.border)),
          ),
          child: Row(
            children: [
              Icon(icon, size: 16, color: SupportWorkColors.textSecondary),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  title,
                  style: SupportWorkText.sans(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w700,
                    color: SupportWorkColors.text,
                  ),
                ),
              ),
            ],
          ),
        ),
        Padding(padding: const EdgeInsets.all(14), child: child),
      ],
    ),
  );
}

class SupportRiskDetailsSection extends StatefulWidget {
  const SupportRiskDetailsSection({
    required this.title,
    required this.icon,
    required this.child,
    this.initiallyExpanded = false,
    this.maintainState = false,
    super.key,
  });

  final String title;
  final IconData icon;
  final Widget child;
  final bool initiallyExpanded;
  final bool maintainState;

  @override
  State<SupportRiskDetailsSection> createState() =>
      _SupportRiskDetailsSectionState();
}

class _SupportRiskDetailsSectionState extends State<SupportRiskDetailsSection> {
  final _storage = PageStorageBucket();

  @override
  Widget build(BuildContext context) {
    final isDark = isSupportWorkSurface(context);
    return Container(
      decoration: BoxDecoration(
        color: isDark ? SupportWorkColors.panel : AppColors.bgCard,
        borderRadius: isDark ? SupportWorkRadius.modalBorder : AppRadius.lg,
        border: Border.all(
          color: isDark ? SupportWorkColors.border : AppColors.border,
        ),
        boxShadow: isDark ? SupportWorkColors.cardShadow : null,
      ),
      clipBehavior: Clip.antiAlias,
      // The expansion state and nested scrollables must not inherit the
      // enclosing list's PageStorageKey.
      child: PageStorage(
        bucket: _storage,
        child: ExpansionTile(
          initiallyExpanded: widget.initiallyExpanded,
          maintainState: widget.maintainState,
          shape: const Border(),
          collapsedShape: const Border(),
          iconColor: isDark ? SupportWorkColors.textSecondary : AppColors.accent,
          collapsedIconColor: isDark
              ? SupportWorkColors.textMuted
              : AppColors.textSecondary,
          leading: Icon(
            widget.icon,
            size: 18,
            color: isDark
                ? SupportWorkColors.textSecondary
                : AppColors.textSecondary,
          ),
          title: Text(
            widget.title,
            style: isDark
                ? SupportWorkText.sans(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w700,
                    color: SupportWorkColors.text,
                  )
                : AppTextStyles.labelMedium,
          ),
          tilePadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 2),
          childrenPadding: const EdgeInsets.fromLTRB(14, 0, 14, 14),
          children: [widget.child],
        ),
      ),
    );
  }
}
