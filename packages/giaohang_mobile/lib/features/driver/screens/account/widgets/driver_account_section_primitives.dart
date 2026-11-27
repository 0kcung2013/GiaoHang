import 'package:flutter/material.dart';
import '../../widgets/driver_ui_tokens.dart';
import 'package:giaohang_design/giaohang_design.dart';

import '../utils/driver_account_strings.dart';
import '../utils/driver_account_style.dart';

class DriverAccountSectionCard extends StatelessWidget {
  const DriverAccountSectionCard({super.key, required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) => Container(
    width: double.infinity,
    decoration: const BoxDecoration(
      color: DriverColors.bgCard,
      borderRadius: DriverAccountStyle.cardRadius,
      boxShadow: [
        BoxShadow(
          color: Color(0x080B1C30),
          blurRadius: 3,
          offset: Offset(0, 2),
        ),
      ],
    ),
    child: child,
  );
}

class DriverAccountSectionHeading extends StatelessWidget {
  const DriverAccountSectionHeading({
    super.key,
    required this.icon,
    required this.title,
    this.isProtected = false,
  });
  final IconData icon;
  final String title;
  final bool isProtected;

  @override
  Widget build(BuildContext context) => Row(
    children: [
      DriverAccountSectionIcon(icon: icon),
      const SizedBox(width: AppSpacing.sm),
      Expanded(child: Text(title, style: DriverAccountStyle.heading)),
      if (isProtected) ...[
        const SizedBox(width: AppSpacing.sm),
        Tooltip(
          message: DriverAccountStrings.adminApproval,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
            decoration: const BoxDecoration(
              color: DriverAccountStyle.tintLow,
              borderRadius: DriverRadius.full,
            ),
            child: Text(
              DriverAccountStrings.readOnly,
              style: DriverAccountStyle.caption,
            ),
          ),
        ),
      ],
    ],
  );
}

class DriverAccountSectionIcon extends StatelessWidget {
  const DriverAccountSectionIcon({super.key, required this.icon});
  final IconData icon;
  @override
  Widget build(BuildContext context) => Container(
    width: 32,
    height: 32,
    decoration: const BoxDecoration(
      color: DriverAccountStyle.tint,
      shape: BoxShape.circle,
    ),
    child: Icon(icon, color: DriverAccountStyle.secondary, size: 18),
  );
}

/// Cặp nhãn/giá trị xếp dọc khi chữ lớn hoặc không đủ chỗ.
class DriverAccountDetailRow extends StatelessWidget {
  const DriverAccountDetailRow({
    super.key,
    required this.label,
    required this.value,
    this.highlight = false,
  });
  final String label;
  final String value;
  final bool highlight;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      final stacked =
          constraints.maxWidth < 290 ||
          MediaQuery.textScalerOf(context).scale(14) > 18;
      final valueWidget = Container(
        padding: highlight
            ? const EdgeInsets.symmetric(horizontal: 12, vertical: 4)
            : EdgeInsets.zero,
        decoration: highlight
            ? const BoxDecoration(
                color: DriverAccountStyle.plate,
                borderRadius: DriverRadius.md,
              )
            : null,
        child: Text(
          value,
          textAlign: stacked ? TextAlign.start : TextAlign.end,
          style: DriverAccountStyle.value,
        ),
      );
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: AppSpacing.md),
        child: stacked
            ? Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(label, style: DriverAccountStyle.body),
                  const SizedBox(height: AppSpacing.sm),
                  valueWidget,
                ],
              )
            : Row(
                children: [
                  Expanded(
                    flex: 4,
                    child: Text(label, style: DriverAccountStyle.body),
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  Flexible(
                    flex: 6,
                    child: Align(
                      alignment: Alignment.centerRight,
                      child: valueWidget,
                    ),
                  ),
                ],
              ),
      );
    },
  );
}

class DriverAccountDivider extends StatelessWidget {
  const DriverAccountDivider({super.key});
  @override
  Widget build(BuildContext context) =>
      const Divider(height: 1, color: DriverAccountStyle.tint);
}
