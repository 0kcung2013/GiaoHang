import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:giaohang_domain/giaohang_domain.dart';
import 'package:go_router/go_router.dart';

import '../../../../../core/location/driver_location_producer_policy.dart';
import '../../../../../core/providers/customer_providers.dart';
import '../../../../../core/providers/driver_wallet_providers.dart';
import '../../../../../core/providers/location_providers.dart';
import '../../../../../core/services/driver_service.dart';
import '../../widgets/driver_ui_tokens.dart';
import '../driver_home_strings.dart';
import '../widgets/driver_online_pin_verification_sheet.dart';
import '../widgets/driver_wallet_balance_dialog.dart';

bool shouldShowOnlineWalletNotice(String? offeredOrderId) {
  return offeredOrderId == null || offeredOrderId.trim().isEmpty;
}

/// Luồng bật trực tuyến chuẩn của tài xế: kiểm tra PIN, gửi GPS và mở thông báo ví.
Future<bool> activateDriverOnline({
  required BuildContext context,
  required WidgetRef ref,
  required DriverModel driver,
  required bool Function() isMounted,
  VoidCallback? onOnlineCommitted,
}) async {
  final driverService = ref.read(driverServiceProvider);
  final pinStatus = await driverService.getOnlinePinStatus();
  if (pinStatus.isLocked) {
    throw const DriverOnlinePinException(
      'Mã PIN tạm khóa do nhập sai nhiều lần. Vui lòng thử lại sau.',
    );
  }
  if (!isMounted() || !context.mounted) return false;

  var isPinConfigured = pinStatus.isConfigured;
  var verificationOpen = true;
  String? offeredOrderId;
  final pin = await showDriverOnlinePinVerificationSheet(
    context,
    isSetup: !pinStatus.isConfigured,
    onVerify: (pin) async {
      final position = await ref
          .read(locationServiceProvider)
          .getOnlinePosition();
      if (!isMounted() || !verificationOpen) return;
      if (!isPinConfigured) {
        await driverService.configureOnlinePin(pin);
        isPinConfigured = true;
      }
      if (!isMounted() || !verificationOpen) return;

      final locationMode = ref.read(driverLocationModeProvider);
      offeredOrderId = await driverService.setOnlineWithLocation(
        driverProfileId: driver.id,
        lat: position.latitude,
        lng: position.longitude,
        heading: position.heading,
        speed: position.speed,
        pin: pin,
        coordinateSpace: locationMode.rawGpsCoordinateSpace,
      );
    },
  ).whenComplete(() => verificationOpen = false);

  if (pin == null) return false;
  ref.invalidate(currentPositionProvider);
  ref.invalidate(availableOrdersProvider(driver.userId));
  ref.invalidate(driverByUserIdProvider(driver.userId));
  onOnlineCommitted?.call();

  if (shouldShowOnlineWalletNotice(offeredOrderId)) {
    if (!isMounted() || !context.mounted) return true;
    await showDriverOnlineWalletNotice(
      context: context,
      ref: ref,
      isMounted: isMounted,
    );
  }
  return true;
}

Future<void> showDriverOnlineWalletNotice({
  required BuildContext context,
  required WidgetRef ref,
  required bool Function() isMounted,
}) async {
  try {
    final wallet = await ref.read(driverWalletServiceProvider).getSummary();
    ref.invalidate(driverWalletSummaryProvider);
    if (!isMounted() || !context.mounted) return;

    final action = await showDriverWalletBalanceDialog(
      context,
      availableBalance: wallet.availableBalance,
    );
    if (isMounted() &&
        context.mounted &&
        action == DriverWalletBalanceAction.topUp) {
      context.go('/driver-home?tab=earnings');
    }
  } catch (_) {
    if (!isMounted() || !context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text(DriverHomeStrings.walletUnavailable),
        backgroundColor: DriverColors.primary,
        behavior: SnackBarBehavior.floating,
      ),
    );
  }
}

void showDriverAvailabilityError(BuildContext context, Object error) {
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
}
