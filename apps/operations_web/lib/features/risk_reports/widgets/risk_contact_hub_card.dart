import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:giaohang_design/giaohang_design.dart';

import '../../support_reviews/twin/review_hud_theme.dart';
import '../constants/risk_report_strings.dart';
import '../models/risk_report.dart';

/// Khối liên hệ nhanh giúp CSKH thấy ngay SĐT tài xế, khách đặt đơn và người nhận.
class RiskContactHubCard extends StatelessWidget {
  const RiskContactHubCard({required this.report, super.key});

  final RiskReport report;

  RiskContact? _resolveContact(String? id, RiskContact? contact) {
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

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final order = report.order;
    final driverContact = _resolveContact(order.driverId, order.driver);
    final customerContact = _resolveContact(order.customerId, order.customer);
    final recipientContact = RiskContact(
      name: order.recipientName,
      phone: order.recipientPhone,
    );

    return Container(
      decoration: BoxDecoration(
        color: isDark ? ReviewHudColors.surface : AppColors.bgCard,
        borderRadius: AppRadius.lg,
        border: Border.all(
          color: isDark ? ReviewHudColors.border : AppColors.border,
        ),
        boxShadow: isDark ? null : AppShadow.subtle,
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.lg,
              vertical: AppSpacing.md,
            ),
            decoration: BoxDecoration(
              color: isDark
                  ? ReviewHudColors.surfaceStrong
                  : AppColors.bgLight.withValues(alpha: 0.7),
              border: Border(
                bottom: BorderSide(
                  color: isDark
                      ? ReviewHudColors.borderSubtle
                      : AppColors.border,
                ),
              ),
            ),
            child: Row(
              children: [
                Icon(
                  Icons.contacts_outlined,
                  size: 17,
                  color: isDark ? ReviewHudColors.cyan : AppColors.accent,
                ),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: Text(
                    'Liên hệ các bên',
                    style: AppTextStyles.labelMedium.copyWith(
                      color: isDark
                          ? ReviewHudColors.cyan
                          : AppColors.textPrimary,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(AppSpacing.md),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _QuickContactTile(
                  roleLabel: RiskReportStrings.assignedDriver,
                  icon: Icons.local_shipping_outlined,
                  accent: isDark ? ReviewHudColors.cyan : AppColors.accent,
                  name: driverContact?.name,
                  phone: driverContact?.phone,
                  emptyName: order.driverId == null
                      ? RiskReportStrings.noDriver
                      : RiskReportStrings.missingProfile,
                  isReporter:
                      order.driverId != null &&
                      order.driverId == report.reportedBy,
                ),
                const SizedBox(height: AppSpacing.sm),
                _QuickContactTile(
                  roleLabel: RiskReportStrings.orderingCustomer,
                  icon: Icons.person_outline_rounded,
                  accent: isDark ? ReviewHudColors.blue : AppColors.info,
                  name: customerContact?.name,
                  phone: customerContact?.phone,
                  emptyName: RiskReportStrings.missingProfile,
                  isReporter:
                      order.customerId != null &&
                      order.customerId == report.reportedBy,
                ),
                const SizedBox(height: AppSpacing.sm),
                _QuickContactTile(
                  roleLabel: RiskReportStrings.recipient,
                  icon: Icons.location_on_outlined,
                  accent: isDark ? ReviewHudColors.emerald : AppColors.success,
                  name: recipientContact.name,
                  phone: recipientContact.phone,
                  emptyName: RiskReportStrings.missingProfile,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _QuickContactTile extends StatelessWidget {
  const _QuickContactTile({
    required this.roleLabel,
    required this.icon,
    required this.accent,
    required this.name,
    required this.phone,
    required this.emptyName,
    this.isReporter = false,
  });

  final String roleLabel;
  final IconData icon;
  final Color accent;
  final String? name;
  final String? phone;
  final String emptyName;
  final bool isReporter;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final cleanName = name?.trim();
    final cleanPhone = phone?.trim();
    final hasPhone = cleanPhone != null && cleanPhone.isNotEmpty;

    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.md,
        vertical: AppSpacing.sm,
      ),
      decoration: BoxDecoration(
        color: isDark ? ReviewHudColors.surfaceSubtle : AppColors.bgLight,
        borderRadius: AppRadius.md,
        border: Border.all(
          color: isReporter
              ? accent.withValues(alpha: isDark ? 0.55 : 0.4)
              : (isDark ? ReviewHudColors.borderSubtle : AppColors.border),
        ),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Container(
            width: 34,
            height: 34,
            decoration: BoxDecoration(
              color: accent.withValues(alpha: isDark ? 0.16 : 0.12),
              borderRadius: AppRadius.sm,
            ),
            child: Icon(icon, size: 18, color: accent),
          ),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Wrap(
                  spacing: 6,
                  runSpacing: 2,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Text(
                      roleLabel,
                      style: AppTextStyles.labelSmall.copyWith(
                        fontSize: 11,
                        color: isDark
                            ? ReviewHudColors.textMuted
                            : AppColors.textMuted,
                      ),
                    ),
                    if (isReporter)
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 5,
                          vertical: 1,
                        ),
                        decoration: BoxDecoration(
                          color: accent.withValues(alpha: 0.18),
                          borderRadius: AppRadius.sm,
                        ),
                        child: Text(
                          'Báo cáo',
                          style: AppTextStyles.labelSmall.copyWith(
                            fontSize: 10,
                            fontWeight: FontWeight.w700,
                            color: accent,
                          ),
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 2),
                Text(
                  cleanName == null || cleanName.isEmpty
                      ? emptyName
                      : cleanName,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTextStyles.labelMedium.copyWith(
                    fontSize: 13,
                    color: isDark
                        ? ReviewHudColors.text
                        : AppColors.textPrimary,
                  ),
                ),
                Text(
                  hasPhone ? cleanPhone : RiskReportStrings.missingPhone,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTextStyles.mono.copyWith(
                    fontSize: 11.5,
                    color: hasPhone
                        ? (isDark ? ReviewHudColors.cyan : AppColors.primary)
                        : (isDark
                              ? ReviewHudColors.textMuted
                              : AppColors.textMuted),
                  ),
                ),
              ],
            ),
          ),
          if (hasPhone)
            IconButton(
              tooltip: 'Sao chép số điện thoại',
              visualDensity: VisualDensity.compact,
              onPressed: () {
                Clipboard.setData(ClipboardData(text: cleanPhone));
                ScaffoldMessenger.maybeOf(context)
                  ?..hideCurrentSnackBar()
                  ..showSnackBar(
                    SnackBar(
                      content: Text('Đã sao chép SĐT $cleanPhone'),
                      duration: const Duration(seconds: 2),
                    ),
                  );
              },
              icon: Icon(
                Icons.copy_rounded,
                size: 16,
                color: isDark
                    ? ReviewHudColors.textSecondary
                    : AppColors.textSecondary,
              ),
            ),
        ],
      ),
    );
  }
}
