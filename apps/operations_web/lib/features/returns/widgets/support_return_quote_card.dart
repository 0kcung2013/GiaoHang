import 'package:flutter/material.dart';
import 'package:giaohang_design/giaohang_design.dart';
import 'package:giaohang_domain/giaohang_domain.dart';

import '../../support_reviews/twin/review_hud_theme.dart';
import '../constants/return_approval_strings.dart';
import '../services/return_route_quote_service.dart';

class SupportReturnQuoteCard extends StatelessWidget {
  const SupportReturnQuoteCard({
    required this.quote,
    required this.payer,
    required this.deliveryFee,
    this.configuredReturnFee,
    super.key,
  });

  final ReturnRouteQuote quote;
  final ReturnFeePayer payer;
  final int deliveryFee;
  final int? configuredReturnFee;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final returnFee =
        configuredReturnFee ??
        OrderReturnPricingPolicy.calculateReturnFee(deliveryFee);
    final totalDriverEarning = deliveryFee + returnFee;
    final customerCharge = payer == ReturnFeePayer.customer ? returnFee : 0;

    return Container(
      decoration: BoxDecoration(
        color: isDark ? ReviewHudColors.surface : AppColors.bgCard,
        borderRadius: AppRadius.lg,
        border: Border.all(
          color: isDark ? ReviewHudColors.border : AppColors.border,
        ),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.all(AppSpacing.lg),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _FeeRow(
                  label: ReturnApprovalStrings.returnFee,
                  amount: returnFee,
                  prominent: true,
                ),
                const SizedBox(height: AppSpacing.xs),
                Text(
                  '${payer == ReturnFeePayer.customer ? ReturnApprovalStrings.customerPays : ReturnApprovalStrings.platformPays}'
                  ' · ${ReturnApprovalStrings.extraCustomerCharge} ${_vnd(customerCharge)}',
                  style: AppTextStyles.bodySmall.copyWith(
                    color: isDark
                        ? ReviewHudColors.textSecondary
                        : AppColors.textSecondary,
                  ),
                ),
                const SizedBox(height: AppSpacing.md),
                Wrap(
                  spacing: AppSpacing.sm,
                  runSpacing: AppSpacing.sm,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    _RouteValue(
                      icon: Icons.route_rounded,
                      text:
                          '${(quote.distanceMeters / 1000).toStringAsFixed(1)} km',
                    ),
                    _RouteValue(
                      icon: Icons.schedule_rounded,
                      text: '${(quote.durationSeconds / 60).ceil()} phút',
                    ),
                    if (quote.source == ReturnQuoteSource.fallback)
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color:
                              (isDark
                                      ? ReviewHudColors.amber
                                      : AppColors.warning)
                                  .withValues(alpha: 0.14),
                          borderRadius: AppRadius.sm,
                        ),
                        child: Text(
                          ReturnApprovalStrings.estimatedRoute,
                          style: AppTextStyles.labelSmall.copyWith(
                            color: isDark
                                ? ReviewHudColors.amber
                                : AppColors.textSecondary,
                            letterSpacing: 0,
                          ),
                        ),
                      ),
                  ],
                ),
              ],
            ),
          ),
          Divider(
            height: 1,
            color: isDark ? ReviewHudColors.borderSubtle : AppColors.border,
          ),
          ColoredBox(
            color: isDark
                ? ReviewHudColors.surfaceStrong
                : AppColors.bgLight.withValues(alpha: 0.5),
            child: ExpansionTile(
              key: const Key('return-fee-details'),
              shape: const Border(),
              collapsedShape: const Border(),
              iconColor: isDark ? ReviewHudColors.cyan : AppColors.accent,
              collapsedIconColor: isDark
                  ? ReviewHudColors.textSecondary
                  : AppColors.textSecondary,
              title: Text(
                ReturnApprovalStrings.feeDetails,
                style: AppTextStyles.labelMedium.copyWith(
                  color: isDark
                      ? ReviewHudColors.textSecondary
                      : AppColors.textPrimary,
                  fontWeight: FontWeight.w600,
                ),
              ),
              childrenPadding: const EdgeInsets.fromLTRB(
                AppSpacing.lg,
                0,
                AppSpacing.lg,
                AppSpacing.lg,
              ),
              children: [
                _FeeRow(
                  label: ReturnApprovalStrings.deliveryFee,
                  amount: deliveryFee,
                ),
                const SizedBox(height: AppSpacing.sm),
                _FeeRow(
                  label: ReturnApprovalStrings.driverTotal,
                  amount: totalDriverEarning,
                  highlightValue: true,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _FeeRow extends StatelessWidget {
  const _FeeRow({
    required this.label,
    required this.amount,
    this.prominent = false,
    this.highlightValue = false,
  });
  final String label;
  final int amount;
  final bool prominent;
  final bool highlightValue;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Wrap(
      alignment: WrapAlignment.spaceBetween,
      crossAxisAlignment: WrapCrossAlignment.center,
      spacing: AppSpacing.md,
      runSpacing: AppSpacing.xs,
      children: [
        Text(
          label,
          style: (prominent ? AppTextStyles.labelLarge : AppTextStyles.bodySmall)
              .copyWith(
                color: prominent
                    ? (isDark ? ReviewHudColors.text : AppColors.textPrimary)
                    : (isDark
                          ? ReviewHudColors.textSecondary
                          : AppColors.textSecondary),
                fontWeight: prominent ? FontWeight.w700 : FontWeight.w500,
              ),
        ),
        Text(
          _vnd(amount),
          style:
              (prominent
                      ? AppTextStyles.headingMedium
                      : AppTextStyles.labelMedium)
                  .copyWith(
                    color: prominent || highlightValue
                        ? (isDark
                              ? ReviewHudColors.emerald
                              : AppColors.textPrimary)
                        : (isDark
                              ? ReviewHudColors.text
                              : AppColors.textPrimary),
                    fontWeight: FontWeight.w700,
                  ),
        ),
      ],
    );
  }
}

class _RouteValue extends StatelessWidget {
  const _RouteValue({required this.icon, required this.text});
  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: isDark ? ReviewHudColors.surfaceStrong : AppColors.bgLight,
        borderRadius: AppRadius.md,
        border: Border.all(
          color: isDark ? ReviewHudColors.borderSubtle : AppColors.border,
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            icon,
            size: 16,
            color: isDark ? ReviewHudColors.cyan : AppColors.textSecondary,
          ),
          const SizedBox(width: 6),
          Text(
            text,
            style: AppTextStyles.bodySmall.copyWith(
              color: isDark ? ReviewHudColors.text : AppColors.textPrimary,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}

String _vnd(int value) {
  final digits = value.toString();
  final buffer = StringBuffer();
  for (var i = 0; i < digits.length; i++) {
    if (i > 0 && (digits.length - i) % 3 == 0) buffer.write('.');
    buffer.write(digits[i]);
  }
  return '${buffer.toString()} đ';
}
