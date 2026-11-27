import 'package:flutter/material.dart';
import '../../widgets/driver_ui_tokens.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:giaohang_design/giaohang_design.dart';
import 'package:giaohang_domain/giaohang_domain.dart';

import '../../../../../core/providers/business_settings_providers.dart';
import '../../../../../core/utils/platform_fee_strings.dart';
import '../../../../../core/widgets/platform_fee_card.dart';
import '../utils/driver_account_strings.dart';
import '../utils/driver_account_style.dart';

class DriverAccountFeePanel extends ConsumerWidget {
  const DriverAccountFeePanel({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) => DriverAccountFeeSummary(
    settings: ref.watch(businessSettingsProvider),
    onRetry: () => ref.invalidate(businessSettingsProvider),
  );
}

/// Cùng nguồn phí sàn hiện có, phần nhìn riêng cho tài khoản Driver.
class DriverAccountFeeSummary extends StatelessWidget {
  const DriverAccountFeeSummary({
    super.key,
    required this.settings,
    required this.onRetry,
  });
  final AsyncValue<BusinessSettings> settings;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) => Container(
    width: double.infinity,
    padding: const EdgeInsets.all(AppSpacing.md),
    decoration: BoxDecoration(
      color: DriverAccountStyle.avatar.withValues(alpha: .3),
      borderRadius: DriverRadius.lg,
    ),
    child: settings.when(
      skipError: false,
      loading: () =>
          const LinearProgressIndicator(color: DriverAccountStyle.accent),
      error: (_, _) => Row(
        children: [
          Expanded(
            child: Text(
              PlatformFeeStrings.unavailable,
              style: DriverAccountStyle.small,
            ),
          ),
          TextButton(
            onPressed: onRetry,
            child: const Text(PlatformFeeStrings.retry),
          ),
        ],
      ),
      data: (settings) => Row(
        children: [
          const CircleAvatar(
            radius: 18,
            backgroundColor: DriverAccountStyle.accent,
            child: Icon(
              Icons.percent_rounded,
              color: DriverAccountStyle.foreground,
              size: 20,
            ),
          ),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Wrap(
                  spacing: 6,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Text(
                      '${DriverAccountStrings.platformFee}:',
                      style: DriverAccountStyle.value,
                    ),
                    Text(
                      BusinessSettings.formatFeePercent(
                        settings.driverPlatformFeeBps,
                      ),
                      style: DriverAccountStyle.heading.copyWith(
                        color: DriverAccountStyle.accentInk,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.xs),
                Text(
                  PlatformFeeText.driverHint,
                  style: DriverAccountStyle.small,
                ),
              ],
            ),
          ),
        ],
      ),
    ),
  );
}

class DriverAccountProtectionNote extends StatelessWidget {
  const DriverAccountProtectionNote({super.key});

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(AppSpacing.md),
    decoration: const BoxDecoration(
      color: DriverAccountStyle.tintLow,
      borderRadius: DriverRadius.lg,
    ),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Icon(
          Icons.info_outline_rounded,
          size: 20,
          color: DriverAccountStyle.accentInk,
        ),
        const SizedBox(width: AppSpacing.sm),
        Expanded(
          child: Text(
            DriverAccountStrings.profileProtectionSummary,
            style: DriverAccountStyle.small,
          ),
        ),
      ],
    ),
  );
}
