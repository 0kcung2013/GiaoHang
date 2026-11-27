import 'package:flutter/material.dart';
import '../../widgets/driver_ui_tokens.dart';
import 'package:giaohang_design/giaohang_design.dart';

import '../models/driver_account_view_data.dart';
import '../utils/driver_account_formatters.dart';
import '../utils/driver_account_strings.dart';
import '../utils/driver_account_style.dart';
import 'driver_account_section_primitives.dart';

class DriverVerificationCard extends StatelessWidget {
  const DriverVerificationCard({super.key, required this.data});
  final DriverAccountViewData data;

  @override
  Widget build(BuildContext context) {
    final count = [
      data.hasIdentityCard,
      data.hasDriverLicense,
      data.hasVehiclePhoto,
    ].where((value) => value).length;
    final summary = Text(
      '$count/3 ${DriverAccountStrings.verificationSummary}',
      style: DriverAccountStyle.caption.copyWith(
        color: count == 3
            ? DriverAccountStyle.success
            : DriverAccountStyle.secondary,
      ),
    );
    return DriverAccountSectionCard(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: LayoutBuilder(
          builder: (context, constraints) {
            final compact =
                constraints.maxWidth < 300 ||
                MediaQuery.textScalerOf(context).scale(14) > 18;
            return ExpansionTile(
              initiallyExpanded: true,
              tilePadding: EdgeInsets.zero,
              childrenPadding: EdgeInsets.zero,
              shape: const Border(),
              collapsedShape: const Border(),
              iconColor: DriverAccountStyle.secondary,
              title: const DriverAccountSectionHeading(
                icon: Icons.shield_outlined,
                title: DriverAccountStrings.verificationTitle,
              ),
              subtitle: compact
                  ? Padding(
                      padding: const EdgeInsets.only(left: 40, top: 4),
                      child: summary,
                    )
                  : null,
              trailing: compact
                  ? null
                  : Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: DriverAccountStyle.success.withValues(alpha: .1),
                        borderRadius: DriverRadius.full,
                      ),
                      child: Text(
                        '$count/3 ${DriverAccountStrings.completed.toLowerCase()}',
                        style: DriverAccountStyle.caption.copyWith(
                          color: count == 3
                              ? DriverAccountStyle.success
                              : DriverAccountStyle.secondary,
                        ),
                      ),
                    ),
              children: [
                const SizedBox(height: AppSpacing.sm),
                _VerificationRow(
                  label: DriverAccountStrings.identityCard,
                  completed: data.hasIdentityCard,
                  value: driverMaskedDocument(data.idCardNumber),
                ),
                const DriverAccountDivider(),
                _VerificationRow(
                  label: DriverAccountStrings.driverLicense,
                  completed: data.hasDriverLicense,
                  value: driverMaskedDocument(data.driverLicenseNumber),
                ),
                const DriverAccountDivider(),
                _VerificationRow(
                  label: DriverAccountStrings.vehiclePhoto,
                  completed: data.hasVehiclePhoto,
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _VerificationRow extends StatelessWidget {
  const _VerificationRow({
    required this.label,
    required this.completed,
    this.value,
  });
  final String label;
  final bool completed;
  final String? value;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      final stacked =
          constraints.maxWidth < 290 ||
          MediaQuery.textScalerOf(context).scale(14) > 18;
      final status = completed
          ? DriverAccountStrings.completed
          : DriverAccountStrings.missing;
      final valueWidget = value == null
          ? Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  completed ? Icons.check_rounded : Icons.circle_outlined,
                  color: completed
                      ? DriverAccountStyle.success
                      : DriverAccountStyle.secondary,
                  size: 15,
                ),
                const SizedBox(width: 4),
                Flexible(
                  child: Text(
                    status,
                    style: DriverAccountStyle.caption.copyWith(
                      color: completed
                          ? DriverAccountStyle.success
                          : DriverAccountStyle.secondary,
                    ),
                  ),
                ),
              ],
            )
          : Text(
              value!,
              style: DriverAccountStyle.value.copyWith(letterSpacing: 1),
            );
      final labelWidget = Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: DriverAccountStyle.value),
          if (value != null) ...[
            const SizedBox(height: 4),
            Text(status, style: DriverAccountStyle.small),
          ],
        ],
      );
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: AppSpacing.md),
        child: stacked
            ? Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [labelWidget, const SizedBox(height: 8), valueWidget],
              )
            : Row(
                children: [
                  Expanded(flex: 6, child: labelWidget),
                  const SizedBox(width: 8),
                  Flexible(
                    flex: 5,
                    child: Align(
                      alignment: Alignment.centerRight,
                      child: valueWidget,
                    ),
                  ),
                ],
              ),
      );
    },
  );
}
