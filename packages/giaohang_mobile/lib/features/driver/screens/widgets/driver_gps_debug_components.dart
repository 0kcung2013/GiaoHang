import 'package:flutter/material.dart';
import 'driver_ui_tokens.dart';
import 'package:latlong2/latlong.dart';

import 'package:giaohang_design/giaohang_design.dart';
import '../../../../core/location/driver_location_producer_policy.dart';
import 'driver_gps_debug_strings.dart';

class DriverGpsSheetHeader extends StatelessWidget {
  const DriverGpsSheetHeader({super.key, required this.email});

  final String email;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.screenH,
        AppSpacing.sm,
        AppSpacing.sm,
        AppSpacing.sm,
      ),
      child: Column(
        children: [
          Container(
            width: 40,
            height: 4,
            decoration: BoxDecoration(
              color: DriverColors.border,
              borderRadius: DriverRadius.full,
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          Row(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: const BoxDecoration(
                  color: DriverColors.accentLight,
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.gps_fixed_rounded,
                  color: DriverColors.accent,
                ),
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Kiểm tra vị trí',
                      style: AppTextStyles.headingMedium.copyWith(
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    Text(
                      email.isEmpty ? 'Đang đọc thông tin tài xế...' : email,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTextStyles.bodySmall.copyWith(
                        color: DriverColors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              Semantics(
                button: true,
                label: 'Đóng bảng kiểm tra vị trí',
                child: IconButton(
                  tooltip: 'Đóng',
                  onPressed: () => Navigator.of(context).pop(),
                  icon: const Icon(Icons.close_rounded),
                  color: DriverColors.textSecondary,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class DriverGpsDemoBanner extends StatelessWidget {
  const DriverGpsDemoBanner({
    super.key,
    required this.locationMode,
    required this.hasOffset,
    required this.isDemoAccount,
    required this.offsetMeters,
  });

  final DriverLocationMode locationMode;
  final bool hasOffset;
  final bool isDemoAccount;
  final double offsetMeters;

  @override
  Widget build(BuildContext context) {
    final isUsingDeviceGps = locationMode == DriverLocationMode.deviceGps;
    final isCurrentDemo =
        locationMode == DriverLocationMode.demoCurrentPosition;
    final title = isCurrentDemo
        ? 'Đang mô phỏng từ vị trí hiện tại'
        : isUsingDeviceGps
        ? 'Đang dùng vị trí hiện tại'
        : hasOffset
        ? 'Chế độ demo đang bật'
        : isDemoAccount
        ? 'Offset demo đang tắt'
        : 'Đang dùng GPS thực tế';
    final description = isCurrentDemo
        ? (offsetMeters >= 1
              ? DriverGpsDebugStrings.currentDemoOffset(offsetMeters)
              : DriverGpsDebugStrings.currentDemoAtAnchor)
        : isUsingDeviceGps
        ? 'Tuyến đường và khoảng cách sẽ tính từ GPS thiết bị.'
        : hasOffset
        ? 'Tài khoản này lệch ${(offsetMeters / 1000).toStringAsFixed(1)} km '
              'so với GPS của thiết bị.'
        : isDemoAccount
        ? 'Tài khoản demo hiện chưa được dịch chuyển vị trí.'
        : 'Tài khoản này không có offset vị trí.';
    final color = isCurrentDemo
        ? DriverColors.accent
        : isUsingDeviceGps
        ? DriverColors.info
        : hasOffset
        ? DriverColors.accent
        : isDemoAccount
        ? DriverColors.warning
        : DriverColors.success;

    return Container(
      padding: const EdgeInsets.all(AppSpacing.lg),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.09),
        borderRadius: DriverRadius.lg,
        border: Border.all(color: color.withValues(alpha: 0.25)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            isCurrentDemo
                ? Icons.route_rounded
                : isUsingDeviceGps
                ? Icons.my_location_rounded
                : hasOffset
                ? Icons.compare_arrows_rounded
                : Icons.location_on_rounded,
            color: color,
          ),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: AppTextStyles.labelLarge.copyWith(color: color),
                ),
                const SizedBox(height: AppSpacing.xs),
                Text(
                  description,
                  style: AppTextStyles.bodySmall.copyWith(
                    color: DriverColors.textSecondary,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class DriverGpsCoordinateCard extends StatelessWidget {
  const DriverGpsCoordinateCard({
    super.key,
    required this.icon,
    required this.color,
    required this.title,
    required this.subtitle,
    required this.address,
  });

  final IconData icon;
  final Color color;
  final String title;
  final String subtitle;
  final String address;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: DriverColors.bgLight,
        borderRadius: DriverRadius.md,
        border: Border.all(color: DriverColors.border),
      ),
      child: Row(
        children: [
          Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.1),
              borderRadius: DriverRadius.md,
            ),
            child: Icon(icon, color: color, size: 21),
          ),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: AppTextStyles.labelMedium),
                const SizedBox(height: 2),
                Text(
                  subtitle,
                  style: AppTextStyles.labelSmall.copyWith(
                    color: DriverColors.textSecondary,
                  ),
                ),
                const SizedBox(height: AppSpacing.xs),
                Text(
                  address,
                  maxLines: 3,
                  overflow: TextOverflow.ellipsis,
                  style: AppTextStyles.bodySmall.copyWith(
                    color: DriverColors.textPrimary,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class DriverGpsStoredCard extends StatelessWidget {
  const DriverGpsStoredCard({
    super.key,
    required this.position,
    required this.distanceMeters,
    required this.isMatched,
    required this.address,
  });

  final LatLng? position;
  final double? distanceMeters;
  final bool isMatched;
  final String address;

  @override
  Widget build(BuildContext context) {
    final color = isMatched ? DriverColors.success : DriverColors.warning;
    final subtitle = position == null
        ? 'Chưa có tọa độ trong hồ sơ tài xế'
        : isMatched
        ? 'Đã khớp vị trí gửi lên hệ thống'
        : 'Khác vị trí cần gửi ${_formatDistance(distanceMeters ?? 0)}';

    return DriverGpsCoordinateCard(
      icon: isMatched ? Icons.cloud_done_rounded : Icons.cloud_sync_outlined,
      color: color,
      title: 'Đang lưu trên Supabase',
      subtitle: subtitle,
      address: address,
    );
  }

  static String _formatDistance(double meters) {
    if (meters >= 1000) return '${(meters / 1000).toStringAsFixed(1)} km';
    return '${meters.round()} m';
  }
}

class DriverGpsInlineMessage extends StatelessWidget {
  const DriverGpsInlineMessage({
    super.key,
    required this.icon,
    required this.color,
    required this.message,
  });

  final IconData icon;
  final Color color;
  final String message;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.08),
        borderRadius: DriverRadius.md,
      ),
      child: Row(
        children: [
          Icon(icon, color: color, size: 20),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: Text(
              message,
              style: AppTextStyles.bodySmall.copyWith(color: color),
            ),
          ),
        ],
      ),
    );
  }
}
