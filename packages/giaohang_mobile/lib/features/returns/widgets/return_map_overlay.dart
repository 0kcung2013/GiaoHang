import 'package:flutter/material.dart';
import 'package:giaohang_design/giaohang_design.dart';

import '../../../core/theme/mobile_ui_style.dart';
import '../../../core/utils/delivery_map_utils.dart';
import '../models/return_map_snapshot.dart';
import '../utils/return_navigation_strings.dart';

/// Các controls nhỏ để dành phần lớn diện tích cho bản đồ.
class ReturnMapOverlay extends StatelessWidget {
  const ReturnMapOverlay({
    required this.state,
    required this.isReturnRoute,
    required this.previewFailed,
    required this.loading,
    required this.distance,
    required this.duration,
    required this.instruction,
    required this.onBack,
    required this.onStart,
    required this.onFollow,
    required this.onRetry,
    super.key,
  });
  final ReturnMapSnapshot state;
  final bool isReturnRoute;
  final bool previewFailed;
  final bool loading;
  final double? distance;
  final double? duration;
  final String instruction;
  final VoidCallback onBack;
  final VoidCallback onStart;
  final VoidCallback onFollow;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final style = MobileUiStyle.of(context);
    final canTapStart =
        isReturnRoute && state.canStart && !state.running && !loading;
    final hasError = previewFailed || (isReturnRoute && state.error != null);

    final Color startBg;
    final Color startFg;
    if (state.arrived) {
      startBg = style.success;
      startFg = Colors.white;
    } else if (state.running) {
      startBg = style.primary;
      startFg = style.textOnDark;
    } else {
      startBg = style.accent;
      startFg = style.textOnAccent;
    }

    return Stack(
      fit: StackFit.expand,
      children: [
        Positioned(
          top: 0,
          left: AppSpacing.lg,
          right: AppSpacing.lg,
          child: SafeArea(
            bottom: false,
            child: Padding(
              padding: const EdgeInsets.only(top: AppSpacing.sm),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _control(
                    context,
                    Icons.arrow_back_rounded,
                    ReturnNavigationStrings.back,
                    onBack,
                    key: const Key('return-map-back'),
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  Expanded(
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppSpacing.md,
                        vertical: AppSpacing.sm + 2,
                      ),
                      decoration: BoxDecoration(
                        color: style.bgCard,
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(color: style.border),
                        boxShadow: AppShadow.card,
                      ),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.center,
                        children: [
                          Container(
                            width: 38,
                            height: 38,
                            decoration: BoxDecoration(
                              color: state.arrived
                                  ? style.success
                                  : isReturnRoute
                                  ? style.accent
                                  : style.bgWarm,
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Icon(
                              state.arrived
                                  ? Icons.check_circle_rounded
                                  : isReturnRoute
                                  ? _maneuverIcon(state.step?.modifier)
                                  : Icons.location_on_rounded,
                              color: state.arrived
                                  ? Colors.white
                                  : isReturnRoute
                                  ? style.textOnAccent
                                  : style.info,
                              size: 22,
                            ),
                          ),
                          const SizedBox(width: AppSpacing.sm),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(
                                  instruction,
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                  style: AppTextStyles.labelLarge.copyWith(
                                    color: style.textPrimary,
                                    fontWeight: FontWeight.w800,
                                    height: 1.25,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                if (loading)
                                  Text(
                                    ReturnNavigationStrings.loadingRoute,
                                    style: AppTextStyles.labelSmall.copyWith(
                                      color: style.textSecondary,
                                      letterSpacing: 0,
                                    ),
                                  )
                                else if (distance != null)
                                  Wrap(
                                    crossAxisAlignment:
                                        WrapCrossAlignment.center,
                                    children: [
                                      Text(
                                        DeliveryMapUtils.formatDistance(
                                          distance!,
                                        ),
                                        style: AppTextStyles.labelSmall
                                            .copyWith(
                                              color: style.textSecondary,
                                              fontWeight: FontWeight.w700,
                                              letterSpacing: 0,
                                            ),
                                      ),
                                      if (duration != null) ...[
                                        Container(
                                          width: 3,
                                          height: 3,
                                          margin: const EdgeInsets.symmetric(
                                            horizontal: 6,
                                          ),
                                          decoration: BoxDecoration(
                                            color: style.accent,
                                            shape: BoxShape.circle,
                                          ),
                                        ),
                                        Text(
                                          DeliveryMapUtils.formatDuration(
                                            duration!,
                                          ),
                                          style: AppTextStyles.labelSmall
                                              .copyWith(
                                                color: style.textSecondary,
                                                fontWeight: FontWeight.w700,
                                                letterSpacing: 0,
                                              ),
                                        ),
                                      ],
                                    ],
                                  ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        Positioned(
          bottom: 0,
          left: AppSpacing.lg,
          right: AppSpacing.lg,
          child: SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.only(bottom: AppSpacing.sm),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (hasError) ...[
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppSpacing.md,
                        vertical: AppSpacing.sm,
                      ),
                      decoration: BoxDecoration(
                        color: style.bgCard,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(
                          color: style.error.withValues(alpha: 0.35),
                        ),
                        boxShadow: AppShadow.card,
                      ),
                      child: Row(
                        children: [
                          Icon(
                            Icons.error_outline_rounded,
                            size: 18,
                            color: style.error,
                          ),
                          const SizedBox(width: AppSpacing.sm),
                          Expanded(
                            child: Text(
                              previewFailed
                                  ? ReturnNavigationStrings.routeError
                                  : state.error!,
                              style: AppTextStyles.bodySmall.copyWith(
                                color: style.error,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: AppSpacing.sm),
                  ],
                  Row(
                    children: [
                      Expanded(
                        child: Align(
                          alignment: Alignment.centerLeft,
                          child: isReturnRoute
                              ? Tooltip(
                                  message: state.canStart || state.arrived
                                      ? ReturnNavigationStrings.startGps
                                      : ReturnNavigationStrings
                                            .startReturnFirst,
                                  child: FilledButton.icon(
                                    key: const Key('return-map-start'),
                                    onPressed: canTapStart ? onStart : null,
                                    icon: Icon(
                                      state.arrived
                                          ? Icons.check_rounded
                                          : state.running
                                          ? Icons.navigation_rounded
                                          : Icons.play_arrow_rounded,
                                      size: 20,
                                    ),
                                    label: Text(
                                      state.arrived
                                          ? ReturnNavigationStrings.gpsArrived
                                          : state.running
                                          ? ReturnNavigationStrings.gpsRunning
                                          : ReturnNavigationStrings.startGps,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                    style: FilledButton.styleFrom(
                                      textStyle: AppTextStyles.labelLarge
                                          .copyWith(
                                            fontWeight: FontWeight.w800,
                                          ),
                                      backgroundColor: startBg,
                                      foregroundColor: startFg,
                                      disabledBackgroundColor:
                                          state.arrived || state.running
                                          ? startBg
                                          : style.bgCard,
                                      disabledForegroundColor:
                                          state.arrived || state.running
                                          ? startFg
                                          : style.textSecondary,
                                      side:
                                          canTapStart ||
                                              state.arrived ||
                                              state.running
                                          ? BorderSide.none
                                          : BorderSide(color: style.border),
                                      elevation: 3,
                                      shadowColor: style.primary.withValues(
                                        alpha: 0.22,
                                      ),
                                      minimumSize: const Size(112, 48),
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: AppSpacing.lg,
                                        vertical: AppSpacing.sm,
                                      ),
                                      shape: RoundedRectangleBorder(
                                        borderRadius: style.radius.full,
                                      ),
                                    ),
                                  ),
                                )
                              : previewFailed
                              ? FilledButton.icon(
                                  onPressed: onRetry,
                                  icon: const Icon(
                                    Icons.refresh_rounded,
                                    size: 18,
                                  ),
                                  label: const Text(
                                    ReturnNavigationStrings.retry,
                                  ),
                                  style: FilledButton.styleFrom(
                                    backgroundColor: style.bgCard,
                                    foregroundColor: style.primary,
                                    side: BorderSide(color: style.border),
                                    elevation: 2,
                                    minimumSize: const Size(104, 48),
                                    shape: RoundedRectangleBorder(
                                      borderRadius: style.radius.full,
                                    ),
                                  ),
                                )
                              : const SizedBox.shrink(),
                        ),
                      ),
                      const SizedBox(width: AppSpacing.sm),
                      _control(
                        context,
                        Icons.my_location_rounded,
                        ReturnNavigationStrings.followPosition,
                        onFollow,
                      ),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.xs),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 3,
                    ),
                    decoration: BoxDecoration(
                      color: style.bgCard.withValues(alpha: 0.88),
                      borderRadius: style.radius.full,
                      border: Border.all(
                        color: style.border.withValues(alpha: 0.7),
                      ),
                    ),
                    child: Text(
                      ReturnNavigationStrings.osmAttribution,
                      style: AppTextStyles.labelSmall.copyWith(
                        color: style.textSecondary,
                        fontSize: 10,
                        letterSpacing: 0,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }

  IconData _maneuverIcon(String? modifier) => switch (modifier) {
    'left' || 'slight left' || 'sharp left' => Icons.turn_left_rounded,
    'right' || 'slight right' || 'sharp right' => Icons.turn_right_rounded,
    'uturn' => Icons.u_turn_left_rounded,
    _ => Icons.straight_rounded,
  };

  Widget _control(
    BuildContext context,
    IconData icon,
    String tooltip,
    VoidCallback onPressed, {
    Key? key,
  }) {
    final style = MobileUiStyle.of(context);
    return Material(
      color: style.bgCard,
      shape: CircleBorder(side: BorderSide(color: style.border)),
      elevation: 3,
      shadowColor: style.primary.withValues(alpha: 0.18),
      child: IconButton(
        key: key,
        onPressed: onPressed,
        tooltip: tooltip,
        constraints: const BoxConstraints.tightFor(width: 48, height: 48),
        icon: Icon(icon, color: style.primary, size: 22),
      ),
    );
  }
}
