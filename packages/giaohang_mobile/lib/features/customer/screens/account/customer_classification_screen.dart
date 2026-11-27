import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:giaohang_design/giaohang_design.dart';
import 'package:go_router/go_router.dart';
import 'constants/customer_account_strings.dart';
import 'constants/customer_classification_strings.dart';
import 'providers/customer_account_providers.dart';
import 'widgets/account_components.dart';
import 'widgets/customer_classification_form.dart';

class CustomerClassificationScreen extends ConsumerWidget {
  const CustomerClassificationScreen({super.key, this.onboarding = false});
  final bool onboarding;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final profile = ref.watch(customerAccountProfileProvider);
    if (onboarding && profile.valueOrNull?.businessEmployeeMode == true) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (context.mounted) context.go('/employee-invitations');
      });
      return const Scaffold(
        body: Center(child: CircularProgressIndicator(color: AppColors.accent)),
      );
    }
    if (onboarding && profile.valueOrNull?.hasCustomerClassification == true) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (context.mounted) {
          context.go(
            profile.valueOrNull?.customerType == 'business'
                ? '/customer-home?tab=account'
                : '/customer-home',
          );
        }
      });
      return const Scaffold(
        backgroundColor: AppColors.bgLight,
        body: Center(child: CircularProgressIndicator(color: AppColors.accent)),
      );
    }
    return Scaffold(
      backgroundColor: onboarding
          ? AppColors.bgLight
          : SoftMinimalismColors.background,
      appBar: AppBar(
        automaticallyImplyLeading: !onboarding,
        backgroundColor: onboarding
            ? AppColors.bgCard
            : SoftMinimalismColors.background,
        title: Text(
          CustomerClassificationStrings.accountTitle,
          style: AppTextStyles.headingMedium,
        ),
        actions: [
          if (onboarding)
            TextButton(
              onPressed: () => context.push('/help'),
              child: const Text(CustomerClassificationStrings.support),
            ),
        ],
      ),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 640),
            child: profile.when(
              loading: () => const Center(
                child: CircularProgressIndicator(color: AppColors.accent),
              ),
              error: (_, _) => CustomerAccountState(
                message: CustomerAccountStrings.loadError,
                onRetry: () => ref.invalidate(customerAccountProfileProvider),
              ),
              data: (profile) => profile == null
                  ? const CustomerAccountState(
                      message: CustomerAccountStrings.signIn,
                    )
                  : CustomerClassificationForm(
                      key: ValueKey(profile.id),
                      profile: profile,
                      onboarding: onboarding,
                    ),
            ),
          ),
        ),
      ),
    );
  }
}
