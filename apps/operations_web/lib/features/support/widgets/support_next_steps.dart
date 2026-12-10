import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:giaohang_design/giaohang_design.dart';
import 'package:giaohang_domain/giaohang_domain.dart';
import 'package:go_router/go_router.dart';

import '../../support_orders/utils/support_order_ui.dart';
import '../../support_orders/widgets/support_order_information_components.dart';
import '../constants/support_monitoring_strings.dart';
import '../constants/support_ticket_strings.dart';
import '../models/support_completion_context.dart';
import 'support_work_theme.dart';

class SupportNextSteps extends StatefulWidget {
  const SupportNextSteps({
    required this.ticket,
    this.completion,
    this.loading = false,
    this.error,
    this.onRetry,
    this.darkHud = false,
    this.collapsible = false,
    super.key,
  });
  final SupportTicket ticket;
  final SupportCompletionContext? completion;
  final bool loading;
  final String? error;
  final VoidCallback? onRetry;
  final bool darkHud;
  final bool collapsible;

  @override
  State<SupportNextSteps> createState() => _SupportNextStepsState();
}

class _SupportNextStepsState extends State<SupportNextSteps> {
  final _checkedSteps = <int>{};

  @override
  void didUpdateWidget(covariant SupportNextSteps oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.ticket.id != widget.ticket.id) {
      _checkedSteps.clear();
    }
  }

  @override
  Widget build(BuildContext context) {
    final ticket = widget.ticket;
    final darkHud = widget.darkHud;
    final issue = SupportIssue.fromSubject(ticket.subject);
    final steps = ticket.isMonitoring
        ? SupportMonitoringStrings.verification
        : issue.verification;
    final titleColor = darkHud ? SupportWorkColors.text : AppColors.textPrimary;
    final bodyColor = darkHud
        ? SupportWorkColors.textSecondary
        : AppColors.textSecondary;
    final strongColor = darkHud
        ? SupportWorkColors.text
        : AppColors.textPrimary;
    final errorColor = darkHud ? SupportWorkColors.error : AppColors.error;

    final details = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (widget.completion?.orderStatus != null) ...[
          Text(
            SupportOrderUi.statusLabel(widget.completion!.orderStatus!),
            style: darkHud
                ? SupportWorkText.sans(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w700,
                    color: SupportWorkColors.cyan,
                  )
                : AppTextStyles.labelMedium.copyWith(color: strongColor),
          ),
          const SizedBox(height: 6),
        ],
        if (ticket.status.isClosed)
          Text(
            SupportTicketStrings.caseClosed,
            style: darkHud
                ? SupportWorkText.sans(fontSize: 12.5, color: bodyColor)
                : AppTextStyles.bodySmall.copyWith(color: bodyColor),
          )
        else ...[
          if (ticket.assignedTo == null) ...[
            Text(
              'Nhận xử lý để phản hồi và thực hiện nghiệp vụ.',
              style: darkHud
                  ? SupportWorkText.sans(fontSize: 12.5, color: bodyColor)
                  : AppTextStyles.bodySmall.copyWith(color: bodyColor),
            ),
            const SizedBox(height: 8),
          ],
          if (widget.loading) ...[
            LinearProgressIndicator(
              minHeight: 2,
              color: darkHud ? SupportWorkColors.cyan : AppColors.accent,
              backgroundColor: darkHud ? SupportWorkColors.border : null,
            ),
            const SizedBox(height: 8),
          ],
          if (widget.error != null) ...[
            Text(
              widget.error!,
              style: darkHud
                  ? SupportWorkText.sans(fontSize: 12.5, color: errorColor)
                  : AppTextStyles.bodySmall.copyWith(color: errorColor),
            ),
            const SizedBox(height: 6),
          ],
          for (final blocker
              in widget.completion?.blockers ??
                  <SupportCompletionBlocker>[]) ...[
            const SizedBox(height: 6),
            Text(
              blocker.message,
              style: darkHud
                  ? SupportWorkText.sans(fontSize: 12.5, color: errorColor)
                  : AppTextStyles.bodySmall.copyWith(color: errorColor),
            ),
            const SizedBox(height: 6),
            OutlinedButton.icon(
              onPressed: () =>
                  context.push('/support-case/${blocker.riskReportId}'),
              icon: Icon(
                CupertinoIcons.arrow_up_right_square,
                size: 14,
                color: darkHud ? SupportWorkColors.cyan : null,
              ),
              label: const Text('Xử lý việc còn lại'),
            ),
          ],
          if (widget.onRetry != null)
            Align(
              alignment: Alignment.centerLeft,
              child: TextButton.icon(
                onPressed: widget.loading ? null : widget.onRetry,
                style: TextButton.styleFrom(
                  foregroundColor: darkHud
                      ? SupportWorkColors.textSecondary
                      : AppColors.primary,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 4,
                    vertical: 4,
                  ),
                ),
                icon: Icon(
                  CupertinoIcons.arrow_2_circlepath,
                  size: 13.5,
                  color: darkHud ? SupportWorkColors.textMuted : null,
                ),
                label: const Text('Kiểm tra lại điều kiện'),
              ),
            ),
          if (steps.isNotEmpty) ...[
            const SizedBox(height: 4),
            Text(
              SupportTicketStrings.handlingGuide,
              style: darkHud
                  ? SupportWorkText.sans(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w700,
                      color: SupportWorkColors.textMuted,
                    )
                  : AppTextStyles.labelSmall.copyWith(color: bodyColor),
            ),
            const SizedBox(height: 4),
            for (var i = 0; i < steps.length; i++)
              _ChecklistRow(
                label: steps[i],
                checked: _checkedSteps.contains(i),
                darkHud: darkHud,
                onChanged: (value) => setState(() {
                  if (value) {
                    _checkedSteps.add(i);
                  } else {
                    _checkedSteps.remove(i);
                  }
                }),
              ),
          ],
          const SizedBox(height: 4),
          Text(
            ticket.isMonitoring
                ? SupportMonitoringStrings.completionHint
                : issue.completionHint,
            style: darkHud
                ? SupportWorkText.sans(
                    fontSize: 12,
                    color: SupportWorkColors.textMuted,
                    height: 1.45,
                  )
                : AppTextStyles.bodySmall.copyWith(color: bodyColor),
          ),
        ],
      ],
    );

    const title = 'Việc cần làm';
    if (widget.collapsible) {
      final blocked =
          widget.error != null ||
          (widget.completion?.blockers.isNotEmpty ?? false);
      return SupportOrderInfoSection(
        title: title,
        icon: CupertinoIcons.checkmark_square,
        collapsible: !blocked,
        initiallyExpanded: false,
        child: details,
      );
    }
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: darkHud ? SupportWorkColors.panel : AppColors.bgLight,
        borderRadius: SupportWorkRadius.controlBorder,
        border: Border.all(
          color: darkHud ? SupportWorkColors.border : AppColors.border,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            title,
            style: darkHud
                ? SupportWorkText.sans(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w700,
                    color: titleColor,
                  )
                : AppTextStyles.headingSmall.copyWith(
                    color: titleColor,
                    fontWeight: FontWeight.w700,
                  ),
          ),
          const SizedBox(height: 8),
          details,
        ],
      ),
    );
  }
}

class _ChecklistRow extends StatelessWidget {
  const _ChecklistRow({
    required this.label,
    required this.checked,
    required this.darkHud,
    required this.onChanged,
  });

  final String label;
  final bool checked;
  final bool darkHud;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) => InkWell(
    onTap: () => onChanged(!checked),
    borderRadius: SupportWorkRadius.controlBorder,
    hoverColor: darkHud ? SupportWorkColors.panelElevated : null,
    child: Padding(
      padding: const EdgeInsets.symmetric(vertical: 5, horizontal: 2),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 20,
            height: 20,
            child: Checkbox(
              value: checked,
              onChanged: (v) => onChanged(v ?? false),
              materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
              visualDensity: VisualDensity.compact,
              activeColor: SupportWorkColors.cyan,
              checkColor: SupportWorkColors.textOnCyan,
              side: BorderSide(
                color: darkHud
                    ? SupportWorkColors.cyanBorder
                    : AppColors.border,
                width: 1.5,
              ),
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              label,
              style: darkHud
                  ? SupportWorkText.sans(
                      fontSize: 13,
                      color: checked
                          ? SupportWorkColors.textMuted
                          : SupportWorkColors.text,
                      height: 1.45,
                      decoration: checked ? TextDecoration.lineThrough : null,
                    )
                  : AppTextStyles.bodySmall.copyWith(
                      color: checked
                          ? AppColors.textMuted
                          : AppColors.textSecondary,
                      decoration: checked ? TextDecoration.lineThrough : null,
                    ),
            ),
          ),
        ],
      ),
    ),
  );
}
