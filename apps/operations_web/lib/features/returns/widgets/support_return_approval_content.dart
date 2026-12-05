import 'package:flutter/material.dart';
import 'package:giaohang_design/giaohang_design.dart';
import 'package:giaohang_domain/giaohang_domain.dart';

import '../../support_reviews/twin/review_hud_theme.dart';
import '../constants/return_approval_strings.dart';
import '../services/return_route_quote_service.dart';
import 'support_return_quote_card.dart';

class SupportReturnApprovalContent extends StatelessWidget {
  const SupportReturnApprovalContent({
    required this.order,
    required this.quote,
    required this.quoting,
    required this.error,
    required this.instructionController,
    required this.onRecalculate,
    super.key,
  });

  final RiskOrderSummary order;
  final ReturnRouteQuote? quote;
  final bool quoting;
  final String? error;
  final TextEditingController instructionController;
  final VoidCallback onRecalculate;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final errorColor = isDark ? ReviewHudColors.red : AppColors.error;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Container(
          key: const Key('return-pickup-destination'),
          padding: const EdgeInsets.all(AppSpacing.lg),
          decoration: BoxDecoration(
            color: isDark ? ReviewHudColors.surface : AppColors.bgLight,
            borderRadius: AppRadius.lg,
            border: Border.all(
              color: isDark ? ReviewHudColors.border : AppColors.border,
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Container(
                    width: 34,
                    height: 34,
                    decoration: BoxDecoration(
                      color:
                          (isDark
                                  ? ReviewHudColors.cyan
                                  : AppColors.markerPickup)
                              .withValues(alpha: 0.14),
                      borderRadius: AppRadius.sm,
                    ),
                    child: Icon(
                      Icons.storefront_rounded,
                      size: 18,
                      color: isDark
                          ? ReviewHudColors.cyan
                          : AppColors.markerPickup,
                    ),
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  Expanded(
                    child: Text(
                      ReturnApprovalStrings.pickupDestination,
                      style: AppTextStyles.labelMedium.copyWith(
                        color: isDark
                            ? ReviewHudColors.cyan
                            : AppColors.textPrimary,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  IconButton(
                    key: const Key('recalculate-return-route'),
                    onPressed: quoting ? null : onRecalculate,
                    tooltip: ReturnApprovalStrings.recalculateRoute,
                    icon: const Icon(Icons.refresh_rounded),
                    color: isDark
                        ? ReviewHudColors.textSecondary
                        : AppColors.textSecondary,
                    constraints: const BoxConstraints(
                      minWidth: 48,
                      minHeight: 48,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.xs),
              Text(
                order.pickupAddress,
                style: AppTextStyles.bodyMedium.copyWith(
                  color: isDark ? ReviewHudColors.text : AppColors.textPrimary,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        if (quoting) ...[
          Semantics(
            liveRegion: true,
            child: Text(
              ReturnApprovalStrings.calculatingRoute,
              style: AppTextStyles.bodySmall.copyWith(
                color: isDark
                    ? ReviewHudColors.textSecondary
                    : AppColors.textSecondary,
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          LinearProgressIndicator(
            minHeight: 3,
            color: isDark ? ReviewHudColors.cyan : AppColors.accent,
            backgroundColor: isDark
                ? ReviewHudColors.surfaceSubtle
                : AppColors.accentLight,
            borderRadius: AppRadius.full,
          ),
        ] else if (quote != null)
          SupportReturnQuoteCard(
            configuredReturnFee: order.returnFee,
            quote: quote!,
            payer: ReturnFeePayer.platform,
            deliveryFee: order.deliveryFee,
          ),
        if (error != null) ...[
          const SizedBox(height: AppSpacing.sm),
          Semantics(
            liveRegion: true,
            child: Container(
              padding: const EdgeInsets.all(AppSpacing.md),
              decoration: BoxDecoration(
                color: errorColor.withValues(alpha: isDark ? 0.12 : 0.08),
                borderRadius: AppRadius.md,
                border: Border.all(color: errorColor.withValues(alpha: 0.4)),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(
                    Icons.error_outline_rounded,
                    color: errorColor,
                    size: 20,
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  Expanded(
                    child: Text(
                      error!,
                      style: AppTextStyles.bodySmall.copyWith(
                        color: isDark ? ReviewHudColors.text : errorColor,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
        const SizedBox(height: AppSpacing.md),
        Container(
          decoration: BoxDecoration(
            color: isDark ? ReviewHudColors.surfaceSubtle : AppColors.bgLight,
            borderRadius: AppRadius.lg,
            border: Border.all(
              color: isDark ? ReviewHudColors.borderSubtle : AppColors.border,
            ),
          ),
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
          child: ExpansionTile(
            key: const Key('return-optional-instruction'),
            maintainState: true,
            tilePadding: EdgeInsets.zero,
            shape: const Border(),
            collapsedShape: const Border(),
            iconColor: isDark ? ReviewHudColors.cyan : AppColors.accent,
            collapsedIconColor: isDark
                ? ReviewHudColors.textSecondary
                : AppColors.textSecondary,
            leading: Icon(
              Icons.edit_note_rounded,
              color: isDark
                  ? ReviewHudColors.textSecondary
                  : AppColors.textSecondary,
            ),
            title: Text(
              ReturnApprovalStrings.optionalInstruction,
              style: AppTextStyles.labelMedium.copyWith(
                color: isDark ? ReviewHudColors.text : AppColors.textPrimary,
                fontWeight: FontWeight.w600,
              ),
            ),
            children: [
              TextField(
                key: const Key('return-driver-instruction'),
                controller: instructionController,
                minLines: 2,
                maxLines: 4,
                style: AppTextStyles.bodyMedium.copyWith(
                  color: isDark ? ReviewHudColors.text : AppColors.textPrimary,
                ),
                decoration: InputDecoration(
                  hintText: ReturnApprovalStrings.instructionHint,
                  hintStyle: AppTextStyles.bodySmall.copyWith(
                    color: isDark
                        ? ReviewHudColors.textMuted
                        : AppColors.textSecondary,
                  ),
                  filled: true,
                  fillColor: isDark ? ReviewHudColors.surface : AppColors.bgCard,
                  contentPadding: const EdgeInsets.all(AppSpacing.md),
                  border: const OutlineInputBorder(borderRadius: AppRadius.md),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: AppRadius.md,
                    borderSide: BorderSide(
                      color: isDark ? ReviewHudColors.border : AppColors.border,
                    ),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: AppRadius.md,
                    borderSide: BorderSide(
                      color: isDark
                          ? ReviewHudColors.cyan
                          : AppColors.borderFocus,
                      width: 1.5,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: AppSpacing.md),
            ],
          ),
        ),
      ],
    );
  }
}
