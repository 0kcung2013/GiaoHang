import 'package:flutter/material.dart';
import 'package:giaohang_design/giaohang_design.dart';

class OrderDetailExpandable extends StatelessWidget {
  const OrderDetailExpandable({
    super.key,
    required this.title,
    required this.icon,
    required this.children,
  });

  final String title;
  final IconData icon;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final shape = RoundedRectangleBorder(
      borderRadius: AppRadius.lg,
      side: const BorderSide(color: AppColors.border),
    );
    return Material(
      color: AppColors.bgCard,
      shape: shape,
      clipBehavior: Clip.antiAlias,
      child: ExpansionTile(
        shape: const Border(),
        collapsedShape: const Border(),
        tilePadding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
        childrenPadding: const EdgeInsets.fromLTRB(
          AppSpacing.sm,
          0,
          AppSpacing.sm,
          AppSpacing.sm,
        ),
        leading: Icon(icon, color: AppColors.accent),
        title: Text(title, style: AppTextStyles.labelLarge),
        expandedCrossAxisAlignment: CrossAxisAlignment.stretch,
        children: children,
      ),
    );
  }
}
