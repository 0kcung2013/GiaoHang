import 'package:flutter/material.dart';
import '../../widgets/driver_ui_tokens.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'package:giaohang_design/giaohang_design.dart';
import 'package:giaohang_domain/giaohang_domain.dart';
import '../../../../../core/location/driver_location_producer_policy.dart';
import '../../../../../core/providers/customer_providers.dart';
import '../../../../../core/providers/driver_wallet_providers.dart';
import '../../../../../core/providers/location_providers.dart';
import '../../../../../core/services/driver_service.dart';
import '../driver_home_strings.dart';
import 'driver_online_pin_verification_sheet.dart';
import 'driver_wallet_balance_dialog.dart';
import 'driver_offline_confirmation_sheet.dart';

bool shouldShowOnlineWalletNotice(String? offeredOrderId) {
  return offeredOrderId == null || offeredOrderId.trim().isEmpty;
}

/// Trạng thái online là ý định nhận đơn; trạng thái busy được suy ra từ đơn active.
class AvailabilityToggleCard extends ConsumerStatefulWidget {
  const AvailabilityToggleCard({
    super.key,
    required this.driver,
    required this.hasActiveOrder,
    this.enabled = true,
    this.disabledReason,
  });

  final DriverModel driver;
  final bool hasActiveOrder;
  final bool enabled;
  final String? disabledReason;

  @override
  ConsumerState<AvailabilityToggleCard> createState() =>
      _AvailabilityToggleCardState();
}

class _AvailabilityToggleCardState
    extends ConsumerState<AvailabilityToggleCard> {
  bool _isToggling = false;

  Future<void> _toggle(bool value) async {
    if (_isToggling || !widget.enabled) {
      return;
    }
    setState(() => _isToggling = true);

    try {
      String? offeredOrderId;
      if (value) {
        final driverService = ref.read(driverServiceProvider);
        final pinStatus = await driverService.getOnlinePinStatus();
        if (pinStatus.isLocked) {
          throw const DriverOnlinePinException(
            'Mã PIN tạm khóa do nhập sai nhiều lần. Vui lòng thử lại sau.',
          );
        }
        if (!mounted) return;

        var isPinConfigured = pinStatus.isConfigured;
        var verificationOpen = true;
        final pin = await showDriverOnlinePinVerificationSheet(
          context,
          isSetup: !pinStatus.isConfigured,
          onVerify: (pin) async {
            final position = await ref
                .read(locationServiceProvider)
                .getOnlinePosition();
            if (!mounted || !verificationOpen) return;
            if (!isPinConfigured) {
              await driverService.configureOnlinePin(pin);
              isPinConfigured = true;
            }
            if (!mounted || !verificationOpen) return;

            final locationMode = ref.read(driverLocationModeProvider);
            offeredOrderId = await driverService.setOnlineWithLocation(
              driverProfileId: widget.driver.id,
              lat: position.latitude,
              lng: position.longitude,
              heading: position.heading,
              speed: position.speed,
              pin: pin,
              coordinateSpace: locationMode.rawGpsCoordinateSpace,
            );
          },
        ).whenComplete(() => verificationOpen = false);
        if (pin == null) return;
        ref.invalidate(currentPositionProvider);
        ref.invalidate(availableOrdersProvider(widget.driver.userId));
      } else {
        final confirmed = await showDriverOfflineConfirmationSheet(
          context,
          hasActiveOrder: widget.hasActiveOrder,
        );
        if (confirmed != true || !mounted) return;
        // Trạng thái có thể thay đổi trong lúc hộp xác nhận đang mở.
        if (!widget.enabled) return;
        await ref.read(driverServiceProvider).updateAvailability(false);
        ref.invalidate(availableOrdersProvider(widget.driver.userId));
      }

      ref.invalidate(driverByUserIdProvider(widget.driver.userId));
      if (mounted) setState(() => _isToggling = false);

      if (value && shouldShowOnlineWalletNotice(offeredOrderId)) {
        await _showOnlineWalletNotice();
      }
    } catch (error) {
      if (!mounted) return;
      final message = error.toString().replaceFirst('Exception: ', '').trim();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            message.isEmpty
                ? 'Không thể cập nhật trạng thái. Vui lòng thử lại.'
                : message,
          ),
          backgroundColor: DriverColors.error,
          behavior: SnackBarBehavior.floating,
        ),
      );
    } finally {
      if (mounted && _isToggling) setState(() => _isToggling = false);
    }
  }

  Future<void> _showOnlineWalletNotice() async {
    try {
      final wallet = await ref.read(driverWalletServiceProvider).getSummary();
      ref.invalidate(driverWalletSummaryProvider);
      if (!mounted) return;

      final action = await showDriverWalletBalanceDialog(
        context,
        availableBalance: wallet.availableBalance,
      );
      if (mounted && action == DriverWalletBalanceAction.topUp) {
        context.go('/driver-home?tab=earnings');
      }
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(DriverHomeStrings.walletUnavailable),
          backgroundColor: DriverColors.primary,
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final isOnline = widget.driver.isAvailable;
    final statusLabel =
        widget.disabledReason ??
        (isOnline
            ? DriverHomeStrings.activityOnline
            : DriverHomeStrings.activityOffline);
    final statusColor = isOnline
        ? DriverColors.primary
        : DriverColors.textSecondary;

    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.lg,
        vertical: AppSpacing.md,
      ),
      decoration: BoxDecoration(
        color: DriverColors.bgCard,
        borderRadius: DriverRadius.xl,
        border: Border.all(
          color: isOnline
              ? DriverColors.accent.withValues(alpha: 0.22)
              : DriverColors.border,
        ),
        boxShadow: AppShadow.subtle,
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Expanded(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  DriverHomeStrings.activityLabel,
                  style: AppTextStyles.headingSmall.copyWith(
                    color: DriverColors.textPrimary,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: AppSpacing.xs),
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 7,
                      height: 7,
                      decoration: BoxDecoration(
                        color: isOnline ? DriverColors.success : statusColor,
                        shape: BoxShape.circle,
                      ),
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    Flexible(
                      child: Text(
                        statusLabel,
                        style: AppTextStyles.bodySmall.copyWith(
                          color: statusColor,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(width: AppSpacing.lg),
          AnimatedSwitcher(
            duration: AppDuration.normal,
            child: _isToggling
                ? Semantics(
                    label: DriverHomeStrings.activityUpdating,
                    child: const SizedBox(
                      key: ValueKey('syncing'),
                      width: 48,
                      height: 48,
                      child: Center(
                        child: Icon(
                          Icons.sync_rounded,
                          color: DriverColors.accent,
                          size: 24,
                        ),
                      ),
                    ),
                  )
                : Semantics(
                    label: DriverHomeStrings.activityToggleLabel,
                    value: statusLabel,
                    child: Switch(
                      key: const ValueKey('switch'),
                      value: isOnline,
                      onChanged: widget.enabled ? _toggle : null,
                      activeThumbColor: DriverColors.textOnAccent,
                      activeTrackColor: DriverColors.accent,
                      inactiveThumbColor: DriverColors.bgCard,
                      inactiveTrackColor: DriverColors.textMuted.withValues(
                        alpha: 0.35,
                      ),
                    ),
                  ),
          ),
        ],
      ),
    );
  }
}
