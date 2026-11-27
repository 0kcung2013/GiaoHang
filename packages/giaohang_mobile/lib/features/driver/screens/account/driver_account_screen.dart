import 'package:flutter/material.dart';
import '../widgets/driver_ui_tokens.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:giaohang_design/giaohang_design.dart';
import 'package:giaohang_domain/giaohang_domain.dart';

import '../../../../core/providers/customer_providers.dart';
import '../../../../core/services/auth_service.dart';
import '../../../notifications/models/notification_inbox_item.dart';
import '../../../notifications/screens/notifications_screen.dart';
import '../../violations/driver_violation_repository.dart';
import '../home/widgets/driver_home_layout.dart';
import 'dialogs/driver_profile_change_request_sheet.dart';
import 'models/driver_account_view_data.dart';
import 'providers/driver_profile_change_providers.dart';
import 'utils/driver_account_strings.dart';
import 'utils/driver_account_style.dart';
import 'widgets/driver_account_content.dart';
import 'widgets/driver_account_logout_sheet.dart';

class DriverAccountScreen extends ConsumerStatefulWidget {
  const DriverAccountScreen({super.key});
  @override
  ConsumerState<DriverAccountScreen> createState() =>
      _DriverAccountScreenState();
}

class _DriverAccountScreenState extends ConsumerState<DriverAccountScreen> {
  bool _isSigningOut = false;

  Future<void> _confirmAndSignOut() async {
    if (_isSigningOut) return;
    final confirmed = await showDriverAccountLogoutSheet(context);
    if (!confirmed || !mounted) return;
    setState(() => _isSigningOut = true);
    try {
      await AuthService().signOut();
    } catch (_) {
      if (!mounted) return;
      setState(() => _isSigningOut = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Text(DriverAccountStrings.signOutError),
          backgroundColor: DriverColors.error,
          behavior: SnackBarBehavior.floating,
          shape: const RoundedRectangleBorder(borderRadius: DriverRadius.md),
        ),
      );
    }
  }

  Future<void> _refresh() async {
    ref.invalidate(currentDriverAccountProfileProvider);
    ref.invalidate(currentDriverProfileChangeProvider);
    await ref.read(currentDriverAccountProfileProvider.future);
  }

  Future<void> _openProfileChange(
    DriverAccountViewData profile, {
    DriverProfileChangeRequest? request,
  }) async {
    await showDriverProfileChangeRequestSheet(
      context,
      profile: profile,
      repository: ref.read(driverProfileChangeRepositoryProvider),
      request: request,
    );
    ref.invalidate(currentDriverProfileChangeProvider);
    ref.invalidate(currentDriverAccountProfileProvider);
  }

  Future<void> _openNotifications() async {
    final user = Supabase.instance.client.auth.currentUser;
    if (user == null) return;
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) =>
            const NotificationsScreen(audience: NotificationAudience.driver),
      ),
    );
    if (!mounted) return;
    ref.invalidate(notificationsProvider(user.id));
    ref.invalidate(unreadNotificationCountProvider(user.id));
  }

  @override
  Widget build(BuildContext context) {
    final user = Supabase.instance.client.auth.currentUser;
    return ColoredBox(
      color: DriverAccountStyle.background,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final layout = DriverHomeLayout.fromWidth(constraints.maxWidth);
          if (user == null) return _SignedOutState(layout: layout);
          final driverAsync = ref.watch(currentDriverAccountProfileProvider);
          final requestAsync = ref.watch(currentDriverProfileChangeProvider);
          final hasProfile = driverAsync.valueOrNull != null;
          final profileUnavailable = !driverAsync.isLoading && !hasProfile;
          final data = DriverAccountViewData.from(
            user: user,
            driver: driverAsync.valueOrNull,
          );
          final horizontal =
              constraints.maxWidth < DriverHomeLayout.tabletBreakpoint
              ? AppSpacing.lg
              : layout.horizontalPadding;

          return RefreshIndicator(
            color: DriverAccountStyle.accent,
            backgroundColor: DriverColors.bgCard,
            onRefresh: _refresh,
            child: SingleChildScrollView(
              key: const PageStorageKey<String>('driver-account-scroll'),
              physics: const AlwaysScrollableScrollPhysics(
                parent: BouncingScrollPhysics(),
              ),
              padding: EdgeInsets.fromLTRB(
                horizontal,
                0,
                horizontal,
                AppSpacing.xl4,
              ),
              child: Align(
                alignment: Alignment.topCenter,
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 512),
                  child: DriverAccountContent(
                    data: data,
                    hasProfile: hasProfile,
                    isLoading: driverAsync.isLoading,
                    hasError: profileUnavailable,
                    request: requestAsync.valueOrNull,
                    isSigningOut: _isSigningOut,
                    onRetry: () =>
                        ref.invalidate(currentDriverAccountProfileProvider),
                    onCreateRequest: () => _openProfileChange(data),
                    onViewRequest: (request) =>
                        _openProfileChange(data, request: request),
                    onViolations: () => context.push(driverViolationsPath),
                    onSupport: () => context.push('/help'),
                    onMenu: () => Scaffold.of(context).openDrawer(),
                    onNotifications: _openNotifications,
                    onSignOut: _isSigningOut ? null : _confirmAndSignOut,
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

class _SignedOutState extends StatelessWidget {
  const _SignedOutState({required this.layout});

  final DriverHomeLayout layout;

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: EdgeInsets.fromLTRB(
        layout.horizontalPadding,
        layout.topPadding,
        layout.horizontalPadding,
        AppSpacing.xl4,
      ),
      child: Align(
        alignment: Alignment.topCenter,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 680),
          child: Container(
            width: double.infinity,
            padding: const EdgeInsets.all(AppSpacing.xl2),
            decoration: BoxDecoration(
              color: DriverColors.bgCard,
              borderRadius: DriverRadius.xl,
              border: Border.all(color: DriverColors.border),
              boxShadow: AppShadow.subtle,
            ),
            child: Column(
              children: [
                Container(
                  width: 56,
                  height: 56,
                  decoration: BoxDecoration(
                    color: DriverColors.warning.withValues(alpha: 0.1),
                    borderRadius: DriverRadius.lg,
                  ),
                  child: const Icon(
                    Icons.lock_person_outlined,
                    color: DriverColors.warning,
                    size: 28,
                  ),
                ),
                const SizedBox(height: AppSpacing.lg),
                Text(
                  DriverAccountStrings.loginRequired,
                  textAlign: TextAlign.center,
                  style: AppTextStyles.headingSmall.copyWith(
                    color: DriverColors.textPrimary,
                  ),
                ),
                const SizedBox(height: AppSpacing.xs),
                Text(
                  DriverAccountStrings.loginRequiredMessage,
                  textAlign: TextAlign.center,
                  style: AppTextStyles.bodySmall.copyWith(
                    color: DriverColors.textSecondary,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
