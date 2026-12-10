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
    final roleLabel = SupportTicketUi.requesterRoleLabel(ticket.requesterRole);
    final requesterDisplay = ticket.requesterName?.trim().isNotEmpty == true
        ? '$roleLabel · ${ticket.requesterName!.trim()}'
        : roleLabel;
    final orderReference = orderId == null
        ? null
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
        padding: const EdgeInsets.fromLTRB(20, 14, 14, 14),
        child: LayoutBuilder(
          builder: (context, constraints) {
            final scale = MediaQuery.textScalerOf(context).scale(14) / 14;
            final compact = constraints.maxWidth < 620 * scale;
            final iconOnlyToggle = constraints.maxWidth < 780 * scale;
            const buttonKey = Key('support-work-case-context');

            final toggleControl = iconOnlyToggle
                ? Tooltip(
                    message: label,
                    child: Material(
                      key: buttonKey,
                      color: showContext
                          ? SupportWorkColors.panelElevated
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
                                  ? SupportWorkColors.borderStrong
                                  : Colors.transparent,
                            ),
                          ),
                          child: Icon(
                            icon,
                            size: 16,
                            color: showContext
                                ? SupportWorkColors.cyan
                                : SupportWorkColors.textSecondary,
                          ),
                        ),
                      ),
                    ),
                  )
                : OutlinedButton.icon(
                    key: buttonKey,
                    onPressed: onToggleContext,
                    style: ButtonStyle(
                      foregroundColor: WidgetStateProperty.all(
                        SupportWorkColors.textSecondary,
                      ),
                      backgroundColor: WidgetStateProperty.resolveWith(
                        (states) => states.contains(WidgetState.hovered)
                            ? SupportWorkColors.panelElevated
                            : Colors.transparent,
                      ),
                      side: supportWorkFocusSide(
                        SupportWorkColors.border,
                        hoverColor: SupportWorkColors.borderStrong,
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
                    icon: Icon(
                      icon,
                      size: 15,
                      color: showContext
                          ? SupportWorkColors.cyan
                          : SupportWorkColors.textSecondary,
                    ),
                    label: Text(
                      label,
                      style: SupportWorkText.sans(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w600,
                        color: SupportWorkColors.textSecondary,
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
                          fontSize: 17.5,
                          fontWeight: FontWeight.w700,
                          color: SupportWorkColors.text,
                          height: 1.25,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Wrap(
                        spacing: 8,
                        runSpacing: 4,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          if (orderReference != null)
                            SupportWorkTag(
                              label: orderReference,
                              foreground: SupportWorkColors.text,
                              background: SupportWorkColors.panelElevated,
                              icon: CupertinoIcons.cube_box,
                              mono: true,
                            ),
                          SupportWorkTag(
                            label: sla.label,
                            foreground: sla.foreground,
                            background: sla.background,
                            dot: true,
                          ),
                          if (ticket.isMonitoring)
                            const SupportWorkTag(
                              label: 'Giám sát',
                              foreground: SupportWorkColors.cyan,
                              background: SupportWorkColors.cyanSoft,
                            ),
                          Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(
                                CupertinoIcons.person,
                                size: 13,
                                color: SupportWorkColors.textMuted,
                              ),
                              const SizedBox(width: 4),
                              Flexible(
                                child: Text(
                                  requesterDisplay,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: SupportWorkText.sans(
                                    fontSize: 12.5,
                                    color: SupportWorkColors.textSecondary,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 12),
                if (compact)
                  toggleControl
                else ...[
                  actions,
                  const SizedBox(width: 6),
                  toggleControl,
                ],
              ],
            );
            if (!compact) return headline;
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [headline, const SizedBox(height: 10), actions],
            );
          },
        ),
      ),
    );
  }
}
