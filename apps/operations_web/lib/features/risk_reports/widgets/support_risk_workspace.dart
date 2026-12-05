import 'package:flutter/material.dart';
import 'package:giaohang_design/giaohang_design.dart';

import '../../support_reviews/twin/review_hud_theme.dart';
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

  @override
  State<SupportRiskWorkspace> createState() => _SupportRiskWorkspaceState();
}

class _SupportRiskWorkspaceState extends State<SupportRiskWorkspace> {
  final _conversationKey = GlobalKey();

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final operation = widget.operation;
    final conversation = widget.conversation == null
        ? null
        : KeyedSubtree(key: _conversationKey, child: widget.conversation!);

    return LayoutBuilder(
      builder: (context, constraints) {
        final useDesktopSplit = isDark && constraints.maxWidth >= 820;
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
    final sideWidth = (maxWidth * 0.37).clamp(320.0, 420.0);
    final hasOrderSideData =
        widget.contactHub != null || widget.verification != null;

    final primaryColumn = Column(
      key: const Key('risk-workspace-primary-column'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: AppSpacing.md,
      children: [
        widget.summary,
        ?widget.resolution,
        ?operation,
        if (conversation != null)
          _HudSectionCard(
            key: const Key('risk-conversation-section'),
            title: RiskReportStrings.conversationTab,
            icon: Icons.forum_outlined,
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
            initiallyExpanded: true,
            child: widget.orderDetails,
          ),
      ],
    );

    final sideColumn = Column(
      key: const Key('risk-workspace-side-column'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: AppSpacing.md,
      children: [
        ?widget.contactHub,
        ?widget.verification,
        if (hasOrderSideData)
          SupportRiskDetailsSection(
            key: const Key('risk-order-details-section'),
            title: RiskReportStrings.orderAndContacts,
            icon: Icons.inventory_2_outlined,
            initiallyExpanded: true,
            child: widget.orderDetails,
          ),
        SupportRiskDetailsSection(
          key: const Key('risk-history-section'),
          title: RiskReportStrings.handlingHistory,
          icon: Icons.history_rounded,
          initiallyExpanded: true,
          child: widget.history,
        ),
      ],
    );

    return Align(
      alignment: Alignment.topCenter,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 1440),
        child: Row(
          key: const Key('risk-desktop-split-layout'),
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(child: primaryColumn),
            const SizedBox(width: AppSpacing.lg),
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
      color: ReviewHudColors.surface,
      borderRadius: AppRadius.lg,
      border: Border.all(color: ReviewHudColors.border),
    ),
    clipBehavior: Clip.antiAlias,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Container(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.lg,
            vertical: AppSpacing.md,
          ),
          decoration: const BoxDecoration(
            color: ReviewHudColors.surfaceStrong,
            border: Border(
              bottom: BorderSide(color: ReviewHudColors.borderSubtle),
            ),
          ),
          child: Row(
            children: [
              Icon(icon, size: 17, color: ReviewHudColors.cyan),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: Text(
                  title,
                  style: AppTextStyles.labelMedium.copyWith(
                    color: ReviewHudColors.cyan,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
        ),
        Padding(padding: const EdgeInsets.all(AppSpacing.lg), child: child),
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
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Container(
      decoration: BoxDecoration(
        color: isDark ? ReviewHudColors.surface : AppColors.bgCard,
        borderRadius: AppRadius.lg,
        border: Border.all(
          color: isDark ? ReviewHudColors.border : AppColors.border,
        ),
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
          iconColor: isDark ? ReviewHudColors.cyan : AppColors.accent,
          collapsedIconColor: isDark
              ? ReviewHudColors.textSecondary
              : AppColors.textSecondary,
          leading: Icon(
            widget.icon,
            color: isDark ? ReviewHudColors.cyan : AppColors.textSecondary,
          ),
          title: Text(
            widget.title,
            style: AppTextStyles.labelMedium.copyWith(
              color: isDark ? ReviewHudColors.text : null,
            ),
          ),
          childrenPadding: const EdgeInsets.all(AppSpacing.lg),
          children: [widget.child],
        ),
      ),
    );
  }
}
