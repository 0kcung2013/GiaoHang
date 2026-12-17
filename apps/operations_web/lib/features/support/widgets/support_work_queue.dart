import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:giaohang_design/giaohang_design.dart';

import '../../support_reviews/twin/review_hud_theme.dart';
import '../constants/support_ticket_strings.dart';
import '../models/support_ticket.dart';
import '../utils/support_ticket_ui.dart';
import 'support_work_hud.dart';
import 'support_work_theme.dart';

class SupportWorkQueue extends StatelessWidget {
  const SupportWorkQueue({
    required this.toolbar,
    required this.syncStatus,
    required this.queue,
    required this.detail,
    required this.onBack,
    this.topBar,
    this.backLabel = SupportTicketStrings.backToWork,
    this.emptyDetail,
    this.queueMinWidth = 288.0,
    this.queueMaxWidth = 348.0,
    this.darkHud = false,
    this.workHud = false,
    super.key,
  });

  final Widget queue;
  final Widget toolbar;
  final Widget syncStatus;
  final Widget? detail;
  final VoidCallback onBack;
  final Widget? topBar;
  final String backLabel;
  final Widget? emptyDetail;
  final double queueMinWidth;
  final double queueMaxWidth;
  final bool darkHud;
  final bool workHud;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      final scale = MediaQuery.textScalerOf(context).scale(14) / 14;
      if (workHud) return _buildWorkHud(context, constraints, scale);

      final wide = constraints.maxWidth >= 820 * scale;
      final borderColor = darkHud
          ? ReviewHudColors.border
          : SupportWorkColors.border;

      if (!wide && detail != null) {
        final compactDetail = Column(
          key: const ValueKey('compact-work-detail'),
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              color: darkHud
                  ? ReviewHudColors.surfaceStrong
                  : SupportWorkColors.panel,
              width: double.infinity,
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.sm,
                vertical: 4,
              ),
              child: Align(
                alignment: Alignment.centerLeft,
                child: TextButton.icon(
                  onPressed: onBack,
                  icon: const Icon(Icons.arrow_back_rounded, size: 18),
                  label: Text(backLabel),
                ),
              ),
            ),
            Divider(height: 1, color: borderColor),
            Expanded(child: detail!),
          ],
        );
        if (darkHud) {
          return Padding(
            padding: const EdgeInsets.fromLTRB(12, 4, 12, 12),
            child: ReviewHudPanel(child: compactDetail),
          );
        }
        return compactDetail;
      }

      final inbox = Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          ConstrainedBox(
            constraints: BoxConstraints(maxHeight: constraints.maxHeight * .58),
            child: SingleChildScrollView(primary: false, child: toolbar),
          ),
          syncStatus,
          Expanded(
            child: ColoredBox(
              color: darkHud
                  ? ReviewHudColors.surface
                  : SupportWorkColors.panel,
              child: queue,
            ),
          ),
        ],
      );

      final detailContent =
          detail ??
          emptyDetail ??
          (darkHud
              ? const SupportWorkHudEmptyDetail()
              : const SupportWorkEmptyDetail(
                  title: SupportTicketStrings.selectWork,
                ));

      if (darkHud) {
        return Padding(
          padding: const EdgeInsets.fromLTRB(12, 4, 12, 12),
          child: wide
              ? Row(
                  key: const ValueKey('work-queue-layout'),
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    SizedBox(
                      width: (constraints.maxWidth * .27).clamp(
                        queueMinWidth,
                        queueMaxWidth,
                      ),
                      child: ReviewHudPanel(child: inbox),
                    ),
                    const SizedBox(width: 10),
                    Expanded(child: ReviewHudPanel(child: detailContent)),
                  ],
                )
              : ReviewHudPanel(child: inbox),
        );
      }

      return Material(
        color: SupportWorkColors.panel,
        child: wide
            ? Row(
                key: const ValueKey('work-queue-layout'),
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  SizedBox(
                    width: (constraints.maxWidth * .26).clamp(
                      queueMinWidth,
                      queueMaxWidth,
                    ),
                    child: inbox,
                  ),
                  VerticalDivider(width: 1, thickness: 1, color: borderColor),
                  Expanded(child: detailContent),
                ],
              )
            : inbox,
      );
    },
  );

  Widget _buildWorkHud(
    BuildContext context,
    BoxConstraints constraints,
    double scale,
  ) {
    // Spec: dưới 700px chỉ còn khung chat (khi đã chọn hồ sơ); từ 700px trở lên hiện cột trái 288px + khung chat.
    final wide = constraints.maxWidth >= 700 * scale;

    if (!wide && detail != null) {
      return Column(
        key: const ValueKey('compact-work-detail'),
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            decoration: const BoxDecoration(
              color: SupportWorkColors.panel,
              border: Border(
                bottom: BorderSide(color: SupportWorkColors.border),
              ),
            ),
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
            child: Align(
              alignment: Alignment.centerLeft,
              child: TextButton.icon(
                onPressed: onBack,
                icon: const Icon(
                  CupertinoIcons.chevron_left,
                  size: 15,
                  color: SupportWorkColors.textSecondary,
                ),
                label: Text(
                  backLabel,
                  style: SupportWorkText.sans(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w600,
                    color: SupportWorkColors.text,
                  ),
                ),
              ),
            ),
          ),
          Expanded(child: detail!),
        ],
      );
    }

    final inbox = ColoredBox(
      color: SupportWorkColors.panel,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          ConstrainedBox(
            constraints: BoxConstraints(maxHeight: constraints.maxHeight * .58),
            child: SingleChildScrollView(primary: false, child: toolbar),
          ),
          syncStatus,
          Expanded(child: queue),
        ],
      ),
    );

    final rightPane =
        detail ??
        ColoredBox(
          color: SupportWorkColors.bgPage,
          child:
              emptyDetail ??
              const SupportWorkEmptyDetail(
                title: SupportTicketStrings.selectWork,
              ),
        );

    final queueWidth = (constraints.maxWidth * 0.20).clamp(288.0, 330.0);
    final body = wide
        ? Row(
            key: const ValueKey('work-queue-layout'),
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              SizedBox(width: queueWidth, child: inbox),
              const VerticalDivider(
                width: 1,
                thickness: 1,
                color: SupportWorkColors.border,
              ),
              Expanded(child: rightPane),
            ],
          )
        : inbox;

    if (topBar == null) return body;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        topBar!,
        Expanded(child: body),
      ],
    );
  }
}

class SupportWorkRow extends StatelessWidget {
  const SupportWorkRow({
    required this.ticket,
    required this.selected,
    required this.onOpen,
    super.key,
  });

  final SupportTicket ticket;
  final bool selected;
  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context) {
    final sla = supportWorkSlaTag(ticket);
    final statusLabel = switch (ticket.status) {
      _ when ticket.needsReply && ticket.assignedTo != null =>
        SupportTicketStrings.newReply,
      SupportTicketStatus.waitingCustomer =>
        SupportTicketStrings.waitingForRequester,
      SupportTicketStatus.waitingAdmin => SupportTicketStrings.waitingForAdmin,
      SupportTicketStatus.open when ticket.assignedTo == null =>
        SupportTicketStrings.unassigned,
      _ => null,
    };
    final reference = ticket.orderId == null
        ? ticket.requesterName ??
              SupportTicketUi.requesterRoleLabel(ticket.requesterRole)
        : ticket.trackingCode ?? SupportTicketUi.shortId(ticket.orderId!);
    final isOrderRef = ticket.orderId != null;
    final fromAi = _isAiHandoff(ticket);
    final displayTitle = _cleanRowTitle(ticket, isOrderRef ? reference : null);
    final rawPreview = CaseMessageContent.decode(
      ticket.lastMessageBody ?? ticket.message,
    ).text.trim();
    final preview = _cleanRowPreview(rawPreview);

    final isHighPriority = ticket.priority == SupportTicketPriority.high;
    final primaryBadge = statusLabel != null
        ? (
            label: statusLabel,
            foreground: ticket.status == SupportTicketStatus.waitingAdmin
                ? SupportWorkColors.error
                : SupportWorkColors.warning,
            background: ticket.status == SupportTicketStatus.waitingAdmin
                ? SupportWorkColors.errorSoft
                : SupportWorkColors.warningSoft,
            dot: true,
          )
        : (
            label: sla.label,
            foreground: sla.foreground,
            background: sla.background,
            dot: sla.urgent,
          );

    return Semantics(
      selected: selected,
      button: true,
      child: Material(
        color: selected ? SupportWorkColors.selectedRow : Colors.transparent,
        child: InkWell(
          hoverColor: SupportWorkColors.panelElevated,
          focusColor: SupportWorkColors.cyanSoft,
          onTap: onOpen,
          child: Container(
            width: double.infinity,
            decoration: const BoxDecoration(
              border: Border(
                bottom: BorderSide(color: SupportWorkColors.border),
              ),
            ),
            child: IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  AnimatedContainer(
                    duration: supportWorkMotion(context, 120),
                    width: 4,
                    color: selected
                        ? SupportWorkColors.cyan
                        : (sla.urgent || isHighPriority)
                        ? SupportWorkColors.error
                        : Colors.transparent,
                  ),
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(12, 12, 14, 12),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Expanded(
                                child: Text(
                                  displayTitle,
                                  style: SupportWorkText.sans(
                                    fontSize: 14,
                                    fontWeight: FontWeight.w700,
                                    color: SupportWorkColors.text,
                                    height: 1.35,
                                  ),
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                              const SizedBox(width: 8),
                              SupportWorkTag(
                                label: primaryBadge.label,
                                foreground: primaryBadge.foreground,
                                background: primaryBadge.background,
                                dot: primaryBadge.dot,
                              ),
                            ],
                          ),
                          if (preview.isNotEmpty) ...[
                            const SizedBox(height: 4),
                            Text(
                              preview,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: SupportWorkText.sans(
                                fontSize: 12.5,
                                color: SupportWorkColors.textSecondary,
                                height: 1.35,
                              ),
                            ),
                          ],
                          const SizedBox(height: 8),
                          Row(
                            children: [
                              Icon(
                                isOrderRef
                                    ? CupertinoIcons.cube_box
                                    : CupertinoIcons.person,
                                size: 13,
                                color: SupportWorkColors.textMuted,
                              ),
                              const SizedBox(width: 4),
                              Flexible(
                                child: Text(
                                  reference,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: isOrderRef
                                      ? SupportWorkText.mono(
                                          fontSize: 12,
                                          fontWeight: FontWeight.w600,
                                          color:
                                              SupportWorkColors.textSecondary,
                                        )
                                      : SupportWorkText.sans(
                                          fontSize: 12,
                                          color:
                                              SupportWorkColors.textSecondary,
                                        ),
                                ),
                              ),
                              if (isHighPriority) ...[
                                const SizedBox(width: 6),
                                const Text(
                                  '·',
                                  style: TextStyle(
                                    color: SupportWorkColors.textMuted,
                                  ),
                                ),
                                const SizedBox(width: 6),
                                Text(
                                  'Ưu tiên cao',
                                  style: SupportWorkText.sans(
                                    fontSize: 11.5,
                                    fontWeight: FontWeight.w700,
                                    color: SupportWorkColors.error,
                                  ),
                                ),
                              ],
                              if (ticket.isMonitoring || fromAi) ...[
                                const SizedBox(width: 6),
                                const Text(
                                  '·',
                                  style: TextStyle(
                                    color: SupportWorkColors.textMuted,
                                  ),
                                ),
                                const SizedBox(width: 6),
                                Text(
                                  ticket.isMonitoring ? 'Giám sát' : 'AI',
                                  style: SupportWorkText.sans(
                                    fontSize: 11.5,
                                    fontWeight: FontWeight.w600,
                                    color: SupportWorkColors.cyan,
                                  ),
                                ),
                              ],
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  static bool _isAiHandoff(SupportTicket ticket) {
    final s = ticket.subject;
    final m = ticket.message;
    return s.startsWith('[AI]') ||
        s.contains('Trợ lý AI') ||
        m.contains('Chuyển từ Trợ lý AI') ||
        m.contains('Nguồn: Chuyển từ Trợ lý AI');
  }

  static String _cleanRowTitle(SupportTicket ticket, String? orderRef) {
    var title = ticket.subject.replaceFirst(RegExp(r'^\[AI\]\s*'), '').trim();
    if (orderRef != null && orderRef.isNotEmpty) {
      title = title
          .replaceFirst(RegExp('\\s*[-–·]\\s*${RegExp.escape(orderRef)}\$'), '')
          .trim();
    }
    return title.isEmpty ? ticket.subject : title;
  }

  static String _cleanRowPreview(String raw) {
    final stripped = raw
        .replaceFirst(RegExp(r'^\[Chuyển từ Trợ lý AI[^\]]*\]\s*'), '')
        .replaceAll(RegExp(r'\s+'), ' ')
        .trim();
    return stripped;
  }
}

class SupportWorkSyncStatus extends StatelessWidget {
  const SupportWorkSyncStatus({
    required this.updating,
    required this.failed,
    required this.onRetry,
    super.key,
  });

  final bool updating;
  final bool failed;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    if (failed) {
      return Semantics(
        liveRegion: true,
        child: Container(
          decoration: const BoxDecoration(
            color: SupportWorkColors.errorSoft,
            border: Border(
              bottom: BorderSide(color: SupportWorkColors.errorBorder),
            ),
          ),
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
          child: Wrap(
            spacing: 6,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              const Icon(
                CupertinoIcons.wifi_exclamationmark,
                size: 14,
                color: SupportWorkColors.error,
              ),
              Text(
                SupportTicketStrings.cannotSyncWork,
                style: SupportWorkText.sans(
                  fontSize: 12,
                  color: SupportWorkColors.error,
                  fontWeight: FontWeight.w600,
                ),
              ),
              TextButton(
                onPressed: updating ? null : onRetry,
                style: TextButton.styleFrom(
                  foregroundColor: SupportWorkColors.error,
                  visualDensity: VisualDensity.compact,
                ),
                child: const Text(SupportTicketStrings.retry),
              ),
            ],
          ),
        ),
      );
    }
    return updating
        ? const LinearProgressIndicator(
            minHeight: 2,
            backgroundColor: Colors.transparent,
            color: SupportWorkColors.cyan,
            semanticsLabel: SupportTicketStrings.refreshingQueue,
          )
        : const SizedBox.shrink();
  }
}
