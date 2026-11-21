import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:giaohang_design/giaohang_design.dart';
import 'package:go_router/go_router.dart';

import '../dashboard_strings.dart';

class DashboardCreateDeliveryHero extends StatelessWidget {
  const DashboardCreateDeliveryHero({super.key, required this.isFirstDelivery});

  final bool isFirstDelivery;

  @override
  Widget build(BuildContext context) {
    void createOrder() => context.push('/customer/create-order');

    return Material(
      color: AppColors.bgWarm,
      shape: const RoundedRectangleBorder(
        borderRadius: AppRadius.xl2,
        side: BorderSide(color: AppColors.border),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: createOrder,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const _DispatchPreview(),
            Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.lg,
                0,
                AppSpacing.lg,
                AppSpacing.lg,
              ),
              child: Ink(
                decoration: const BoxDecoration(
                  color: AppColors.accent,
                  borderRadius: AppRadius.md,
                ),
                child: Semantics(
                  label: DashboardStrings.createDeliverySemantics(
                    isFirstDelivery: isFirstDelivery,
                  ),
                  excludeSemantics: true,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.lg,
                      vertical: AppSpacing.md,
                    ),
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(minHeight: 28),
                      child: Row(
                        children: [
                          Expanded(
                            child: Text(
                              DashboardStrings.createDelivery,
                              style: AppTextStyles.labelLarge.copyWith(
                                color: AppColors.primary,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ),
                          const Icon(Icons.arrow_forward_rounded, size: 20),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _DispatchPreview extends StatelessWidget {
  const _DispatchPreview();

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final textWidth = MediaQuery.textScalerOf(
          context,
        ).scale(AppTextStyles.displayLarge.fontSize!);
        final showsArt = constraints.maxWidth >= textWidth * 8;
        final artWidth = showsArt
            ? math.min(244.0, constraints.maxWidth * 0.47)
            : 0.0;
        const artHeight = 124.0;
        return Stack(
          children: [
            if (showsArt)
              PositionedDirectional(
                end: 0,
                bottom: 0,
                width: artWidth,
                height: artHeight,
                child: ShaderMask(
                  blendMode: BlendMode.dstIn,
                  shaderCallback: (bounds) =>
                      const LinearGradient(
                        begin: AlignmentDirectional.centerStart,
                        end: AlignmentDirectional.centerEnd,
                        colors: [Colors.transparent, Colors.white],
                        stops: [0, 0.23],
                      ).createShader(
                        bounds,
                        textDirection: Directionality.of(context),
                      ),
                  child: ClipRect(
                    child: OverflowBox(
                      alignment: AlignmentDirectional.centerEnd,
                      minWidth: artHeight * 1.78,
                      maxWidth: artHeight * 1.78,
                      child: Image.asset(
                        DashboardStrings.courierIllustrationAsset,
                        fit: BoxFit.cover,
                        cacheWidth:
                            (artHeight *
                                    1.78 *
                                    MediaQuery.devicePixelRatioOf(context))
                                .ceil()
                                .clamp(1, 1200),
                        excludeFromSemantics: true,
                      ),
                    ),
                  ),
                ),
              ),
            Padding(
              padding: EdgeInsetsDirectional.fromSTEB(
                AppSpacing.lg,
                AppSpacing.xl,
                showsArt ? artWidth + AppSpacing.xs : AppSpacing.lg,
                AppSpacing.lg,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    DashboardStrings.heroTitle,
                    style: AppTextStyles.displayLarge.copyWith(
                      color: AppColors.primary,
                      fontWeight: FontWeight.w800,
                      letterSpacing: -1.1,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.md),
                  const _ShipmentStop(
                    icon: Icons.radio_button_checked_rounded,
                    color: AppColors.markerPickup,
                    label: DashboardStrings.pickupPrompt,
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  const _ShipmentStop(
                    icon: Icons.location_on_outlined,
                    color: AppColors.markerDrop,
                    label: DashboardStrings.deliveryPrompt,
                  ),
                ],
              ),
            ),
          ],
        );
      },
    );
  }
}

class _ShipmentStop extends StatelessWidget {
  const _ShipmentStop({
    required this.icon,
    required this.color,
    required this.label,
  });

  final IconData icon;
  final Color color;
  final String label;

  @override
  Widget build(BuildContext context) => Row(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Icon(icon, color: color, size: 18),
      const SizedBox(width: AppSpacing.sm),
      Expanded(
        child: Text(
          label,
          style: AppTextStyles.labelMedium.copyWith(color: AppColors.primary),
        ),
      ),
    ],
  );
}
