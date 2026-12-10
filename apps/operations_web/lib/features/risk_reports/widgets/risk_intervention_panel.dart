import 'package:flutter/material.dart';
import 'package:giaohang_design/giaohang_design.dart';
import 'package:giaohang_domain/giaohang_domain.dart'
    show OrderReturn, ReturnApprovalDraft;
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../returns/data/support_order_return_repository.dart';
import '../../returns/dialogs/support_return_approval_dialog.dart';
import '../../returns/services/return_route_quote_service.dart';
import '../../returns/widgets/support_return_progress.dart';
import '../../support/widgets/support_work_theme.dart';
import '../dialogs/risk_operation_dialogs.dart';
import '../models/risk_report.dart';
import '../constants/risk_report_strings.dart';
import 'risk_internal_notes_section.dart';

typedef RiskDecisionCallback =
    Future<void> Function(RiskInterventionState decision, String? instruction);

class RiskInterventionPanel extends StatefulWidget {
  const RiskInterventionPanel({
    required this.report,
    required this.intervention,
    required this.orderStatus,
    required this.onHoldBeforePickup,
    required this.onDecision,
    this.onApproveReturn,
    required this.onConfirmCustody,
    required this.onResumeOrder,
    required this.onAddNote,
    this.notes = const [],
    this.canManage = true,
    this.submitting = false,
    this.canAddNote,
    this.managementBlockedMessage,
    this.showInternalNotes = true,
    super.key,
  });

  final RiskReport report;
  final RiskIntervention intervention;
  final String orderStatus;
  final Future<void> Function() onHoldBeforePickup;
  final RiskDecisionCallback onDecision;
  final Future<void> Function(ReturnApprovalDraft draft)? onApproveReturn;
  final Future<void> Function() onConfirmCustody;
  final Future<void> Function() onResumeOrder;
  final Future<void> Function(String body) onAddNote;
  final List<RiskReportNote> notes;
  final bool canManage;
  final bool submitting;
  final bool? canAddNote;
  final String? managementBlockedMessage;
  final bool showInternalNotes;

  @override
  State<RiskInterventionPanel> createState() => _RiskInterventionPanelState();
}

class _RiskInterventionPanelState extends State<RiskInterventionPanel> {
  bool _running = false;

  bool get _busy => _running || widget.submitting;

  bool get _beforePickup =>
      const ['assigned', 'picking_up'].contains(widget.orderStatus) &&
      !widget.report.order.hasPickedUp;

  @override
  Widget build(BuildContext context) {
    final isDark = isSupportWorkSurface(context);
    final highlightDecision = isDark && widget.canManage;
    return Container(
      padding: EdgeInsets.all(isDark ? 14 : AppSpacing.lg),
      decoration: BoxDecoration(
        color: highlightDecision
            ? SupportWorkColors.selectedRow
            : isDark
            ? SupportWorkColors.panel
            : AppColors.bgCard,
        borderRadius: isDark ? SupportWorkRadius.modalBorder : AppRadius.lg,
        border: Border.all(
          color: highlightDecision
              ? SupportWorkColors.cyanBorder
              : isDark
              ? SupportWorkColors.border
              : AppColors.border,
          width: highlightDecision ? 1.2 : 1,
        ),
        boxShadow: isDark ? SupportWorkColors.cardShadow : AppShadow.subtle,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                Icons.gavel_rounded,
                size: 18,
                color: highlightDecision
                    ? SupportWorkColors.cyan
                    : isDark
                    ? SupportWorkColors.textSecondary
                    : AppColors.accent,
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      widget.showInternalNotes
                          ? 'Xác minh đơn hàng'
                          : RiskReportStrings.supportOperation,
                      style: isDark
                          ? SupportWorkText.sans(
                              fontSize: 15,
                              fontWeight: FontWeight.w700,
                              color: SupportWorkColors.text,
                            )
                          : AppTextStyles.headingSmall,
                    ),
                    if (!widget.showInternalNotes &&
                        widget.canManage &&
                        widget.intervention.state ==
                            RiskInterventionState.awaitingTriage)
                      Padding(
                        padding: const EdgeInsets.only(top: 2),
                        child: Text(
                          'Đối chiếu lộ trình và liên hệ trước khi chọn quyết định.',
                          style: isDark
                              ? SupportWorkText.sans(
                                  fontSize: 12.5,
                                  color: SupportWorkColors.textSecondary,
                                )
                              : AppTextStyles.bodySmall.copyWith(
                                  fontSize: 12,
                                  color: AppColors.textSecondary,
                                ),
                        ),
                      ),
                  ],
                ),
              ),
            ],
          ),
          if (widget.showInternalNotes) ...[
            const SizedBox(height: AppSpacing.xs),
            Text(
              RiskReportStrings.verifyBeforeDecision,
              style: AppTextStyles.bodySmall.copyWith(
                color: isDark
                    ? SupportWorkColors.textSecondary
                    : AppColors.textSecondary,
              ),
            ),
          ],
          const SizedBox(height: AppSpacing.md),
          ..._operationalActions(context),
          if (widget.showInternalNotes) ...[
            const SizedBox(height: AppSpacing.md),
            RiskInternalNotesSection(
              notes: widget.notes,
              canManage: widget.canAddNote ?? widget.canManage,
              onAddNote: widget.onAddNote,
            ),
          ],
        ],
      ),
    );
  }

  List<Widget> _operationalActions(BuildContext context) {
    final intervention = widget.intervention;
    if (widget.report.requestsCargoCancellation &&
        widget.report.order.hasPickedUp &&
        intervention.state == RiskInterventionState.awaitingTriage) {
      return [const _InfoText(RiskReportStrings.cargoAcceptedResponsibility)];
    }
    if (!widget.canManage) {
      return [
        _InfoText(
          widget.managementBlockedMessage ??
              'Chỉ nhân viên đang phụ trách mới được can thiệp đơn.',
        ),
      ];
    }
    if (_beforePickup &&
        intervention.state == RiskInterventionState.handoffRequired) {
      return [_cancelDriverButton()];
    }
    if (intervention.state == RiskInterventionState.awaitingTriage) {
      if (_beforePickup) {
        if (widget.report.requestsCargoCancellation) {
          return [
            const _InfoText(RiskReportStrings.cargoVerificationHint),
            const SizedBox(height: AppSpacing.md),
            _cancelDriverButton(),
          ];
        }
        return [
          _SinglePanelAction(
            child: _PanelButton(
              key: const Key('release-driver-button'),
              label: widget.showInternalNotes
                  ? 'Giữ đơn & giải phóng tài xế'
                  : RiskReportStrings.handoffDriver,
              icon: Icons.pause_circle_outline_rounded,
              onTap: _busy
                  ? null
                  : widget.showInternalNotes
                  ? _confirmHoldBeforePickup
                  : _confirmCancelDriver,
            ),
          ),
          if (widget.showInternalNotes) ...[
            const SizedBox(height: AppSpacing.sm),
            const _InfoText(RiskReportStrings.releaseDriverExplanation),
          ],
        ];
      }
      if (widget.orderStatus == 'picking_up' ||
          widget.orderStatus == 'delivering') {
        final continueButton = _PanelButton(
          key: const Key('continue-delivery-button'),
          label: 'Tiếp tục giao',
          icon: Icons.play_arrow_rounded,
          secondary: !widget.showInternalNotes,
          onTap: _busy ? null : _confirmContinueDelivery,
        );
        final returnButton = _PanelButton(
          key: const Key('return-order-button'),
          label: 'Hoàn hàng',
          icon: Icons.keyboard_return_rounded,
          secondary: widget.showInternalNotes,
          onTap: _busy ? null : _requestReturn,
        );
        return [
          LayoutBuilder(
            builder: (context, constraints) {
              if (constraints.maxWidth >= 420) {
                return Row(
                  key: const Key('risk-intervention-decision-row'),
                  children: [
                    Expanded(child: continueButton),
                    const SizedBox(width: AppSpacing.md),
                    Expanded(child: returnButton),
                  ],
                );
              }
              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  continueButton,
                  const SizedBox(height: AppSpacing.sm),
                  returnButton,
                ],
              );
            },
          ),
          if (widget.showInternalNotes) ...[
            const SizedBox(height: AppSpacing.sm),
            const _InfoText(
              'Tài xế vẫn bận đến khi hoàn trả hoặc bàn giao hàng xong.',
            ),
          ],
        ];
      }
      return [
        const _InfoText('Đơn tiếp tục bình thường khi chưa có lệnh giữ.'),
      ];
    }
    if (intervention.state == RiskInterventionState.returnRequired) {
      return [
        StreamBuilder<OrderReturn?>(
          stream: SupportOrderReturnRepository(
            Supabase.instance.client,
          ).watchForOrder(widget.report.orderId),
          builder: (context, snapshot) => SupportReturnProgress(
            mission: snapshot.data,
            fallbackInstruction: intervention.instruction,
          ),
        ),
      ];
    }
    if (intervention.state == RiskInterventionState.handoffRequired) {
      return [
        _InfoText(intervention.instruction ?? 'Đang chờ xử lý hàng hóa.'),
        const SizedBox(height: AppSpacing.sm),
        _SinglePanelAction(
          child: _PanelButton(
            label: 'Xác nhận đã giải quyết hàng hóa',
            icon: Icons.task_alt_rounded,
            onTap: _busy ? null : _confirmCustodyResolved,
          ),
        ),
      ];
    }
    if (widget.orderStatus == 'risk_hold') {
      return [
        const _InfoText('Đơn đang tạm giữ và tài xế cũ đã được giải phóng.'),
        const SizedBox(height: AppSpacing.sm),
        _SinglePanelAction(
          child: _PanelButton(
            label: 'Cho phép phân công lại',
            icon: Icons.restart_alt_rounded,
            onTap: _busy ? null : _confirmResumeOrder,
          ),
        ),
      ];
    }
    return [_InfoText(_stateLabel(intervention.state))];
  }

  Future<void> _requestInstruction(RiskInterventionState decision) async {
    final instruction = await showRiskOperationInstructionDialog(
      context,
      decision,
    );
    if (instruction == null || !mounted) return;
    await _run(() => widget.onDecision(decision, instruction));
  }

  Future<void> _requestReturn() async {
    final callback = widget.onApproveReturn;
    if (callback == null) {
      await _requestInstruction(RiskInterventionState.returnRequired);
      return;
    }
    final draft = await showSupportReturnApprovalDialog(
      context: context,
      report: widget.report,
      quoteService: ReturnRouteQuoteService(Supabase.instance.client),
    );
    if (draft == null || !mounted) return;
    await _run(() => callback(draft));
  }

  Future<void> _confirmHoldBeforePickup() async {
    final confirmed = await showRiskOperationConfirmationDialog(
      context,
      title: RiskReportStrings.releaseDriverTitle,
      message: RiskReportStrings.releaseDriverConfirmation,
      confirmLabel: RiskReportStrings.releaseDriverConfirm,
      icon: Icons.pause_circle_outline_rounded,
    );
    if (confirmed && mounted) await _run(widget.onHoldBeforePickup);
  }

  Future<void> _confirmContinueDelivery() async {
    final confirmed = await showRiskOperationConfirmationDialog(
      context,
      title: 'Cho phép tiếp tục giao?',
      message:
          'Tài xế sẽ tiếp tục quy trình giao hàng hiện tại. Quyết định được ghi vào lịch sử xử lý.',
      confirmLabel: 'Tiếp tục giao',
      icon: Icons.play_arrow_rounded,
    );
    if (!confirmed || !mounted) return;
    await _run(
      () => widget.onDecision(RiskInterventionState.continueDelivery, null),
    );
  }

  Future<void> _confirmCancelDriver() async {
    final confirmed = await showRiskOperationConfirmationDialog(
      context,
      title: RiskReportStrings.cancelDriverTitle,
      message: RiskReportStrings.cancelDriverConfirmation,
      confirmLabel: 'Xác nhận',
      icon: Icons.cancel_rounded,
    );
    if (!confirmed || !mounted) return;
    await _run(widget.onHoldBeforePickup);
  }

  Widget _cancelDriverButton() => _SinglePanelAction(
    child: _PanelButton(
      key: const Key('release-driver-button'),
      label: RiskReportStrings.handoffDriver,
      icon: Icons.cancel_rounded,
      onTap: _busy ? null : _confirmCancelDriver,
    ),
  );

  Future<void> _confirmCustodyResolved() async {
    final confirmed = await showRiskOperationConfirmationDialog(
      context,
      title: 'Xác nhận hàng hóa đã an toàn?',
      message:
          'Chỉ xác nhận sau khi tài xế hoàn tất hoàn trả hoặc bàn giao và đơn vị nhận đã tiếp nhận hàng.',
      confirmLabel: 'Đã giải quyết',
      icon: Icons.inventory_2_outlined,
    );
    if (confirmed && mounted) await _run(widget.onConfirmCustody);
  }

  Future<void> _confirmResumeOrder() async {
    final confirmed = await showRiskOperationConfirmationDialog(
      context,
      title: 'Cho phép phân công lại?',
      message:
          'Đơn sẽ quay lại luồng điều phối và có thể được giao cho một tài xế khác.',
      confirmLabel: 'Cho phép',
      icon: Icons.restart_alt_rounded,
    );
    if (confirmed && mounted) await _run(widget.onResumeOrder);
  }

  Future<void> _run(Future<void> Function() action) async {
    if (_busy) return;
    setState(() => _running = true);
    try {
      await action();
    } finally {
      if (mounted) setState(() => _running = false);
    }
  }
}

class _InfoText extends StatelessWidget {
  const _InfoText(this.text);
  final String text;

  @override
  Widget build(BuildContext context) {
    final isDark = isSupportWorkSurface(context);
    return Text(
      text,
      style: isDark
          ? SupportWorkText.sans(
              fontSize: 13.5,
              color: SupportWorkColors.textSecondary,
              height: 1.45,
            )
          : AppTextStyles.bodySmall.copyWith(color: AppColors.textSecondary),
    );
  }
}

class _SinglePanelAction extends StatelessWidget {
  const _SinglePanelAction({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      if (constraints.maxWidth < 420) {
        return SizedBox(width: double.infinity, child: child);
      }
      return Align(
        alignment: Alignment.centerLeft,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minWidth: 220, maxWidth: 340),
          child: child,
        ),
      );
    },
  );
}

class _PanelButton extends StatelessWidget {
  const _PanelButton({
    super.key,
    required this.label,
    required this.icon,
    required this.onTap,
    this.secondary = false,
  });
  final String label;
  final IconData icon;
  final VoidCallback? onTap;
  final bool secondary;

  @override
  Widget build(BuildContext context) {
    final isDark = isSupportWorkSurface(context);
    return FilledButton.icon(
      onPressed: onTap,
      style: FilledButton.styleFrom(
        minimumSize: const Size(48, 42),
        backgroundColor: secondary
            ? (isDark ? SupportWorkColors.panelElevated : AppColors.bgCard)
            : (isDark ? SupportWorkColors.cyan : AppColors.accent),
        foregroundColor: secondary
            ? (isDark ? SupportWorkColors.text : AppColors.accent)
            : (isDark ? SupportWorkColors.textOnCyan : AppColors.textOnAccent),
        side: secondary
            ? BorderSide(
                color: isDark
                    ? SupportWorkColors.borderStrong
                    : AppColors.border,
              )
            : null,
        shape: RoundedRectangleBorder(
          borderRadius: isDark ? SupportWorkRadius.controlBorder : AppRadius.md,
        ),
        textStyle: isDark
            ? SupportWorkText.sans(fontSize: 13.5, fontWeight: FontWeight.w600)
            : AppTextStyles.labelMedium,
      ),
      icon: Icon(icon, size: 18),
      label: Text(label),
    );
  }
}

String _stateLabel(RiskInterventionState state) => switch (state) {
  RiskInterventionState.continueDelivery => 'Đã cho phép tài xế tiếp tục giao.',
  RiskInterventionState.heldBeforePickup => 'Đơn đã được tạm giữ.',
  RiskInterventionState.released => 'Tài xế đã được giải phóng.',
  _ => 'Đang xử lý quyết định vận hành.',
};
