import 'package:flutter/material.dart';
import 'package:giaohang_design/giaohang_design.dart';
import 'package:giaohang_domain/giaohang_domain.dart';

import '../../support/widgets/support_work_theme.dart';

class SupportReturnProgress extends StatelessWidget {
  const SupportReturnProgress({
    required this.mission,
    this.fallbackInstruction,
    super.key,
  });

  final OrderReturn? mission;
  final String? fallbackInstruction;

  @override
  Widget build(BuildContext context) {
    final item = mission;
    final label = switch (item?.status) {
      OrderReturnStatus.approved => 'Đã gửi lệnh cho tài xế',
      OrderReturnStatus.returning => 'Tài xế đang di chuyển về điểm hoàn',
      OrderReturnStatus.returned => 'Đã hoàn hàng và lưu bằng chứng',
      OrderReturnStatus.cancelled => 'Đã hủy hoàn để giao lại cho khách',
      null => 'Đang đồng bộ nhiệm vụ hoàn đơn',
    };
    final icon = switch (item?.status) {
      OrderReturnStatus.returned => Icons.check_circle_outline_rounded,
      OrderReturnStatus.cancelled => Icons.cancel_outlined,
      OrderReturnStatus.approved ||
      OrderReturnStatus.returning ||
      null => Icons.local_shipping_outlined,
    };
    final (Color accent, Color background, Color borderColor) =
        switch (item?.status) {
          OrderReturnStatus.returned => (
            SupportWorkColors.success,
            SupportWorkColors.successSoft,
            SupportWorkColors.successBorder,
          ),
          OrderReturnStatus.cancelled => (
            SupportWorkColors.error,
            SupportWorkColors.errorSoft,
            SupportWorkColors.errorBorder,
          ),
          OrderReturnStatus.approved ||
          OrderReturnStatus.returning ||
          null => (
            SupportWorkColors.cyan,
            SupportWorkColors.cyanSoft,
            SupportWorkColors.cyanBorder,
          ),
        };
    final step = switch (item?.status) {
      OrderReturnStatus.approved => 0,
      OrderReturnStatus.returning => 1,
      OrderReturnStatus.returned => 2,
      OrderReturnStatus.cancelled || null => -1,
    };

    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: background,
        borderRadius: SupportWorkRadius.modalBorder,
        border: Border.all(color: borderColor),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 34,
                height: 34,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: SupportWorkColors.panel,
                  borderRadius: SupportWorkRadius.controlBorder,
                  border: Border.all(color: borderColor),
                ),
                child: Icon(icon, color: accent, size: 18),
              ),
              const SizedBox(width: AppSpacing.sm + 2),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      label,
                      style: SupportWorkText.sans(
                        fontSize: 13.5,
                        color: SupportWorkColors.text,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Padding(
                          padding: const EdgeInsets.only(top: 1),
                          child: Icon(
                            Icons.location_on_outlined,
                            size: 13.5,
                            color: accent,
                          ),
                        ),
                        const SizedBox(width: 4),
                        Expanded(
                          child: Text(
                            item?.destinationAddress ??
                                fallbackInstruction ??
                                'Vui lòng chờ dữ liệu realtime.',
                            style: SupportWorkText.sans(
                              fontSize: 12.5,
                              color: SupportWorkColors.textSecondary,
                              height: 1.35,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
          if (step >= 0) ...[
            const SizedBox(height: 12),
            _ReturnStepBar(currentStep: step, accent: accent),
          ],
        ],
      ),
    );
  }
}

class _ReturnStepBar extends StatelessWidget {
  const _ReturnStepBar({required this.currentStep, required this.accent});

  final int currentStep;
  final Color accent;

  static const _labels = ['Duyệt hoàn', 'Đang hoàn', 'Đã trả hàng'];

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        for (var i = 0; i < _labels.length; i++) ...[
          _StepPill(
            label: _labels[i],
            done: i < currentStep || (currentStep == 2 && i == 2),
            active: i == currentStep && currentStep < 2,
            accent: accent,
          ),
          if (i < _labels.length - 1)
            Expanded(
              child: Container(
                height: 2,
                margin: const EdgeInsets.symmetric(horizontal: 6),
                color: i < currentStep
                    ? accent
                    : SupportWorkColors.borderStrong.withValues(alpha: 0.6),
              ),
            ),
        ],
      ],
    );
  }
}

class _StepPill extends StatelessWidget {
  const _StepPill({
    required this.label,
    required this.done,
    required this.active,
    required this.accent,
  });

  final String label;
  final bool done;
  final bool active;
  final Color accent;

  @override
  Widget build(BuildContext context) {
    final fg = (done || active) ? accent : SupportWorkColors.textMuted;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 18,
          height: 18,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: done
                ? accent
                : (active
                    ? SupportWorkColors.panel
                    : SupportWorkColors.panel.withValues(alpha: 0.7)),
            shape: BoxShape.circle,
            border: Border.all(
              color: (done || active) ? accent : SupportWorkColors.borderStrong,
              width: active ? 2 : 1.2,
            ),
          ),
          child: done
              ? const Icon(Icons.check_rounded, size: 12, color: Colors.white)
              : (active
                  ? Container(
                      width: 6,
                      height: 6,
                      decoration: BoxDecoration(
                        color: accent,
                        shape: BoxShape.circle,
                      ),
                    )
                  : null),
        ),
        const SizedBox(width: 5),
        Text(
          label,
          style: SupportWorkText.sans(
            fontSize: 11.5,
            fontWeight: (done || active) ? FontWeight.w700 : FontWeight.w500,
            color: fg,
          ),
        ),
      ],
    );
  }
}
