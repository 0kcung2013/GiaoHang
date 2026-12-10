import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:giaohang_design/giaohang_design.dart';

import '../../support/widgets/support_work_theme.dart';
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
    final isDark = isSupportWorkSurface(context);
    final order = report.order;
    final driverContact = _resolveContact(order.driverId, order.driver);
    final customerContact = _resolveContact(order.customerId, order.customer);
    final recipientContact = RiskContact(
      name: order.recipientName,
      phone: order.recipientPhone,
    );

    return Container(
      decoration: BoxDecoration(
        color: isDark ? SupportWorkColors.panel : AppColors.bgCard,
        borderRadius: isDark ? SupportWorkRadius.modalBorder : AppRadius.lg,
        border: Border.all(
          color: isDark ? SupportWorkColors.border : AppColors.border,
        ),
        boxShadow: isDark ? SupportWorkColors.cardShadow : AppShadow.subtle,
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
            decoration: BoxDecoration(
              color: isDark
                  ? SupportWorkColors.panel
                  : AppColors.bgLight.withValues(alpha: 0.7),
              border: Border(
                bottom: BorderSide(
                  color: isDark ? SupportWorkColors.border : AppColors.border,
                ),
              ),
            ),
            child: Row(
              children: [
                Icon(
                  Icons.contacts_outlined,
                  size: 16,
                  color: isDark
                      ? SupportWorkColors.textSecondary
                      : AppColors.accent,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Liên hệ các bên',
                    style: isDark
                        ? SupportWorkText.sans(
                            fontSize: 13.5,
                            fontWeight: FontWeight.w700,
                            color: SupportWorkColors.text,
                          )
                        : AppTextStyles.labelMedium.copyWith(
                            color: AppColors.textPrimary,
                            fontWeight: FontWeight.w700,
                          ),
                  ),
                ),
              ],
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _QuickContactTile(
                roleLabel: RiskReportStrings.assignedDriver,
                icon: Icons.local_shipping_outlined,
                accent: isDark ? SupportWorkColors.cyan : AppColors.accent,
                name: driverContact?.name,
                phone: driverContact?.phone,
                emptyName: order.driverId == null
                    ? RiskReportStrings.noDriver
                    : RiskReportStrings.missingProfile,
                isReporter:
                    order.driverId != null &&
                    order.driverId == report.reportedBy,
              ),
              Divider(
                height: 1,
                color: isDark ? SupportWorkColors.border : AppColors.border,
              ),
              _QuickContactTile(
                roleLabel: RiskReportStrings.orderingCustomer,
                icon: Icons.person_outline_rounded,
                accent: isDark
                    ? SupportWorkColors.textSecondary
                    : AppColors.info,
                name: customerContact?.name,
                phone: customerContact?.phone,
                emptyName: RiskReportStrings.missingProfile,
                isReporter:
                    order.customerId != null &&
                    order.customerId == report.reportedBy,
              ),
              Divider(
                height: 1,
                color: isDark ? SupportWorkColors.border : AppColors.border,
              ),
              _QuickContactTile(
                roleLabel: RiskReportStrings.recipient,
                icon: Icons.location_on_outlined,
                accent: isDark ? SupportWorkColors.success : AppColors.success,
                name: recipientContact.name,
                phone: recipientContact.phone,
                emptyName: RiskReportStrings.missingProfile,
              ),
            ],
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
    final isDark = isSupportWorkSurface(context);
    final cleanName = name?.trim();
    final cleanPhone = phone?.trim();
    final hasPhone = cleanPhone != null && cleanPhone.isNotEmpty;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      color: isReporter
          ? (isDark ? SupportWorkColors.selectedRow : Colors.transparent)
          : Colors.transparent,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Icon(
            icon,
            size: 18,
            color: isDark ? SupportWorkColors.textSecondary : accent,
          ),
          const SizedBox(width: 10),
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
                      style: isDark
                          ? SupportWorkText.sans(
                              fontSize: 11.5,
                              color: SupportWorkColors.textMuted,
                            )
                          : AppTextStyles.labelSmall.copyWith(
                              fontSize: 11,
                              color: AppColors.textMuted,
                            ),
                    ),
                    if (isReporter)
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 6,
                          vertical: 1,
                        ),
                        decoration: BoxDecoration(
                          color: isDark
                              ? SupportWorkColors.cyanSoft
                              : accent.withValues(alpha: 0.18),
                          borderRadius: AppRadius.full,
                        ),
                        child: Text(
                          'Báo cáo',
                          style: isDark
                              ? SupportWorkText.sans(
                                  fontSize: 10.5,
                                  fontWeight: FontWeight.w600,
                                  color: SupportWorkColors.cyan,
                                )
                              : AppTextStyles.labelSmall.copyWith(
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
                  style: isDark
                      ? SupportWorkText.sans(
                          fontSize: 13.5,
                          fontWeight: FontWeight.w600,
                          color: SupportWorkColors.text,
                        )
                      : AppTextStyles.labelMedium.copyWith(
                          fontSize: 13,
                          color: AppColors.textPrimary,
                        ),
                ),
                Text(
                  hasPhone ? cleanPhone : RiskReportStrings.missingPhone,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: isDark
                      ? SupportWorkText.mono(
                          fontSize: 12.5,
                          color: hasPhone
                              ? SupportWorkColors.textSecondary
                              : SupportWorkColors.textMuted,
                        )
                      : AppTextStyles.mono.copyWith(
                          fontSize: 11.5,
                          color: hasPhone
                              ? AppColors.primary
                              : AppColors.textMuted,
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
                    ? SupportWorkColors.textSecondary
                    : AppColors.textSecondary,
              ),
            ),
        ],
      ),
    );
  }
}
