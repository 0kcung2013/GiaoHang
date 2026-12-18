import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

import '../../support/widgets/support_work_theme.dart';
import '../constants/custody_strings.dart';
import '../models/custody_escalation.dart';

/// Thanh các bước leo thang 0 / 10 / 30 / 60 phút cho vụ mất GPS khi giữ hàng.
class CustodyEscalationCard extends StatelessWidget {
  const CustodyEscalationCard({
    required this.escalation,
    required this.now,
    this.onOpenDriver,
    this.onOpenCustomer,
    this.onRecordAdmin,
    this.onGoToVerdict,
    super.key,
  });

  final CustodyEscalation escalation;
  final DateTime now;
  final VoidCallback? onOpenDriver;
  final VoidCallback? onOpenCustomer;
  final VoidCallback? onRecordAdmin;
  final VoidCallback? onGoToVerdict;

  @override
  Widget build(BuildContext context) {
    final active = escalation.activeStep;
    return Container(
      key: const Key('custody-escalation-card'),
      decoration: BoxDecoration(
        color: SupportWorkColors.panel,
        borderRadius: SupportWorkRadius.modalBorder,
        border: Border.all(color: SupportWorkColors.border),
        boxShadow: SupportWorkColors.cardShadow,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 11, 14, 11),
            child: Row(
              children: [
                const Icon(
                  CupertinoIcons.timer,
                  size: 15,
                  color: SupportWorkColors.cyan,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text.rich(
                    TextSpan(
                      text: CustodyStrings.escalationTitle,
                      style: SupportWorkText.sans(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        color: SupportWorkColors.text,
                      ),
                      children: [
                        TextSpan(
                          text: '  ${CustodyStrings.escalationSubtitle}',
                          style: SupportWorkText.sans(
                            fontSize: 12,
                            color: SupportWorkColors.textMuted,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
          const Divider(height: 1, color: SupportWorkColors.border),
          Padding(
            padding: const EdgeInsets.fromLTRB(8, 14, 8, 12),
            child: LayoutBuilder(
              builder: (context, constraints) {
                final steps = escalation.steps;
                // Cột ngữ cảnh hẹp: xếp các bước theo chiều dọc để chữ không bị ép.
                if (constraints.maxWidth < 440) {
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    spacing: 10,
                    children: [
                      for (var i = 0; i < steps.length; i++)
                        _StepRow(index: i, step: steps[i]),
                    ],
                  );
                }
                return Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    for (var i = 0; i < steps.length; i++)
                      Expanded(
                        child: _StepColumn(
                          index: i,
                          step: steps[i],
                          isFirst: i == 0,
                          isLast: i == steps.length - 1,
                          nextDone:
                              i + 1 < steps.length &&
                              steps[i + 1].state == CustodyStepState.done,
                        ),
                      ),
                  ],
                );
              },
            ),
          ),
          if (escalation.resolvedSafe)
            const _Notice(
              tone: SupportWorkColors.success,
              soft: SupportWorkColors.successSoft,
              border: SupportWorkColors.successBorder,
              icon: CupertinoIcons.checkmark_seal_fill,
              text: CustodyStrings.stopped,
            )
          else if (active != null)
            _ActiveStepPanel(
              step: active,
              now: now,
              escalation: escalation,
              onOpenDriver: onOpenDriver,
              onOpenCustomer: onOpenCustomer,
              onRecordAdmin: onRecordAdmin,
              onGoToVerdict: onGoToVerdict,
            ),
        ],
      ),
    );
  }
}

({Color tone, IconData icon}) _stepLook(CustodyStep step) {
  return switch (step.state) {
    CustodyStepState.done => (
      tone: SupportWorkColors.success,
      icon: CupertinoIcons.checkmark,
    ),
    CustodyStepState.overdue => (
      tone: SupportWorkColors.error,
      icon: CupertinoIcons.bell_fill,
    ),
    CustodyStepState.current => (
      tone: SupportWorkColors.warning,
      icon: CupertinoIcons.bell_fill,
    ),
    CustodyStepState.skipped => (
      tone: SupportWorkColors.textMuted,
      icon: CupertinoIcons.minus,
    ),
    CustodyStepState.upcoming => (
      tone: SupportWorkColors.textMuted,
      icon: CupertinoIcons.circle,
    ),
  };
}

class _StepDot extends StatelessWidget {
  const _StepDot({required this.step, this.size = 28});

  final CustodyStep step;
  final double size;

  @override
  Widget build(BuildContext context) {
    final look = _stepLook(step);
    final done = step.state == CustodyStepState.done;
    return Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: done ? SupportWorkColors.success : Colors.white,
        border: Border.all(
          color: step.isActive || done
              ? look.tone
              : SupportWorkColors.borderStrong,
          width: 2,
        ),
      ),
      child: Icon(
        look.icon,
        size: done ? size / 2 : size * 0.43,
        color: done ? Colors.white : look.tone,
      ),
    );
  }
}

class _StepRow extends StatelessWidget {
  const _StepRow({required this.index, required this.step});

  final int index;
  final CustodyStep step;

  @override
  Widget build(BuildContext context) {
    final look = _stepLook(step);
    final skipped = step.state == CustodyStepState.skipped;
    final detail = skipped ? CustodyStrings.skipped : step.result;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _StepDot(step: step, size: 24),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  CustodyStrings.stepTitle(index),
                  style: SupportWorkText.sans(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w700,
                    color: step.isActive ? look.tone : SupportWorkColors.text,
                  ),
                ),
                Text(
                  [
                    CustodyStrings.minuteLabel(step.minute, step.dueAt),
                    ?detail,
                  ].join(' · '),
                  style: SupportWorkText.sans(
                    fontSize: 11.5,
                    color: SupportWorkColors.textSecondary,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _StepColumn extends StatelessWidget {
  const _StepColumn({
    required this.index,
    required this.step,
    required this.isFirst,
    required this.isLast,
    required this.nextDone,
  });

  final int index;
  final CustodyStep step;
  final bool isFirst;
  final bool isLast;
  final bool nextDone;

  @override
  Widget build(BuildContext context) {
    final done = step.state == CustodyStepState.done;
    final overdue = step.state == CustodyStepState.overdue;
    final current = step.state == CustodyStepState.current;
    final skipped = step.state == CustodyStepState.skipped;
    final lineLeft = done
        ? SupportWorkColors.success
        : SupportWorkColors.border;
    final lineRight = done && nextDone
        ? SupportWorkColors.success
        : SupportWorkColors.border;

    return Column(
      children: [
        SizedBox(
          height: 28,
          child: Row(
            children: [
              Expanded(
                child: isFirst
                    ? const SizedBox.shrink()
                    : Container(height: 3, color: lineLeft),
              ),
              _StepDot(step: step),
              Expanded(
                child: isLast
                    ? const SizedBox.shrink()
                    : Container(height: 3, color: lineRight),
              ),
            ],
          ),
        ),
        const SizedBox(height: 6),
        Text(
          CustodyStrings.minuteLabel(step.minute, step.dueAt),
          textAlign: TextAlign.center,
          style: SupportWorkText.mono(
            fontSize: 10.5,
            color: SupportWorkColors.textMuted,
          ),
        ),
        const SizedBox(height: 2),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 4),
          child: Text(
            CustodyStrings.stepTitle(index),
            textAlign: TextAlign.center,
            style: SupportWorkText.sans(
              fontSize: 12,
              fontWeight: FontWeight.w700,
              color: overdue
                  ? SupportWorkColors.error
                  : current
                  ? SupportWorkColors.warning
                  : skipped
                  ? SupportWorkColors.textMuted
                  : SupportWorkColors.text,
            ),
          ),
        ),
        if (step.result != null || skipped) ...[
          const SizedBox(height: 2),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4),
            child: Text(
              skipped ? CustodyStrings.skipped : step.result!,
              textAlign: TextAlign.center,
              style: SupportWorkText.sans(
                fontSize: 11,
                color: done
                    ? SupportWorkColors.success
                    : SupportWorkColors.textSecondary,
              ),
            ),
          ),
        ],
      ],
    );
  }
}

class _ActiveStepPanel extends StatelessWidget {
  const _ActiveStepPanel({
    required this.step,
    required this.now,
    required this.escalation,
    this.onOpenDriver,
    this.onOpenCustomer,
    this.onRecordAdmin,
    this.onGoToVerdict,
  });

  final CustodyStep step;
  final DateTime now;
  final CustodyEscalation escalation;
  final VoidCallback? onOpenDriver;
  final VoidCallback? onOpenCustomer;
  final VoidCallback? onRecordAdmin;
  final VoidCallback? onGoToVerdict;

  @override
  Widget build(BuildContext context) {
    final overdue = step.state == CustodyStepState.overdue;
    final timing = overdue
        ? CustodyStrings.overdueBy(now.difference(step.dueAt))
        : CustodyStrings.dueIn(step.dueAt.difference(now));
    final help = switch (step.kind) {
      CustodyStepKind.callDriver => CustodyStrings.callDriverHelp,
      CustodyStepKind.notifyParties => CustodyStrings.notifyHelp,
      _ => CustodyStrings.recoveryHelp,
    };
    final actions = <Widget>[
      if (step.kind == CustodyStepKind.callDriver && onOpenDriver != null)
        _ActionButton(
          key: const Key('custody-open-driver'),
          icon: CupertinoIcons.phone_fill,
          label: CustodyStrings.openDriverChannel,
          onPressed: onOpenDriver,
          primary: true,
        ),
      if (step.kind == CustodyStepKind.notifyParties) ...[
        if (escalation.customerNotifiedAt == null && onOpenCustomer != null)
          _ActionButton(
            key: const Key('custody-open-customer'),
            icon: CupertinoIcons.paperplane_fill,
            label: CustodyStrings.openCustomerChannel,
            onPressed: onOpenCustomer,
            primary: true,
          ),
        if (escalation.adminNotifiedAt == null)
          _ActionButton(
            key: const Key('custody-record-admin'),
            icon: CupertinoIcons.bell,
            label: CustodyStrings.recordAdmin,
            onPressed: onRecordAdmin,
          ),
      ],
      if (step.kind == CustodyStepKind.recovery && onGoToVerdict != null)
        _ActionButton(
          key: const Key('custody-go-verdict'),
          icon: CupertinoIcons.arrow_down,
          label: CustodyStrings.goToVerdict,
          onPressed: onGoToVerdict,
          primary: true,
        ),
    ];

    return _Notice(
      tone: overdue ? SupportWorkColors.error : SupportWorkColors.warning,
      soft: overdue
          ? SupportWorkColors.errorSoft
          : SupportWorkColors.warningSoft,
      border: overdue
          ? SupportWorkColors.errorBorder
          : SupportWorkColors.warningBorder,
      icon: CupertinoIcons.exclamationmark_triangle_fill,
      text: [
        timing,
        help,
        if (step.remindedAt != null)
          CustodyStrings.remindedAt(step.remindedAt!),
      ].join(' '),
      actions: actions,
    );
  }
}

class _Notice extends StatelessWidget {
  const _Notice({
    required this.tone,
    required this.soft,
    required this.border,
    required this.icon,
    required this.text,
    this.actions = const [],
  });

  final Color tone;
  final Color soft;
  final Color border;
  final IconData icon;
  final String text;
  final List<Widget> actions;

  @override
  Widget build(BuildContext context) => Container(
    margin: const EdgeInsets.fromLTRB(12, 0, 12, 12),
    padding: const EdgeInsets.all(10),
    decoration: BoxDecoration(
      color: soft,
      borderRadius: SupportWorkRadius.controlBorder,
      border: Border.all(color: border),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, size: 15, color: tone),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                text,
                style: SupportWorkText.sans(
                  fontSize: 12.5,
                  color: SupportWorkColors.text,
                  height: 1.4,
                ),
              ),
            ),
          ],
        ),
        if (actions.isNotEmpty) ...[
          const SizedBox(height: 8),
          Wrap(spacing: 8, runSpacing: 8, children: actions),
        ],
      ],
    ),
  );
}

class _ActionButton extends StatelessWidget {
  const _ActionButton({
    required this.icon,
    required this.label,
    required this.onPressed,
    this.primary = false,
    super.key,
  });

  final IconData icon;
  final String label;
  final VoidCallback? onPressed;
  final bool primary;

  @override
  Widget build(BuildContext context) {
    final style = primary
        ? FilledButton.styleFrom(
            backgroundColor: SupportWorkColors.cyan,
            foregroundColor: Colors.white,
            visualDensity: VisualDensity.compact,
            textStyle: SupportWorkText.sans(
              fontSize: 12.5,
              fontWeight: FontWeight.w700,
            ),
          )
        : OutlinedButton.styleFrom(
            foregroundColor: SupportWorkColors.text,
            backgroundColor: Colors.white,
            side: const BorderSide(color: SupportWorkColors.borderStrong),
            visualDensity: VisualDensity.compact,
            textStyle: SupportWorkText.sans(
              fontSize: 12.5,
              fontWeight: FontWeight.w700,
            ),
          );
    final iconWidget = Icon(icon, size: 14);
    return primary
        ? FilledButton.icon(
            onPressed: onPressed,
            style: style,
            icon: iconWidget,
            label: Text(label),
          )
        : OutlinedButton.icon(
            onPressed: onPressed,
            style: style,
            icon: iconWidget,
            label: Text(label),
          );
  }
}
