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
  bool _guideExpanded = false;

  @override
  void didUpdateWidget(covariant SupportNextSteps oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.ticket.id != widget.ticket.id) {
      _checkedSteps.clear();
      _guideExpanded = false;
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
    final blockers =
        widget.completion?.blockers ?? const <SupportCompletionBlocker>[];
    final hasBlockers = widget.error != null || blockers.isNotEmpty;

    if (darkHud && widget.collapsible) {
      return _buildWorkQueueCard(
        context: context,
        ticket: ticket,
        issue: issue,
        steps: steps,
        blockers: blockers,
        hasBlockers: hasBlockers,
      );
    }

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
          for (final blocker in blockers) ...[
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
      return SupportOrderInfoSection(
        title: title,
        icon: CupertinoIcons.checkmark_square,
        collapsible: !hasBlockers,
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

  /// Thẻ "Việc cần làm" thiết kế sạch, phân cấp rõ cho workspace Công việc CSKH:
  /// - Tách riêng cảnh báo cản trở + nút hành động gọn cùng hàng (không kéo dài 100%).
  /// - Thu gọn hướng dẫn & checklist mặc định để giảm rối mắt.
  Widget _buildWorkQueueCard({
    required BuildContext context,
    required SupportTicket ticket,
    required SupportIssue issue,
    required List<String> steps,
    required List<SupportCompletionBlocker> blockers,
    required bool hasBlockers,
  }) {
    final orderStatus = widget.completion?.orderStatus;
    final completionHint = ticket.isMonitoring
        ? SupportMonitoringStrings.completionHint
        : issue.completionHint;

    return Container(
      decoration: BoxDecoration(
        color: SupportWorkColors.panel,
        borderRadius: SupportWorkRadius.modalBorder,
        border: Border.all(
          color: hasBlockers
              ? SupportWorkColors.errorBorder
              : SupportWorkColors.border,
        ),
        boxShadow: SupportWorkColors.cardShadow,
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            padding: const EdgeInsets.fromLTRB(14, 10, 10, 10),
            decoration: BoxDecoration(
              color: hasBlockers
                  ? SupportWorkColors.errorSoft.withValues(alpha: 0.48)
                  : SupportWorkColors.bgPage,
              border: const Border(
                bottom: BorderSide(color: SupportWorkColors.border),
              ),
            ),
            child: Row(
              children: [
                Icon(
                  hasBlockers
                      ? CupertinoIcons.exclamationmark_triangle_fill
                      : CupertinoIcons.checkmark_shield_fill,
                  size: 16,
                  color: hasBlockers
                      ? SupportWorkColors.error
                      : SupportWorkColors.cyan,
                ),
                const SizedBox(width: 8),
                Text(
                  'Việc cần làm',
                  style: SupportWorkText.sans(
                    fontSize: 14,
                    fontWeight: FontWeight.w800,
                    color: SupportWorkColors.text,
                  ),
                ),
                if (orderStatus != null) ...[
                  const SizedBox(width: 8),
                  SupportWorkTag(
                    label: SupportOrderUi.statusLabel(orderStatus),
                    foreground: SupportWorkColors.cyan,
                    background: SupportWorkColors.cyanSoft,
                    border: SupportWorkColors.cyanBorder,
                  ),
                ],
                const Spacer(),
                if (widget.onRetry != null && !ticket.status.isClosed)
                  TextButton.icon(
                    onPressed: widget.loading ? null : widget.onRetry,
                    style: TextButton.styleFrom(
                      foregroundColor: SupportWorkColors.textSecondary,
                      minimumSize: const Size(0, 30),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 4,
                      ),
                    ),
                    icon: const Icon(
                      CupertinoIcons.arrow_2_circlepath,
                      size: 13,
                      color: SupportWorkColors.textMuted,
                    ),
                    label: Text(
                      'Kiểm tra lại điều kiện',
                      style: SupportWorkText.sans(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: SupportWorkColors.textSecondary,
                      ),
                    ),
                  ),
              ],
            ),
          ),
          if (widget.loading)
            const LinearProgressIndicator(
              minHeight: 2,
              color: SupportWorkColors.cyan,
              backgroundColor: Colors.transparent,
            ),
          Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: 10,
              children: [
                if (ticket.status.isClosed)
                  Text(
                    SupportTicketStrings.caseClosed,
                    style: SupportWorkText.sans(
                      fontSize: 13,
                      color: SupportWorkColors.textSecondary,
                    ),
                  )
                else ...[
                  if (ticket.assignedTo == null)
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 9,
                      ),
                      decoration: BoxDecoration(
                        color: SupportWorkColors.cyanSoft.withValues(
                          alpha: 0.45,
                        ),
                        borderRadius: SupportWorkRadius.controlBorder,
                        border: Border.all(color: SupportWorkColors.cyanBorder),
                      ),
                      child: Row(
                        children: [
                          const Icon(
                            CupertinoIcons.person_badge_plus,
                            size: 15,
                            color: SupportWorkColors.cyan,
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              'Nhận xử lý để phản hồi và thực hiện nghiệp vụ.',
                              style: SupportWorkText.sans(
                                fontSize: 13,
                                fontWeight: FontWeight.w600,
                                color: SupportWorkColors.text,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  if (widget.error != null)
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 9,
                      ),
                      decoration: BoxDecoration(
                        color: SupportWorkColors.errorSoft,
                        borderRadius: SupportWorkRadius.controlBorder,
                        border: Border.all(
                          color: SupportWorkColors.errorBorder,
                        ),
                      ),
                      child: Text(
                        widget.error!,
                        style: SupportWorkText.sans(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: SupportWorkColors.error,
                        ),
                      ),
                    ),
                  for (final blocker in blockers)
                    Container(
                      padding: const EdgeInsets.fromLTRB(12, 10, 10, 10),
                      decoration: BoxDecoration(
                        color: SupportWorkColors.errorSoft.withValues(
                          alpha: 0.55,
                        ),
                        borderRadius: SupportWorkRadius.controlBorder,
                        border: Border.all(
                          color: SupportWorkColors.errorBorder,
                        ),
                      ),
                      child: LayoutBuilder(
                        builder: (context, constraints) {
                          final narrow = constraints.maxWidth < 400;
                          final messageRow = Row(
                            children: [
                              const Icon(
                                CupertinoIcons.exclamationmark_circle_fill,
                                size: 16,
                                color: SupportWorkColors.error,
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  blocker.message,
                                  style: SupportWorkText.sans(
                                    fontSize: 13.5,
                                    fontWeight: FontWeight.w700,
                                    color: SupportWorkColors.text,
                                  ),
                                ),
                              ),
                            ],
                          );
                          final actionButton = FilledButton.icon(
                            onPressed: () => context.push(
                              '/support-case/${blocker.riskReportId}',
                            ),
                            style: FilledButton.styleFrom(
                              backgroundColor: SupportWorkColors.error,
                              foregroundColor: Colors.white,
                              minimumSize: const Size(0, 34),
                              padding: const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 6,
                              ),
                            ),
                            icon: const Icon(
                              CupertinoIcons.arrow_up_right_square,
                              size: 14,
                              color: Colors.white,
                            ),
                            label: const Text('Xử lý việc còn lại'),
                          );
                          if (narrow) {
                            return Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              spacing: 8,
                              children: [
                                messageRow,
                                Align(
                                  alignment: Alignment.centerRight,
                                  child: actionButton,
                                ),
                              ],
                            );
                          }
                          return Row(
                            children: [
                              Expanded(child: messageRow),
                              const SizedBox(width: 12),
                              actionButton,
                            ],
                          );
                        },
                      ),
                    ),
                  if (steps.isNotEmpty)
                    Container(
                      decoration: BoxDecoration(
                        color: SupportWorkColors.bgPage,
                        borderRadius: SupportWorkRadius.controlBorder,
                        border: Border.all(color: SupportWorkColors.border),
                      ),
                      clipBehavior: Clip.antiAlias,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          InkWell(
                            onTap: () => setState(
                              () => _guideExpanded = !_guideExpanded,
                            ),
                            hoverColor: SupportWorkColors.panelElevated,
                            child: Padding(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 9,
                              ),
                              child: Row(
                                children: [
                                  const Icon(
                                    CupertinoIcons.list_bullet,
                                    size: 14,
                                    color: SupportWorkColors.textSecondary,
                                  ),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: Text(
                                      '${SupportTicketStrings.handlingGuide} (${_checkedSteps.length}/${steps.length} bước)',
                                      style: SupportWorkText.sans(
                                        fontSize: 12.5,
                                        fontWeight: FontWeight.w700,
                                        color: SupportWorkColors.textSecondary,
                                      ),
                                    ),
                                  ),
                                  Icon(
                                    _guideExpanded
                                        ? CupertinoIcons.chevron_up
                                        : CupertinoIcons.chevron_down,
                                    size: 13.5,
                                    color: SupportWorkColors.textMuted,
                                  ),
                                ],
                              ),
                            ),
                          ),
                          if (_guideExpanded) ...[
                            const Divider(
                              height: 1,
                              color: SupportWorkColors.border,
                            ),
                            Padding(
                              padding: const EdgeInsets.fromLTRB(
                                12,
                                8,
                                12,
                                10,
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                  for (var i = 0; i < steps.length; i++)
                                    _ChecklistRow(
                                      label: steps[i],
                                      checked: _checkedSteps.contains(i),
                                      darkHud: true,
                                      onChanged: (value) => setState(() {
                                        if (value) {
                                          _checkedSteps.add(i);
                                        } else {
                                          _checkedSteps.remove(i);
                                        }
                                      }),
                                    ),
                                  const SizedBox(height: 6),
                                  Text(
                                    completionHint,
                                    style: SupportWorkText.sans(
                                      fontSize: 12,
                                      color: SupportWorkColors.textMuted,
                                      height: 1.45,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                ],
              ],
            ),
          ),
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
