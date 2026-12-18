import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:giaohang_design/giaohang_design.dart';
import 'package:giaohang_domain/giaohang_domain.dart' show SupportIssue;
import 'package:go_router/go_router.dart';

import '../../support_monitoring/models/monitoring_order_case.dart';
import '../../support_monitoring/widgets/monitoring_playbook_card.dart';
import '../../support_orders/widgets/support_order_information_components.dart';
import '../../support_reviews/twin/review_hud_theme.dart';
import '../constants/support_monitoring_strings.dart';
import '../constants/support_ticket_strings.dart';
import '../data/support_order_context_repository.dart';
import '../dialogs/support_simulated_call_dialog.dart';
import '../models/support_completion_context.dart';
import '../models/support_ticket.dart';
import '../utils/support_ticket_ui.dart';
import 'support_case_order_tools.dart';
import 'support_monitoring_journey_button.dart';
import 'support_monitoring_overview.dart';
import 'support_next_steps.dart';
import 'support_order_context.dart';
import 'support_work_order_lookup.dart';
import 'support_work_theme.dart';

class SupportTicketChatSidebar extends StatelessWidget {
  const SupportTicketChatSidebar({
    required this.ticket,
    this.showOrderContext = false,
    this.orderContextRepository,
    this.completion,
    this.completionLoading = false,
    this.completionError,
    this.onCheckCompletion,
    this.onOrderChanged,
    this.onOpenJourneyReplay,
    this.onSelectLinkedTicket,
    this.canConvertToRisk = false,
    this.onConvertToRisk,
    this.scrollController,
    this.automaticMonitoring,
    this.workQueue = false,
    this.orderLookup,
    this.monitoringTimeline,
    this.onStartManualIntervention,
    this.onSimulatedCall,
    super.key,
  });

  final SupportTicket ticket;
  final bool showOrderContext;
  final SupportOrderContextRepository? orderContextRepository;
  final SupportCompletionContext? completion;
  final bool completionLoading;
  final String? completionError;
  final VoidCallback? onCheckCompletion;
  final ValueChanged<String>? onOrderChanged;
  final ValueChanged<String>? onOpenJourneyReplay;
  final ValueChanged<String>? onSelectLinkedTicket;
  final bool canConvertToRisk;
  final VoidCallback? onConvertToRisk;
  final ScrollController? scrollController;
  final bool? automaticMonitoring;
  final bool workQueue;
  final SupportWorkOrderSearch? orderLookup;
  final Widget? monitoringTimeline;
  final VoidCallback? onStartManualIntervention;
  final ValueChanged<SupportCallTarget>? onSimulatedCall;

  @override
  Widget build(BuildContext context) {
    final darkHud =
        workQueue || Theme.of(context).brightness == Brightness.dark;
    final automatic = automaticMonitoring ?? ticket.isAutomaticMonitoringNotice;
    final nextSteps = SupportNextSteps(
      ticket: ticket,
      completion: completion,
      loading: completionLoading,
      error: completionError,
      onRetry: onCheckCompletion,
      darkHud: darkHud,
      collapsible: workQueue && !automatic,
      key: const ValueKey('support-work-next-steps'),
    );
    final orderId = ticket.orderId;
    final orderContext = showOrderContext && orderId != null
        ? SupportOrderContext(
            orderId: orderId,
            ticket: ticket,
            currentTicketId: ticket.id,
            subject: ticket.subject,
            repository: orderContextRepository,
            showOverviewCard: workQueue,
            showMiniGpsMap: workQueue && ticket.isMonitoring,
            showContactHub: workQueue && ticket.isMonitoring,
            onOrderChanged: onOrderChanged,
            onOpenJourneyReplay: onOpenJourneyReplay,
            onSelectLinkedTicket: onSelectLinkedTicket,
            onSimulatedCall: onSimulatedCall,
          )
        : null;
    final orderDetails = orderContext != null
        ? ExpansionTile(
            initiallyExpanded: automatic || workQueue,
            tilePadding: EdgeInsets.zero,
            iconColor: darkHud ? SupportWorkColors.cyan : null,
            collapsedIconColor: darkHud ? SupportWorkColors.textMuted : null,
            shape: const Border(),
            collapsedShape: const Border(),
            title: Text(
              SupportTicketStrings.orderDetails,
              style: AppTextStyles.labelMedium.copyWith(
                color: darkHud ? SupportWorkColors.text : null,
              ),
            ),
            children: [orderContext],
          )
        : null;
    final secondaryColor = darkHud
        ? SupportWorkColors.textSecondary
        : AppColors.textSecondary;
    final dividerColor = darkHud ? SupportWorkColors.border : AppColors.border;
    final orderReference = _InfoRow(
      icon: workQueue ? CupertinoIcons.cube_box : Icons.inventory_2_outlined,
      label: 'Đơn hàng',
      value: orderId == null
          ? 'Chưa gắn đơn'
          : ticket.trackingCode ?? '#${SupportTicketUi.shortId(orderId)}',
      darkHud: darkHud,
    );
    final assigneeValue = automatic
        ? SupportMonitoringStrings.handledBySystem
        : ticket.assignedTo == null
        ? SupportTicketStrings.unassigned
        : ticket.assignedToName ?? SupportTicketUi.shortId(ticket.assignedTo!);
    final assignee = _InfoRow(
      icon: workQueue
          ? CupertinoIcons.person_crop_circle_badge_checkmark
          : Icons.support_agent_rounded,
      label: 'Người phụ trách',
      value: assigneeValue,
      darkHud: darkHud,
    );
    final person = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: AppSpacing.md,
      children: [
        _PersonBlock(ticket: ticket, darkHud: darkHud, workQueue: workQueue),
        if (ticket.requesterPhone?.trim().isNotEmpty == true)
          _InfoRow(
            icon: workQueue ? CupertinoIcons.phone : Icons.phone_outlined,
            label: 'Số điện thoại người yêu cầu',
            value: ticket.requesterPhone!,
            darkHud: darkHud,
          ),
        if (ticket.requesterEmail?.trim().isNotEmpty == true)
          _InfoRow(
            icon: workQueue ? CupertinoIcons.mail : Icons.email_outlined,
            label: 'Email người yêu cầu',
            value: ticket.requesterEmail!,
            darkHud: darkHud,
          ),
      ],
    );
    final incidentLink = ticket.riskReportId == null
        ? null
        : OutlinedButton.icon(
            onPressed: () =>
                context.push('/support-case/${ticket.riskReportId}'),
            icon: Icon(
              workQueue ? CupertinoIcons.shield : Icons.shield_outlined,
              size: 16,
              color: workQueue ? SupportWorkColors.cyan : null,
            ),
            label: const Text('Mở sự cố liên quan'),
          );
    final resolution = ticket.resolution?.trim();

    if (workQueue) {
      final blocked =
          !automatic &&
          (completionError != null ||
              (completion?.blockers.isNotEmpty ?? false));
      final linkedOrder =
          orderContext ??
          SupportOrderInfoSection(
            title: SupportTicketStrings.orderDetails,
            icon: CupertinoIcons.cube_box,
            collapsible: true,
            child: orderReference,
          );
      final search = orderLookup;

      final requesterSummaryParts = [
        ticket.requesterName?.trim().isNotEmpty == true
            ? ticket.requesterName!.trim()
            : SupportTicketUi.requesterRoleLabel(ticket.requesterRole),
        if (ticket.requesterName?.trim().isNotEmpty == true)
          SupportTicketUi.requesterRoleLabel(ticket.requesterRole),
        if (ticket.requesterPhone?.trim().isNotEmpty == true)
          ticket.requesterPhone!.trim(),
      ];
      final requesterEntry = SupportCaseLookupEntry(
        key: const ValueKey('support-work-requester'),
        title: SupportTicketStrings.requester,
        icon: CupertinoIcons.person,
        summary: requesterSummaryParts.join(' · '),
        onOpen: () => showSupportCaseLookup(
          context,
          title: SupportTicketStrings.requester,
          subtitle: SupportTicketUi.requesterRoleLabel(ticket.requesterRole),
          content: (_) => SupportOrderInfoFacts(
            children: [
              SupportOrderInfoFact(
                label: 'Họ và tên',
                value:
                    ticket.requesterName ??
                    SupportTicketUi.shortId(ticket.requesterId),
              ),
              SupportOrderInfoFact(
                label: 'Vai trò',
                value: SupportTicketUi.requesterRoleLabel(ticket.requesterRole),
              ),
              SupportOrderInfoFact(
                label: 'Số điện thoại người yêu cầu',
                value: ticket.requesterPhone,
                mono: true,
              ),
              SupportOrderInfoFact(
                label: 'Email người yêu cầu',
                value: ticket.requesterEmail,
              ),
            ],
          ),
        ),
      );

      final caseSummary = ticket.priority == SupportTicketPriority.high
          ? '$assigneeValue · ${SupportTicketStrings.highPriority}'
          : assigneeValue;
      final caseInfoEntry = SupportCaseLookupEntry(
        key: const ValueKey('support-work-case-info'),
        title: SupportTicketStrings.caseInfo,
        icon: CupertinoIcons.doc_text,
        summary: caseSummary,
        onOpen: () => showSupportCaseLookup(
          context,
          title: SupportTicketStrings.caseInfo,
          subtitle: ticket.subject,
          content: (dialogContext) => Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: 12,
            children: [
              SupportOrderInfoFacts(
                children: [
                  SupportOrderInfoFact(
                    label: 'Người phụ trách',
                    value: assigneeValue,
                  ),
                  SupportOrderInfoFact(
                    label: 'Đơn hàng',
                    value: orderId == null
                        ? 'Chưa gắn đơn'
                        : ticket.trackingCode ??
                              '#${SupportTicketUi.shortId(orderId)}',
                    mono: orderId != null,
                  ),
                  SupportOrderInfoFact(
                    label: 'Mức ưu tiên',
                    value: ticket.priority == SupportTicketPriority.high
                        ? SupportTicketStrings.highPriority
                        : 'Bình thường',
                  ),
                  SupportOrderInfoFact(
                    label: 'Cập nhật gần nhất',
                    value: SupportTicketUi.dateTimeLabel(ticket.updatedAt),
                    mono: true,
                  ),
                ],
              ),
              if (ticket.priority == SupportTicketPriority.high)
                const Align(
                  alignment: AlignmentDirectional.centerStart,
                  child: SupportWorkTag(
                    icon: CupertinoIcons.flag_fill,
                    label: SupportTicketStrings.highPriority,
                    foreground: SupportWorkColors.error,
                    background: SupportWorkColors.errorSoft,
                    border: SupportWorkColors.errorBorder,
                  ),
                ),
              if (ticket.isMonitoring && orderId != null)
                SupportMonitoringJourneyButton(ticket: ticket),
              if (ticket.riskReportId != null)
                OutlinedButton.icon(
                  onPressed: () {
                    Navigator.of(dialogContext).pop();
                    context.push('/support-case/${ticket.riskReportId}');
                  },
                  icon: const Icon(
                    CupertinoIcons.shield,
                    size: 16,
                    color: SupportWorkColors.cyan,
                  ),
                  label: const Text('Mở sự cố liên quan'),
                ),
            ],
          ),
        ),
      );

      return ColoredBox(
        key: const Key('support-work-lookup-panel'),
        color: SupportWorkColors.bgPage,
        child: SingleChildScrollView(
          controller: scrollController,
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 920),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (automatic) ...[
                    _AutomaticAuditBanner(
                      ticket: ticket,
                      onOpenJourneyReplay:
                          orderId != null && onOpenJourneyReplay != null
                          ? () => onOpenJourneyReplay!(orderId)
                          : null,
                      onStartManualIntervention: onStartManualIntervention,
                    ),
                    const SizedBox(height: 16),
                  ] else ...[
                    _SectionEyebrow(
                      title: ticket.isMonitoring
                          ? 'GIÁM SÁT, LIÊN HỆ & ĐỐI SOÁT'
                          : 'TRA CỨU & ĐỐI SOÁT ĐƠN HÀNG',
                      accent: blocked
                          ? SupportWorkColors.error
                          : SupportWorkColors.cyan,
                    ),
                  ],
                  if (monitoringTimeline != null) ...[
                    if (!automatic) const SizedBox(height: 12),
                    monitoringTimeline!,
                  ],
                  if (blocked) ...[const SizedBox(height: 12), nextSteps],
                  const SizedBox(height: 16),
                  KeyedSubtree(
                    key: ValueKey('support-work-order-${ticket.id}'),
                    child: search == null || ticket.isMonitoring
                        ? linkedOrder
                        : SupportWorkOrderLookup(
                            search: search,
                            linkedOrder: linkedOrder,
                            searchBelowLinked: orderId != null,
                            prioritizePayment:
                                SupportIssue.fromSubject(ticket.subject) ==
                                SupportIssue.payment,
                          ),
                  ),
                  if (ticket.isMonitoring &&
                      !automatic &&
                      MonitoringOrderCase.classifyTicket(ticket) !=
                          MonitoringEventKind.lostGpsCustody) ...[
                    const SizedBox(height: 16),
                    MonitoringPlaybookCard(
                      ticket: ticket,
                      onOpenJourneyReplay: onOpenJourneyReplay,
                      canConvertToRisk: canConvertToRisk,
                      onConvertToRisk: onConvertToRisk,
                    ),
                  ],
                  const SizedBox(height: 22),
                  const _SectionEyebrow(
                    title: 'HỒ SƠ & NGƯỜI GỬI',
                    accent: SupportWorkColors.textSecondary,
                  ),
                  const SizedBox(height: 10),
                  LayoutBuilder(
                    builder: (context, constraints) {
                      if (constraints.maxWidth >= 460) {
                        return Row(
                          children: [
                            Expanded(child: requesterEntry),
                            const SizedBox(width: 10),
                            Expanded(child: caseInfoEntry),
                          ],
                        );
                      }
                      return Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        spacing: 10,
                        children: [requesterEntry, caseInfoEntry],
                      );
                    },
                  ),
                  if (resolution != null && resolution.isNotEmpty) ...[
                    const SizedBox(height: 12),
                    SupportOrderInfoSection(
                      key: const ValueKey('support-work-case-resolution'),
                      title: SupportTicketStrings.caseResolution,
                      icon: CupertinoIcons.checkmark_circle,
                      collapsible: true,
                      child: SelectableText(
                        resolution,
                        style: SupportWorkText.sans(
                          fontSize: 13.5,
                          color: SupportWorkColors.text,
                          height: 1.5,
                        ),
                      ),
                    ),
                  ],
                  if (!blocked && !automatic) ...[
                    const SizedBox(height: 14),
                    nextSteps,
                  ],
                ],
              ),
            ),
          ),
        ),
      );
    }

    return ColoredBox(
      color: darkHud ? ReviewHudColors.surfaceSubtle : AppColors.bgCard,
      child: ListView(
        controller: scrollController,
        padding: const EdgeInsets.all(AppSpacing.lg),
        children: [
          if (workQueue && orderDetails != null) ...[
            orderDetails,
            const SizedBox(height: AppSpacing.lg),
          ],
          Text(
            SupportTicketStrings.requester,
            style: AppTextStyles.labelSmall.copyWith(color: secondaryColor),
          ),
          const SizedBox(height: AppSpacing.md),
          if (ticket.isMonitoring && ticket.orderId != null && !automatic) ...[
            SupportMonitoringJourneyButton(ticket: ticket),
            const SizedBox(height: AppSpacing.lg),
          ],
          person,
          if (!automatic && ticket.priority == SupportTicketPriority.high) ...[
            const SizedBox(height: AppSpacing.md),
            Align(
              alignment: Alignment.centerLeft,
              child: _Badge(
                icon: Icons.flag_rounded,
                label: SupportTicketStrings.highPriority,
                color: darkHud ? SupportWorkColors.error : AppColors.error,
                darkHud: darkHud,
              ),
            ),
          ],
          const SizedBox(height: AppSpacing.lg),
          if (!workQueue && !automatic) nextSteps,
          const SizedBox(height: AppSpacing.lg),
          ?incidentLink,
          Divider(height: 1, color: dividerColor),
          const SizedBox(height: AppSpacing.lg),
          orderReference,
          const SizedBox(height: AppSpacing.md),
          assignee,
          if (!workQueue) const SizedBox(height: AppSpacing.xl),
          if (!workQueue)
            ExpansionTile(
              tilePadding: EdgeInsets.zero,
              iconColor: darkHud ? ReviewHudColors.cyan : null,
              collapsedIconColor: darkHud ? ReviewHudColors.textMuted : null,
              shape: const Border(),
              collapsedShape: const Border(),
              title: Text(
                SupportTicketStrings.initialMessage,
                style: AppTextStyles.labelMedium.copyWith(
                  color: darkHud ? ReviewHudColors.text : null,
                ),
              ),
              children: [
                Text(
                  CaseMessageContent.decode(ticket.message).text,
                  style: AppTextStyles.bodySmall.copyWith(
                    color: darkHud
                        ? ReviewHudColors.textSecondary
                        : AppColors.textSecondary,
                  ),
                ),
              ],
            ),
          if ((ticket.resolution ?? '').trim().isNotEmpty) ...[
            const SizedBox(height: AppSpacing.lg),
            Text(
              'Kết quả xử lý',
              style: AppTextStyles.labelSmall.copyWith(
                color: darkHud ? SupportWorkColors.success : AppColors.success,
              ),
            ),
            const SizedBox(height: AppSpacing.xs),
            Text(
              ticket.resolution!,
              style: AppTextStyles.bodySmall.copyWith(
                color: darkHud ? ReviewHudColors.text : null,
              ),
            ),
          ],
          if (!workQueue && orderDetails != null) orderDetails,
        ],
      ),
    );
  }
}

class _PersonBlock extends StatelessWidget {
  const _PersonBlock({
    required this.ticket,
    this.darkHud = false,
    this.workQueue = false,
  });

  final SupportTicket ticket;
  final bool darkHud;
  final bool workQueue;

  @override
  Widget build(BuildContext context) {
    final roleLabel = SupportTicketUi.requesterRoleLabel(ticket.requesterRole);
    return Row(
      children: [
        Container(
          width: 40,
          height: 40,
          decoration: BoxDecoration(
            color: darkHud ? SupportWorkColors.cyanSoft : AppColors.bgLight,
            shape: BoxShape.circle,
            border: darkHud
                ? Border.all(color: SupportWorkColors.cyanBorder)
                : null,
          ),
          child: Icon(
            workQueue
                ? (ticket.isDriverRequester
                      ? CupertinoIcons.car_detailed
                      : CupertinoIcons.person)
                : SupportTicketUi.requesterRoleIcon(ticket.requesterRole),
            color: darkHud ? SupportWorkColors.cyan : AppColors.primary,
            size: 18,
          ),
        ),
        const SizedBox(width: AppSpacing.md),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                ticket.requesterName ??
                    SupportTicketUi.shortId(ticket.requesterId),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppTextStyles.labelLarge.copyWith(
                  color: darkHud ? SupportWorkColors.text : null,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                roleLabel,
                style: AppTextStyles.bodySmall.copyWith(
                  color: darkHud
                      ? SupportWorkColors.textSecondary
                      : AppColors.textSecondary,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _InfoRow extends StatelessWidget {
  const _InfoRow({
    required this.icon,
    required this.label,
    required this.value,
    this.darkHud = false,
  });

  final IconData icon;
  final String label;
  final String value;
  final bool darkHud;

  @override
  Widget build(BuildContext context) => Row(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Icon(
        icon,
        size: 16,
        color: darkHud ? SupportWorkColors.cyan : AppColors.textMuted,
      ),
      const SizedBox(width: AppSpacing.sm),
      Expanded(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              label,
              style: darkHud
                  ? SupportWorkText.sans(
                      fontSize: 11.5,
                      color: SupportWorkColors.textSecondary,
                    )
                  : AppTextStyles.labelSmall.copyWith(
                      color: AppColors.textSecondary,
                    ),
            ),
            const SizedBox(height: 2),
            SelectableText(
              value,
              style: darkHud
                  ? SupportWorkText.sans(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w600,
                      color: SupportWorkColors.text,
                    )
                  : AppTextStyles.bodySmall.copyWith(
                      color: AppColors.textPrimary,
                    ),
            ),
          ],
        ),
      ),
    ],
  );
}

class _Badge extends StatelessWidget {
  const _Badge({
    required this.icon,
    required this.label,
    required this.color,
    this.darkHud = false,
  });

  final IconData icon;
  final String label;
  final Color color;
  final bool darkHud;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(
      horizontal: AppSpacing.sm,
      vertical: AppSpacing.xs,
    ),
    decoration: BoxDecoration(
      color: color.withValues(alpha: darkHud ? 0.12 : 0.08),
      borderRadius: SupportWorkRadius.pillBorder,
      border: darkHud ? Border.all(color: color.withValues(alpha: 0.45)) : null,
    ),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 14, color: color),
        const SizedBox(width: AppSpacing.xs),
        Flexible(
          child: Text(
            label,
            style: AppTextStyles.labelSmall.copyWith(
              color: darkHud ? color : AppColors.primary,
            ),
          ),
        ),
      ],
    ),
  );
}

class _SectionEyebrow extends StatelessWidget {
  const _SectionEyebrow({required this.title, required this.accent});

  final String title;
  final Color accent;

  @override
  Widget build(BuildContext context) => Row(
    children: [
      Container(
        width: 3,
        height: 13,
        decoration: BoxDecoration(
          color: accent,
          borderRadius: SupportWorkRadius.pillBorder,
        ),
      ),
      const SizedBox(width: 8),
      Expanded(
        child: Text(
          title,
          style: SupportWorkText.sans(
            fontSize: 11.5,
            fontWeight: FontWeight.w800,
            letterSpacing: 0.7,
            color: SupportWorkColors.textSecondary,
          ),
        ),
      ),
    ],
  );
}

class _AutomaticAuditBanner extends StatelessWidget {
  const _AutomaticAuditBanner({
    required this.ticket,
    this.onOpenJourneyReplay,
    this.onStartManualIntervention,
  });

  final SupportTicket ticket;
  final VoidCallback? onOpenJourneyReplay;
  final VoidCallback? onStartManualIntervention;

  @override
  Widget build(BuildContext context) => Container(
    key: const Key('monitoring-automatic-audit-banner'),
    decoration: BoxDecoration(
      color: SupportWorkColors.panel,
      borderRadius: SupportWorkRadius.modalBorder,
      border: Border.all(color: SupportWorkColors.cyanBorder),
      boxShadow: SupportWorkColors.cardShadow,
    ),
    clipBehavior: Clip.antiAlias,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SupportMonitoringOverview(ticket: ticket, automatic: true),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          child: Wrap(
            spacing: 8,
            runSpacing: 8,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              if (onOpenJourneyReplay != null)
                OutlinedButton.icon(
                  key: const Key('monitoring-automatic-open-replay'),
                  onPressed: onOpenJourneyReplay,
                  icon: const Icon(
                    CupertinoIcons.map_pin_ellipse,
                    size: 14.5,
                    color: SupportWorkColors.cyan,
                  ),
                  label: const Text('Xem hành trình GPS'),
                )
              else if (ticket.orderId != null)
                SupportMonitoringJourneyButton(ticket: ticket),
              if (onStartManualIntervention != null)
                OutlinedButton.icon(
                  key: const Key('start-monitoring-intervention'),
                  onPressed: onStartManualIntervention,
                  style: ButtonStyle(
                    foregroundColor: WidgetStateProperty.all(
                      SupportWorkColors.cyan,
                    ),
                    backgroundColor: WidgetStateProperty.all(
                      SupportWorkColors.cyanSoft,
                    ),
                    side: supportWorkFocusSide(SupportWorkColors.cyanBorder),
                  ),
                  icon: const Icon(
                    CupertinoIcons.chat_bubble_text,
                    size: 14.5,
                    color: SupportWorkColors.cyan,
                  ),
                  label: const Text('Mở can thiệp thủ công'),
                ),
            ],
          ),
        ),
      ],
    ),
  );
}
