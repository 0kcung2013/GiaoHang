import 'package:flutter/material.dart';
import '../../widgets/driver_ui_tokens.dart';
import 'package:giaohang_design/giaohang_design.dart';

import '../models/driver_account_view_data.dart';
import '../utils/driver_account_formatters.dart';
import '../utils/driver_account_strings.dart';
import '../utils/driver_account_style.dart';
import 'driver_account_section_primitives.dart';

class DriverContactCard extends StatelessWidget {
  const DriverContactCard({super.key, required this.data});
  final DriverAccountViewData data;

  @override
  Widget build(BuildContext context) => DriverAccountSectionCard(
    child: Padding(
      padding: const EdgeInsets.all(AppSpacing.lg),
      child: Column(
        children: [
          const DriverAccountSectionHeading(
            icon: Icons.badge_outlined,
            title: DriverAccountStrings.contactTitle,
            isProtected: true,
          ),
          const SizedBox(height: AppSpacing.sm),
          DriverAccountDetailRow(
            label: DriverAccountStrings.email,
            value: driverAccountValue(data.email),
          ),
          const DriverAccountDivider(),
          DriverAccountDetailRow(
            label: DriverAccountStrings.phone,
            value: driverAccountValue(data.phone),
          ),
        ],
      ),
    ),
  );
}

class DriverAccountLoadNotice extends StatelessWidget {
  const DriverAccountLoadNotice({super.key, required this.onRetry});
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(AppSpacing.md),
    decoration: BoxDecoration(
      color: DriverColors.warning.withValues(alpha: .09),
      borderRadius: DriverRadius.lg,
    ),
    child: Row(
      children: [
        const Icon(
          Icons.cloud_off_outlined,
          color: DriverAccountStyle.accentInk,
          size: 20,
        ),
        const SizedBox(width: AppSpacing.sm),
        Expanded(
          child: Text(
            DriverAccountStrings.loadError,
            style: DriverAccountStyle.small,
          ),
        ),
        TextButton(
          onPressed: onRetry,
          style: TextButton.styleFrom(
            foregroundColor: DriverAccountStyle.accentInk,
            minimumSize: const Size(48, 48),
          ),
          child: const Text(DriverAccountStrings.retry),
        ),
      ],
    ),
  );
}

class DriverAccountLogoutButton extends StatelessWidget {
  const DriverAccountLogoutButton({
    super.key,
    required this.isSigningOut,
    required this.onTap,
  });
  final bool isSigningOut;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) => SizedBox(
    width: double.infinity,
    child: OutlinedButton.icon(
      onPressed: isSigningOut ? null : onTap,
      style: OutlinedButton.styleFrom(
        minimumSize: const Size(48, 54),
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.lg,
          vertical: AppSpacing.md,
        ),
        backgroundColor: DriverColors.bgCard,
        foregroundColor: DriverColors.error,
        disabledForegroundColor: DriverAccountStyle.secondary,
        side: BorderSide.none,
        shape: const RoundedRectangleBorder(borderRadius: DriverRadius.full),
        textStyle: DriverAccountStyle.value,
      ),
      icon: Icon(
        isSigningOut ? Icons.sync_rounded : Icons.logout_rounded,
        size: 20,
      ),
      label: Text(
        isSigningOut
            ? DriverAccountStrings.signingOut
            : DriverAccountStrings.signOut,
      ),
    ),
  );
}
