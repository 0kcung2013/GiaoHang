import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

import '../constants/support_ticket_strings.dart';
import '../models/support_ticket.dart';
import '../utils/support_ticket_ui.dart';
import 'support_work_hud.dart';
import 'support_work_theme.dart';

class SupportWorkCaseHeader extends StatelessWidget {
  const SupportWorkCaseHeader({
    required this.ticket,
    required this.showContext,
    required this.onToggleContext,
    required this.actions,
    super.key,
  });

  final SupportTicket ticket;
  final bool showContext;
  final VoidCallback onToggleContext;
  final Widget actions;

  @override
  Widget build(BuildContext context) {
    final orderId = ticket.orderId;
    final sla = supportWorkSlaTag(ticket);
    final reference = orderId == null
        ? ticket.requesterName ??
              SupportTicketUi.requesterRoleLabel(ticket.requesterRole)
        : ticket.trackingCode ?? '#${SupportTicketUi.shortId(orderId)}';
    final label = showContext
        ? SupportTicketStrings.hideCaseLookup
        : 'Hiện tra cứu';
    const icon = CupertinoIcons.sidebar_right;

    return DecoratedBox(
      decoration: const BoxDecoration(
        color: SupportWorkColors.panel,
        border: Border(bottom: BorderSide(color: SupportWorkColors.border)),
      ),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 12, 12, 12),
        child: LayoutBuilder(
          builder: (context, constraints) {
            final scale = MediaQuery.textScalerOf(context).scale(14) / 14;
            final compact = constraints.maxWidth < 740 * scale;
            const buttonKey = Key('support-work-case-context');
            final toggleButton = OutlinedButton.icon(
              key: buttonKey,
              onPressed: onToggleContext,
              style: ButtonStyle(
                foregroundColor: WidgetStateProperty.all(
                  SupportWorkColors.text,
                ),
                backgroundColor: WidgetStateProperty.resolveWith(
                  (states) => states.contains(WidgetState.hovered)
                      ? SupportWorkColors.panelElevated
                      : Colors.transparent,
                ),
                side: supportWorkFocusSide(
                  SupportWorkColors.borderStrong,
                  hoverColor: SupportWorkColors.cyanBorder,
                ),
                minimumSize: WidgetStateProperty.all(const Size(0, 34)),
                padding: WidgetStateProperty.all(
                  const EdgeInsets.symmetric(horizontal: 10),
                ),
                shape: WidgetStateProperty.all(
                  const RoundedRectangleBorder(
                    borderRadius: SupportWorkRadius.controlBorder,
                  ),
                ),
              ),
              icon: const Icon(icon, size: 15, color: SupportWorkColors.cyan),
              label: Text(
                label,
                style: SupportWorkText.sans(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w600,
                  color: SupportWorkColors.text,
                ),
              ),
            );

            final headline = Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        ticket.subject,
                        key: const Key('support-work-case-title'),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: SupportWorkText.sans(
                          fontSize: 17,
                          fontWeight: FontWeight.w700,
                          color: SupportWorkColors.text,
                          height: 1.25,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Wrap(
                        spacing: 6,
                        runSpacing: 4,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          SupportWorkTag(
                            label: reference,
                            foreground: orderId != null
                                ? SupportWorkColors.cyan
                                : SupportWorkColors.textSecondary,
                            background: orderId != null
                                ? SupportWorkColors.cyanSoft
                                : SupportWorkColors.neutralSoft,
                            border: orderId != null
                                ? SupportWorkColors.cyanBorder
                                : SupportWorkColors.border,
                            icon: orderId != null
                                ? CupertinoIcons.cube_box
                                : CupertinoIcons.person,
                            mono: orderId != null,
                          ),
                          SupportWorkTag(
                            label: sla.label,
                            foreground: sla.foreground,
                            background: sla.background,
                            border: sla.border,
                            dot: true,
                          ),
                          if (ticket.isMonitoring)
                            const SupportWorkTag(
                              label: 'Giám sát',
                              foreground: SupportWorkColors.cyan,
                              background: SupportWorkColors.cyanSoft,
                              border: SupportWorkColors.cyanBorder,
                            ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 10),
                if (compact)
                  Tooltip(
                    message: label,
                    child: Material(
                      key: buttonKey,
                      color: showContext
                          ? SupportWorkColors.cyanSoft
                          : Colors.transparent,
                      borderRadius: SupportWorkRadius.controlBorder,
                      child: InkWell(
                        onTap: onToggleContext,
                        borderRadius: SupportWorkRadius.controlBorder,
                        hoverColor: SupportWorkColors.panelElevated,
                        child: Container(
                          width: 34,
                          height: 34,
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            borderRadius: SupportWorkRadius.controlBorder,
                            border: Border.all(
                              color: showContext
                                  ? SupportWorkColors.cyanBorder
                                  : SupportWorkColors.borderStrong,
                            ),
                          ),
                          child: const Icon(
                            icon,
                            size: 16,
                            color: SupportWorkColors.cyan,
                          ),
                        ),
                      ),
                    ),
                  )
                else ...[
                  actions,
                  const SizedBox(width: 6),
                  toggleButton,
                ],
              ],
            );
            if (!compact) return headline;
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [headline, const SizedBox(height: 8), actions],
            );
          },
        ),
      ),
    );
  }
}
