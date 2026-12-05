import 'package:flutter/material.dart';
import 'package:giaohang_design/giaohang_design.dart';
import 'package:giaohang_domain/giaohang_domain.dart';

import '../../../core/theme/mobile_ui_style.dart';
import '../../../core/utils/delivery_map_utils.dart';
import '../../driver/widgets/driver_swipe_action.dart';
import '../utils/return_completion_guard.dart';
import '../utils/return_navigation_strings.dart';

class ReturnBottomPanel extends StatelessWidget {
  const ReturnBottomPanel({
    required this.mission,
    required this.loading,
    required this.submitting,
    required this.distance,
    required this.duration,
    required this.handoffDistance,
    required this.error,
    required this.onRefresh,
    required this.onAction,
    this.onCancelReturn,
    super.key,
  });

  final OrderReturn mission;
  final bool loading, submitting;
  final double? distance, duration, handoffDistance;
  final String? error;
  final VoidCallback onRefresh, onAction;
  final VoidCallback? onCancelReturn;

  @override
  Widget build(BuildContext context) {
    final style = MobileUiStyle.of(context);
    final returning = mission.status == OrderReturnStatus.returning;
    final screenHeight = MediaQuery.sizeOf(context).height;
    final busy = loading || submitting;
    final canComplete =
        returning && ReturnCompletionGuard.canComplete(handoffDistance);
    return Container(
      key: const Key('return-bottom-panel'),
      decoration: BoxDecoration(
        color: style.bgCard,
        border: Border(top: BorderSide(color: style.border)),
      ),
      child: SafeArea(
        top: false,
        child: ConstrainedBox(
          constraints: BoxConstraints(
            maxHeight: screenHeight > 0 ? screenHeight * .48 : double.infinity,
          ),
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.screenH,
              vertical: AppSpacing.sm,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (error != null)
                  Semantics(
                    liveRegion: true,
                    child: Text(
                      error!,
                      style: AppTextStyles.bodySmall.copyWith(
                        color: style.error,
                      ),
                    ),
                  )
                else
                  Row(
                    children: [
                      Icon(
                        canComplete
                            ? Icons.check_circle_rounded
                            : Icons.near_me_rounded,
                        size: 18,
                        color: canComplete
                            ? style.success
                            : style.textSecondary,
                      ),
                      const SizedBox(width: AppSpacing.sm),
                      Expanded(
                        child: Text(
                          loading
                              ? ReturnNavigationStrings.preparingReturn
                              : canComplete
                              ? ReturnNavigationStrings.arrivedTitle
                              : ReturnCompletionGuard.compactBlockedMessage(
                                  handoffDistance,
                                ),
                          style: AppTextStyles.bodySmall.copyWith(
                            color: style.textSecondary,
                          ),
                        ),
                      ),
                    ],
                  ),
                if (distance != null && !loading) ...[
                  const SizedBox(height: AppSpacing.xs),
                  Text(
                    [
                      DeliveryMapUtils.formatDistance(distance!),
                      if (duration != null)
                        DeliveryMapUtils.formatDuration(duration!),
                    ].join(' \u00b7 '),
                    style: AppTextStyles.labelMedium.copyWith(
                      color: style.textPrimary,
                    ),
                  ),
                ],
                const SizedBox(height: AppSpacing.sm),
                Row(
                  children: [
                    IconButton.filledTonal(
                      constraints: const BoxConstraints.tightFor(
                        width: 48,
                        height: 48,
                      ),
                      onPressed: busy ? null : onRefresh,
                      tooltip: ReturnNavigationStrings.refreshRoute,
                      style: IconButton.styleFrom(
                        backgroundColor: style.bgWarm,
                        foregroundColor: style.primary,
                      ),
                      icon: const Icon(Icons.refresh_rounded),
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    Expanded(
                      child: DriverSwipeAction(
                        key: const Key('return-primary-action'),
                        label: ReturnNavigationStrings.swipeConfirmHandoff,
                        accent: style.accent,
                        icon: Icons.inventory_2_rounded,
                        loading: busy,
                        onCompleted: !busy && returning ? onAction : null,
                      ),
                    ),
                  ],
                ),
                if (onCancelReturn != null)
                  TextButton.icon(
                    key: const Key('return-cancel'),
                    onPressed: busy ? null : onCancelReturn,
                    style: TextButton.styleFrom(
                      minimumSize: const Size(48, 48),
                      foregroundColor: style.textSecondary,
                    ),
                    icon: const Icon(Icons.undo_rounded, size: 18),
                    label: const Text(ReturnNavigationStrings.cancelReturn),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
