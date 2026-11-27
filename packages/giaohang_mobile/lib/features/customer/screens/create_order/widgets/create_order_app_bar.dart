import 'package:flutter/material.dart';
import 'package:giaohang_design/giaohang_design.dart';

class CreateOrderAppBar extends StatelessWidget implements PreferredSizeWidget {
  const CreateOrderAppBar({
    super.key,
    this.onBack,
    required this.stepLabel,
    required this.sectionLabel,
  });

  final VoidCallback? onBack;
  final String stepLabel;
  final String sectionLabel;

  @override
  Size get preferredSize =>
      const Size.fromHeight(kToolbarHeight + AppSpacing.sm);

  @override
  Widget build(BuildContext context) {
    return AppBar(
      toolbarHeight: preferredSize.height,
      centerTitle: false,
      titleSpacing: AppSpacing.sm,
      leadingWidth: 60,
      leading: Padding(
        padding: const EdgeInsetsDirectional.only(start: AppSpacing.md),
        child: IconButton(
          onPressed: onBack ?? () => Navigator.of(context).maybePop(),
          tooltip: MaterialLocalizations.of(context).backButtonTooltip,
          icon: const Icon(Icons.arrow_back_rounded, size: 21),
          style: IconButton.styleFrom(
            foregroundColor: SoftMinimalismColors.ink,
            minimumSize: const Size(48, 48),
          ),
        ),
      ),
      title: Text(
        sectionLabel,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: AppTextStyles.headingMedium.copyWith(
          color: SoftMinimalismColors.ink,
          fontWeight: FontWeight.w800,
        ),
      ),
      actions: [
        Container(
          margin: const EdgeInsetsDirectional.only(end: AppSpacing.screenH),
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.md,
            vertical: AppSpacing.sm,
          ),
          decoration: const BoxDecoration(
            color: SoftMinimalismColors.tint,
            borderRadius: AppRadius.full,
          ),
          child: Text(
            stepLabel,
            semanticsLabel: 'Bước $stepLabel',
            style: AppTextStyles.labelMedium.copyWith(
              color: SoftMinimalismColors.ink,
            ),
          ),
        ),
      ],
      backgroundColor: SoftMinimalismColors.background,
      elevation: 0,
      scrolledUnderElevation: 0,
      surfaceTintColor: Colors.transparent,
    );
  }
}
