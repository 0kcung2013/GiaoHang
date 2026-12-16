import 'package:flutter/material.dart';
import '../../../../driver/screens/widgets/driver_ui_tokens.dart';
import 'package:giaohang_design/giaohang_design.dart';
import '../driver_auth_strings.dart';
import '../widgets/driver_auth_feedback.dart';
import 'driver_register_data.dart';

class DriverConfirmationStep extends StatelessWidget {
  const DriverConfirmationStep({super.key, required this.data});
  final DriverRegisterData data;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      _SummarySection(
        title: DriverAuthStrings.personalSection,
        icon: Icons.person_outline_rounded,
        rows: [
          (DriverAuthStrings.fullName, data.fullName),
          (DriverAuthStrings.email, data.email),
          (DriverAuthStrings.phone, data.phone),
        ],
      ),
      const SizedBox(height: AppSpacing.lg),
      _SummarySection(
        title: DriverAuthStrings.vehicleSection,
        icon: Icons.two_wheeler_rounded,
        rows: [
          (DriverAuthStrings.vehicleType, data.vehicleType),
          (DriverAuthStrings.vehicleModel, data.vehicleBrandModel),
          (DriverAuthStrings.vehicleColor, data.vehicleColor),
          (DriverAuthStrings.licensePlate, data.licensePlate),
        ],
      ),
      const SizedBox(height: AppSpacing.lg),
      _SummarySection(
        title: DriverAuthStrings.documentsSection,
        icon: Icons.badge_rounded,
        rows: [
          (DriverAuthStrings.idNumber, data.idCardNumber),
          (DriverAuthStrings.licenseNumber, data.driverLicenseNumber),
        ],
        photos: [
          if (data.avatarFile != null) DriverAuthStrings.avatar,
          if (data.idCardFrontFile != null) DriverAuthStrings.idFront,
          if (data.idCardBackFile != null) DriverAuthStrings.idBack,
          if (data.driverLicenseFile != null) DriverAuthStrings.licensePhoto,
          if (data.vehiclePhotoFile != null) DriverAuthStrings.vehiclePhoto,
        ],
      ),
      const SizedBox(height: AppSpacing.lg),
      const DriverAuthNotice(message: DriverAuthStrings.reviewNotice),
    ],
  );
}

class _SummarySection extends StatelessWidget {
  const _SummarySection({
    required this.title,
    required this.icon,
    required this.rows,
    this.photos = const [],
  });
  final String title;
  final IconData icon;
  final List<(String, String)> rows;
  final List<String> photos;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.fromLTRB(
      AppSpacing.lg,
      AppSpacing.lg,
      AppSpacing.lg,
      AppSpacing.xs,
    ),
    decoration: const BoxDecoration(
      color: DriverColors.bgLight,
      borderRadius: DriverRadius.md,
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Icon(icon, color: DriverColors.accentInk, size: 20),
            const SizedBox(width: AppSpacing.sm),
            Expanded(
              child: Text(
                title,
                style: AppTextStyles.headingSmall.copyWith(
                  color: DriverColors.textPrimary,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.lg),
        for (final row in rows)
          Padding(
            padding: const EdgeInsets.only(bottom: AppSpacing.md),
            child: _SummaryRow(label: row.$1, value: row.$2),
          ),
        for (final photo in photos)
          Padding(
            padding: const EdgeInsets.only(bottom: AppSpacing.sm),
            child: Row(
              children: [
                const Icon(
                  Icons.check_circle_rounded,
                  color: DriverColors.success,
                  size: 18,
                ),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: Text(
                    photo,
                    style: AppTextStyles.bodySmall.copyWith(
                      color: DriverColors.textPrimary,
                    ),
                  ),
                ),
              ],
            ),
          ),
      ],
    ),
  );
}

class _SummaryRow extends StatelessWidget {
  const _SummaryRow({required this.label, required this.value});
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final stacked = MediaQuery.textScalerOf(context).scale(14) > 17;
    final name = Text(
      label,
      style: AppTextStyles.bodySmall.copyWith(
        color: DriverColors.textSecondary,
      ),
    );
    final detail = Text(
      value.isEmpty ? '—' : value,
      textAlign: stacked ? TextAlign.start : TextAlign.end,
      style: AppTextStyles.labelMedium.copyWith(color: DriverColors.primary),
    );
    if (stacked) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: AppSpacing.xs,
        children: [name, detail],
      );
    }
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(flex: 2, child: name),
        const SizedBox(width: AppSpacing.md),
        Expanded(flex: 3, child: detail),
      ],
    );
  }
}
