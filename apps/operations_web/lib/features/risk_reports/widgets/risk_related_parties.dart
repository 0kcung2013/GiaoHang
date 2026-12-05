import 'package:flutter/material.dart';
import 'package:giaohang_design/giaohang_design.dart';

import '../../support_reviews/twin/review_hud_theme.dart';
import '../constants/risk_report_strings.dart';
import '../models/risk_report.dart';
import '../../account_controls/widgets/account_context_link.dart';

class RiskRelatedParties extends StatelessWidget {
  const RiskRelatedParties({required this.report, super.key});

  final RiskReport report;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final order = report.order;
    RiskContact? contactFor(String? id, RiskContact? contact) {
      if (contact != null || id == null || id != report.reportedBy) {
        return contact;
      }
      return RiskContact(
        name: report.reporterName,
        phone: report.reporterPhone,
        email: report.reporterEmail,
        avatarUrl: report.reporterAvatarUrl,
      );
    }

    final dividerColor = isDark
        ? ReviewHudColors.borderSubtle
        : AppColors.border;

    return Container(
      padding: const EdgeInsets.all(AppSpacing.lg),
      decoration: BoxDecoration(
        color: isDark ? ReviewHudColors.surfaceSubtle : AppColors.bgCard,
        borderRadius: AppRadius.lg,
        border: Border.all(
          color: isDark ? ReviewHudColors.border : AppColors.border,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            RiskReportStrings.relatedParties,
            style: AppTextStyles.labelMedium.copyWith(
              color: isDark ? ReviewHudColors.cyan : AppColors.textPrimary,
            ),
          ),
          const SizedBox(height: AppSpacing.lg),
          _Party(
            label: RiskReportStrings.orderingCustomer,
            icon: Icons.person_rounded,
            contact: contactFor(order.customerId, order.customer),
            isReporter: order.customerId == report.reportedBy,
          ),
          if (order.customerId != null)
            AccountContextLink(
              userId: order.customerId!,
              riskReportId: report.id,
            ),
          Divider(height: AppSpacing.xl2, color: dividerColor),
          _Party(
            label: RiskReportStrings.assignedDriver,
            icon: Icons.local_shipping_rounded,
            contact: contactFor(order.driverId, order.driver),
            isReporter: order.driverId == report.reportedBy,
            emptyLabel: order.driverId == null
                ? RiskReportStrings.noDriver
                : RiskReportStrings.missingProfile,
            showAccessHint: order.driverId != null,
          ),
          if (order.driverId != null)
            AccountContextLink(
              userId: order.driverId!,
              riskReportId: report.id,
            ),
          Divider(height: AppSpacing.xl2, color: dividerColor),
          _Party(
            label: RiskReportStrings.recipient,
            icon: Icons.location_on_rounded,
            contact: RiskContact(
              name: order.recipientName,
              phone: order.recipientPhone,
            ),
            showAccessHint: false,
          ),
        ],
      ),
    );
  }
}

class _Party extends StatelessWidget {
  const _Party({
    required this.label,
    required this.icon,
    this.contact,
    this.isReporter = false,
    this.emptyLabel = RiskReportStrings.missingProfile,
    this.showAccessHint = true,
  });

  final String label;
  final IconData icon;
  final RiskContact? contact;
  final bool isReporter;
  final String emptyLabel;
  final bool showAccessHint;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final name = contact?.name?.trim();
    final phone = contact?.phone?.trim();
    final email = contact?.email?.trim();
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: 36,
          height: 36,
          decoration: BoxDecoration(
            color: isDark
                ? ReviewHudColors.cyan.withValues(alpha: 0.14)
                : AppColors.bgLight,
            borderRadius: AppRadius.md,
          ),
          child: Icon(
            icon,
            size: 20,
            color: isDark ? ReviewHudColors.cyan : AppColors.accent,
          ),
        ),
        const SizedBox(width: AppSpacing.md),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: AppTextStyles.labelSmall.copyWith(
                  color: isDark
                      ? ReviewHudColors.textMuted
                      : AppColors.textSecondary,
                ),
              ),
              const SizedBox(height: AppSpacing.xs),
              SelectableText(
                name == null || name.isEmpty ? emptyLabel : name,
                style: AppTextStyles.labelMedium.copyWith(
                  color: isDark ? ReviewHudColors.text : AppColors.textPrimary,
                ),
              ),
              const SizedBox(height: AppSpacing.xs),
              SelectableText(
                phone == null || phone.isEmpty
                    ? RiskReportStrings.missingPhone
                    : phone,
                style: AppTextStyles.bodySmall.copyWith(
                  color: isDark
                      ? ReviewHudColors.textSecondary
                      : AppColors.textSecondary,
                ),
              ),
              if (email != null && email.isNotEmpty)
                SelectableText(
                  email,
                  style: AppTextStyles.bodySmall.copyWith(
                    color: isDark
                        ? ReviewHudColors.textSecondary
                        : AppColors.textPrimary,
                  ),
                ),
              if (isReporter) ...[
                const SizedBox(height: AppSpacing.xs),
                Text(
                  RiskReportStrings.reporterMarker,
                  style: AppTextStyles.labelSmall.copyWith(
                    color: isDark ? ReviewHudColors.cyan : AppColors.info,
                  ),
                ),
              ],
              if (contact == null && showAccessHint) ...[
                const SizedBox(height: AppSpacing.xs),
                Text(
                  RiskReportStrings.restrictedProfile,
                  style: AppTextStyles.bodySmall.copyWith(
                    color: isDark
                        ? ReviewHudColors.textMuted
                        : AppColors.textMuted,
                  ),
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }
}
