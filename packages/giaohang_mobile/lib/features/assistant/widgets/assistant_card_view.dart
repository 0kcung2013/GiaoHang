import 'package:flutter/material.dart';
import 'package:giaohang_design/giaohang_design.dart';

import '../../../core/theme/mobile_ui_style.dart';
import '../assistant_strings.dart';
import '../models/assistant_models.dart';

class AssistantCardView extends StatelessWidget {
  const AssistantCardView({super.key, required this.card, this.onTrackOrder});

  final AssistantCardData card;
  final void Function(String trackingCode)? onTrackOrder;

  @override
  Widget build(BuildContext context) {
    final style = MobileUiStyle.of(context);
    final (badgeColor, badgeBg, icon) = _visualsFor(card.type, card.badgeTone);

    return Container(
      margin: const EdgeInsets.only(top: AppSpacing.sm),
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: style.bgLight,
        borderRadius: style.radius.lg,
        border: Border.all(color: style.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                padding: const EdgeInsets.all(AppSpacing.xs + 2),
                decoration: BoxDecoration(
                  color: badgeBg,
                  borderRadius: style.radius.sm,
                ),
                child: Icon(icon, size: 18, color: badgeColor),
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      card.title,
                      style: AppTextStyles.labelLarge.copyWith(
                        color: style.primary,
                      ),
                    ),
                    if (card.subtitle != null && card.subtitle!.isNotEmpty)
                      Text(
                        card.subtitle!,
                        style: AppTextStyles.labelSmall.copyWith(
                          color: style.textSecondary,
                        ),
                      ),
                    if (card.badge != null && card.badge!.isNotEmpty) ...[
                      const SizedBox(height: AppSpacing.xs),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: AppSpacing.sm,
                          vertical: AppSpacing.xs,
                        ),
                        decoration: BoxDecoration(
                          color: badgeBg,
                          borderRadius: AppRadius.full,
                        ),
                        child: Text(
                          card.badge!,
                          style: AppTextStyles.labelSmall.copyWith(
                            color: badgeColor,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
          if (card.rows.isNotEmpty) ...[
            const SizedBox(height: AppSpacing.sm),
            Divider(height: 1, color: style.border),
            const SizedBox(height: AppSpacing.sm),
            for (final row in card.rows)
              Padding(
                padding: const EdgeInsets.only(bottom: AppSpacing.xs + 2),
                child: card.type == 'faq'
                    ? Text(
                        row.value,
                        style: AppTextStyles.bodySmall.copyWith(
                          color: style.textPrimary,
                        ),
                      )
                    : _isLongRow(row)
                    ? Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            row.label,
                            style: AppTextStyles.labelSmall.copyWith(
                              color: style.textSecondary,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            row.value,
                            style: AppTextStyles.bodySmall.copyWith(
                              color: style.textPrimary,
                              fontWeight: FontWeight.w600,
                              height: 1.35,
                            ),
                          ),
                        ],
                      )
                    : Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(
                            child: Text(
                              row.label,
                              style: AppTextStyles.bodySmall.copyWith(
                                color: style.textSecondary,
                              ),
                            ),
                          ),
                          const SizedBox(width: AppSpacing.sm),
                          Flexible(
                            child: Text(
                              row.value,
                              textAlign: TextAlign.right,
                              style: AppTextStyles.bodySmall.copyWith(
                                color: style.textPrimary,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ],
                      ),
              ),
          ],
          if (card.type == 'order' &&
              onTrackOrder != null &&
              card.trackingCode != null &&
              card.trackingCode!.isNotEmpty) ...[
            const SizedBox(height: AppSpacing.xs),
            Align(
              alignment: Alignment.centerRight,
              child: TextButton.icon(
                onPressed: () => onTrackOrder!(card.trackingCode!),
                style: TextButton.styleFrom(
                  minimumSize: const Size(48, 48),
                  foregroundColor: style.accentInk,
                ),
                icon: const Icon(Icons.location_searching_rounded, size: 18),
                label: const Text(AssistantStrings.openTracking),
              ),
            ),
          ],
        ],
      ),
    );
  }

  bool _isLongRow(AssistantCardRow row) {
    final l = row.label.toLowerCase();
    return l.contains('điểm lấy') ||
        l.contains('điểm giao') ||
        l.contains('địa chỉ') ||
        l.contains('lý do') ||
        row.value.length > 28;
  }

  (Color, Color, IconData) _visualsFor(String type, String tone) {
    final color = switch (tone) {
      'success' => AppColors.success,
      'warning' => AppColors.warning,
      'error' => AppColors.error,
      _ => AppColors.info,
    };
    final icon = switch (type) {
      'order' => Icons.local_shipping_outlined,
      'wallet' => Icons.account_balance_wallet_outlined,
      'lock' => Icons.lock_clock_outlined,
      'violations' => Icons.gpp_maybe_outlined,
      'kyc' => Icons.verified_user_outlined,
      _ => Icons.article_outlined,
    };
    return (color, color.withValues(alpha: 0.12), icon);
  }
}
