import 'package:flutter/material.dart';
import '../../widgets/driver_ui_tokens.dart';
import 'package:flutter/services.dart';
import 'package:giaohang_design/giaohang_design.dart';

import '../../../../../core/widgets/stored_media_image.dart';
import '../models/driver_account_view_data.dart';
import '../utils/driver_account_formatters.dart';
import '../utils/driver_account_strings.dart';
import '../utils/driver_account_style.dart';
import 'driver_account_section_primitives.dart';

class DriverAccountProfileHero extends StatelessWidget {
  const DriverAccountProfileHero({
    super.key,
    required this.data,
    this.isLoading = false,
    this.hasError = false,
  });
  final DriverAccountViewData data;
  final bool isLoading;
  final bool hasError;

  @override
  Widget build(BuildContext context) {
    final ready = !isLoading && !hasError;
    final badge = switch (data.approvalStatus) {
      'approved' => (
        DriverAccountStrings.verified,
        Icons.check_circle_outline_rounded,
        DriverAccountStyle.success,
      ),
      'rejected' => (
        DriverAccountStrings.rejected,
        Icons.info_outline_rounded,
        DriverColors.error,
      ),
      _ => (
        DriverAccountStrings.pending,
        Icons.schedule_rounded,
        DriverAccountStyle.accentInk,
      ),
    };
    return DriverAccountSectionCard(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                _ProfileAvatar(
                  data: data,
                  verified: ready && data.approvalStatus == 'approved',
                ),
                const SizedBox(width: AppSpacing.md),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(data.name, style: DriverAccountStyle.heading),
                      const SizedBox(height: AppSpacing.xs),
                      if (ready)
                        Wrap(
                          crossAxisAlignment: WrapCrossAlignment.center,
                          spacing: AppSpacing.xs,
                          children: [
                            Text(
                              '${DriverAccountStrings.profileCode}:',
                              style: DriverAccountStyle.caption,
                            ),
                            _ProfileCode(data: data),
                          ],
                        )
                      else
                        Text(
                          isLoading
                              ? DriverAccountStrings.loadingProfile
                              : DriverAccountStrings.loadError,
                          style: DriverAccountStyle.small,
                        ),
                    ],
                  ),
                ),
              ],
            ),
            if (ready) ...[
              const SizedBox(height: AppSpacing.lg),
              Wrap(
                spacing: AppSpacing.xs,
                runSpacing: AppSpacing.sm,
                children: [
                  _StatusPill(label: badge.$1, icon: badge.$2, color: badge.$3),
                  _StatusPill(
                    label: data.isAvailable
                        ? DriverAccountStrings.availabilityEnabled
                        : DriverAccountStrings.availabilityDisabled,
                    icon: Icons.circle,
                    color: data.isAvailable
                        ? DriverAccountStyle.success
                        : DriverAccountStyle.accent,
                    neutral: true,
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.lg),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(AppSpacing.md),
                decoration: const BoxDecoration(
                  color: DriverAccountStyle.tintLow,
                  borderRadius: DriverRadius.lg,
                ),
                child: Row(
                  children: [
                    const CircleAvatar(
                      radius: 20,
                      backgroundColor: DriverColors.bgCard,
                      child: Icon(
                        Icons.two_wheeler_rounded,
                        color: DriverAccountStyle.accentInk,
                        size: 20,
                      ),
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            DriverAccountStrings.totalDeliveries,
                            style: DriverAccountStyle.caption,
                          ),
                          const SizedBox(height: AppSpacing.xs),
                          Text(
                            driverDeliveryCount(data.totalDeliveries),
                            style: DriverAccountStyle.heading.copyWith(
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ],
            if (isLoading) ...[
              const SizedBox(height: AppSpacing.md),
              const LinearProgressIndicator(
                minHeight: 2,
                color: DriverAccountStyle.accent,
                backgroundColor: DriverAccountStyle.tint,
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _ProfileCode extends StatelessWidget {
  const _ProfileCode({required this.data});
  final DriverAccountViewData data;

  @override
  Widget build(BuildContext context) => Tooltip(
    message: DriverAccountStrings.copyProfileCode,
    child: Material(
      color: Colors.transparent,
      borderRadius: DriverRadius.full,
      child: InkWell(
        borderRadius: DriverRadius.full,
        onTap: () => Clipboard.setData(
          ClipboardData(text: driverProfileCode(data.driverId)),
        ),
        child: Semantics(
          button: true,
          label: DriverAccountStrings.copyProfileCode,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 48, minWidth: 48),
            child: Center(
              widthFactor: 1,
              child: Ink(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.sm,
                  vertical: 3,
                ),
                decoration: const BoxDecoration(
                  color: DriverAccountStyle.tint,
                  borderRadius: DriverRadius.full,
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      driverProfileCode(data.driverId),
                      style: DriverAccountStyle.caption.copyWith(
                        color: DriverAccountStyle.foreground,
                        letterSpacing: 1,
                      ),
                    ),
                    const SizedBox(width: AppSpacing.xs),
                    const Icon(
                      Icons.copy_rounded,
                      size: 14,
                      color: DriverAccountStyle.secondary,
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    ),
  );
}

class _ProfileAvatar extends StatelessWidget {
  const _ProfileAvatar({required this.data, required this.verified});
  final DriverAccountViewData data;
  final bool verified;

  @override
  Widget build(BuildContext context) {
    final fallback = Center(
      child: Text(
        data.initials,
        style: DriverAccountStyle.heading.copyWith(
          color: DriverAccountStyle.accentInk,
          fontSize: 22,
        ),
      ),
    );
    return Semantics(
      image: true,
      label: '${DriverAccountStrings.avatarLabel} ${data.name}',
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          ClipOval(
            child: SizedBox(
              width: 64,
              height: 64,
              child: ColoredBox(
                color: DriverAccountStyle.avatar,
                child: data.avatarUrl == null
                    ? fallback
                    : StoredMediaImage(
                        storedValue: data.avatarUrl,
                        fit: BoxFit.cover,
                        fallback: fallback,
                      ),
              ),
            ),
          ),
          if (verified)
            const Positioned(
              right: -4,
              bottom: -4,
              child: CircleAvatar(
                radius: 12,
                backgroundColor: DriverAccountStyle.success,
                child: Icon(
                  Icons.verified_outlined,
                  color: DriverColors.bgCard,
                  size: 15,
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _StatusPill extends StatelessWidget {
  const _StatusPill({
    required this.label,
    required this.icon,
    required this.color,
    this.neutral = false,
  });
  final String label;
  final IconData icon;
  final Color color;
  final bool neutral;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(
      horizontal: AppSpacing.sm,
      vertical: AppSpacing.xs,
    ),
    decoration: BoxDecoration(
      color: neutral ? DriverAccountStyle.tint : color.withValues(alpha: .1),
      borderRadius: DriverRadius.full,
    ),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: neutral ? 8 : 15, color: color),
        const SizedBox(width: AppSpacing.xs),
        Flexible(
          child: Text(
            label,
            style: DriverAccountStyle.caption.copyWith(
              color: neutral ? DriverAccountStyle.secondary : color,
            ),
          ),
        ),
      ],
    ),
  );
}
