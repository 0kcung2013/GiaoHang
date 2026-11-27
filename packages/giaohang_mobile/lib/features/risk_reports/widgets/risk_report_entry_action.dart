import 'package:flutter/material.dart';
import '../../../core/theme/mobile_ui_style.dart';
import 'package:giaohang_design/giaohang_design.dart';

class RiskReportEntryAction extends StatelessWidget {
  const RiskReportEntryAction({
    required this.onPressed,
    this.label = 'Báo cáo sự cố',
    this.dark = false,
    super.key,
  });

  final VoidCallback? onPressed;
  final String label;
  final bool dark;

  @override
  Widget build(BuildContext context) {
    final foreground = dark
        ? MobileUiStyle.of(context).textOnDark
        : MobileUiStyle.of(context).textSecondary;
    final background = dark
        ? MobileUiStyle.of(context).bgDarkCard
        : MobileUiStyle.of(context).bgCard;
    return Semantics(
      button: true,
      enabled: onPressed != null,
      label: label,
      child: Material(
        color: background,
        borderRadius: MobileUiStyle.of(context).radius.md,
        child: InkWell(
          onTap: onPressed,
          borderRadius: MobileUiStyle.of(context).radius.md,
          child: Container(
            key: const ValueKey('risk-report-entry-surface'),
            constraints: const BoxConstraints(minHeight: 48),
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.lg,
              vertical: AppSpacing.md,
            ),
            decoration: BoxDecoration(
              color: background,
              borderRadius: MobileUiStyle.of(context).radius.md,
              border: Border.all(
                color: dark
                    ? MobileUiStyle.of(context).warning
                    : MobileUiStyle.of(context).border,
              ),
              boxShadow: dark ? AppShadow.elevated : AppShadow.subtle,
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  Icons.report_problem_outlined,
                  color: MobileUiStyle.of(context).warning,
                  size: 20,
                ),
                const SizedBox(width: AppSpacing.sm),
                Flexible(
                  child: Text(
                    label,
                    style: AppTextStyles.labelMedium.copyWith(
                      color: foreground,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
