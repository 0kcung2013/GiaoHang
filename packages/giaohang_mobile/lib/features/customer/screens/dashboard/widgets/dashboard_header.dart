import 'package:flutter/material.dart';
import 'package:giaohang_design/giaohang_design.dart';

import '../../../../notifications/models/notification_inbox_item.dart';
import '../../../../notifications/widgets/notification_bell_button.dart';
import '../../../../help_center/widgets/help_center_button.dart';
import '../dashboard_strings.dart';

class DashboardHeader extends StatelessWidget {
  const DashboardHeader({super.key});

  @override
  Widget build(BuildContext context) => Row(
    children: [
      Expanded(
        child: Text(
          DashboardStrings.brand,
          style: AppTextStyles.headingLarge.copyWith(
            color: AppColors.primary,
            fontWeight: FontWeight.w800,
            letterSpacing: -0.8,
          ),
        ),
      ),
      const SizedBox(width: AppSpacing.sm),
      const HelpCenterButton(),
      const SizedBox(width: AppSpacing.sm),
      Container(
        width: 48,
        height: 48,
        decoration: BoxDecoration(
          color: AppColors.bgCard,
          shape: BoxShape.circle,
          border: Border.all(color: AppColors.border),
        ),
        child: const NotificationBellButton(
          audience: NotificationAudience.customer,
        ),
      ),
    ],
  );
}
