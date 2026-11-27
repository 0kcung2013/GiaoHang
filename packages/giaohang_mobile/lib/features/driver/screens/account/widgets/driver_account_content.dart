import 'package:flutter/material.dart';
import 'package:giaohang_design/giaohang_design.dart';
import 'package:giaohang_domain/giaohang_domain.dart';

import '../models/driver_account_view_data.dart';
import 'driver_account_fee_panel.dart';
import 'driver_account_profile_hero.dart';
import 'driver_account_sections.dart';
import 'driver_account_utilities.dart';
import 'driver_profile_change_action.dart';
import 'driver_profile_change_status_card.dart';

/// Phần trình bày dùng chung giữa màn thật và kiểm tra ảnh, không giữ dữ liệu mẫu.
class DriverAccountContent extends StatelessWidget {
  const DriverAccountContent({
    super.key,
    required this.data,
    required this.hasProfile,
    required this.isLoading,
    required this.hasError,
    required this.request,
    required this.isSigningOut,
    required this.onRetry,
    required this.onCreateRequest,
    required this.onViewRequest,
    required this.onViolations,
    required this.onSupport,
    required this.onMenu,
    required this.onNotifications,
    required this.onSignOut,
    this.feePanel = const DriverAccountFeePanel(),
  });
  final DriverAccountViewData data;
  final bool hasProfile;
  final bool isLoading;
  final bool hasError;
  final DriverProfileChangeRequest? request;
  final bool isSigningOut;
  final VoidCallback onRetry;
  final VoidCallback onCreateRequest;
  final ValueChanged<DriverProfileChangeRequest> onViewRequest;
  final VoidCallback onViolations;
  final VoidCallback onSupport;
  final VoidCallback onMenu;
  final VoidCallback onNotifications;
  final VoidCallback? onSignOut;
  final Widget feePanel;

  @override
  Widget build(BuildContext context) => Column(
    children: [
      DriverAccountProfileHero(
        data: data,
        isLoading: isLoading,
        hasError: hasError,
      ),
      if (hasError) ...[
        const SizedBox(height: AppSpacing.md),
        DriverAccountLoadNotice(onRetry: onRetry),
      ],
      if (hasProfile) ...[
        const SizedBox(height: AppSpacing.lg),
        DriverContactCard(data: data),
        const SizedBox(height: AppSpacing.lg),
        DriverVehicleCard(data: data),
        const SizedBox(height: AppSpacing.lg),
        DriverVerificationCard(data: data),
      ],
      const SizedBox(height: AppSpacing.lg),
      feePanel,
      if (hasProfile) ...[
        const SizedBox(height: AppSpacing.sm),
        const DriverAccountProtectionNote(),
        const SizedBox(height: AppSpacing.lg),
        DriverProfileChangeAction(
          request: request,
          onCreate: onCreateRequest,
          onView: onViewRequest,
        ),
        if (request case final current?) ...[
          const SizedBox(height: AppSpacing.md),
          DriverProfileChangeStatusCard(request: current),
        ],
      ],
      const SizedBox(height: AppSpacing.sm),
      DriverAccountUtilities(
        onViolations: onViolations,
        onSupport: onSupport,
        onMenu: onMenu,
        onNotifications: onNotifications,
      ),
      const SizedBox(height: AppSpacing.md),
      DriverAccountLogoutButton(isSigningOut: isSigningOut, onTap: onSignOut),
    ],
  );
}
