import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'package:giaohang_design/giaohang_design.dart';
import '../../../../../core/providers/customer_providers.dart';
import '../../../../notifications/models/notification_inbox_item.dart';
import '../../../../notifications/widgets/notification_bell_button.dart';
import '../dashboard_strings.dart';
import '../../../../help_center/widgets/help_center_button.dart';

class DashboardHeader extends ConsumerWidget {
  const DashboardHeader({super.key, required this.user});

  final User user;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final profile = ref.watch(customerProfileProvider(user.id)).valueOrNull;
    final fullName = _resolveFullName(
      profileName: profile?.fullName,
      metadataName: user.userMetadata?['full_name']?.toString(),
      email: user.email,
    );

    return Row(
      children: [
        Expanded(
          child: FittedBox(
            fit: BoxFit.scaleDown,
            alignment: AlignmentDirectional.centerStart,
            child: Text(
              DashboardStrings.brand,
              style: AppTextStyles.headingLarge.copyWith(
                color: AppColors.primary,
                fontWeight: FontWeight.w800,
                letterSpacing: -0.8,
              ),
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
        const SizedBox(width: AppSpacing.sm),
        _CustomerAvatar(name: fullName),
      ],
    );
  }
}

class _CustomerAvatar extends StatelessWidget {
  const _CustomerAvatar({required this.name});

  final String name;

  @override
  Widget build(BuildContext context) {
    final initials = _initials(name);

    return Semantics(
      image: true,
      label: DashboardStrings.avatarSemantics(name),
      child: ExcludeSemantics(
        child: Container(
          width: 48,
          height: 48,
          decoration: const BoxDecoration(
            color: AppColors.primary,
            shape: BoxShape.circle,
          ),
          alignment: Alignment.center,
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.sm),
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                initials,
                style: AppTextStyles.labelMedium.copyWith(
                  color: AppColors.textOnDark,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

String _resolveFullName({
  required String? profileName,
  required String? metadataName,
  required String? email,
}) {
  final candidates = [profileName, metadataName];
  for (final candidate in candidates) {
    final normalized = candidate?.trim() ?? '';
    if (normalized.isNotEmpty) return normalized;
  }

  final emailName = email?.split('@').first.trim() ?? '';
  return emailName.isNotEmpty ? emailName : DashboardStrings.customerFallback;
}

String _initials(String fullName) {
  final parts = fullName
      .trim()
      .split(RegExp(r'\s+'))
      .where((part) => part.isNotEmpty)
      .toList();
  if (parts.length >= 2) {
    return '${parts[parts.length - 2][0]}${parts.last[0]}'.toUpperCase();
  }
  if (parts.isEmpty) return DashboardStrings.customerInitials;
  final name = parts.first;
  return name.substring(0, name.length >= 2 ? 2 : 1).toUpperCase();
}
