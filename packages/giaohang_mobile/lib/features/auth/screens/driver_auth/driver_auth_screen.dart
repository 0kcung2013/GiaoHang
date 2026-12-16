import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:giaohang_design/giaohang_design.dart';
import 'package:go_router/go_router.dart';

import '../../../driver/screens/widgets/driver_ui_tokens.dart';
import 'driver_auth_strings.dart';
import 'widgets/driver_login_form.dart';
import 'widgets/driver_register_form.dart';

/// Separate routes for driver login and KYC, without a role selector.
class DriverAuthScreen extends StatelessWidget {
  const DriverAuthScreen({super.key, this.register = false});
  final bool register;

  @override
  Widget build(BuildContext context) => AnnotatedRegion<SystemUiOverlayStyle>(
    value: SystemUiOverlayStyle.dark,
    child: Scaffold(
      backgroundColor: DriverColors.bgCard,
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 500),
            child: register
                ? const Column(
                    children: [
                      _RegistrationHeader(),
                      Expanded(child: DriverRegisterForm()),
                    ],
                  )
                : const DriverLoginForm(),
          ),
        ),
      ),
    ),
  );
}

class _RegistrationHeader extends StatelessWidget {
  const _RegistrationHeader();

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(
      horizontal: AppSpacing.md,
      vertical: AppSpacing.xs,
    ),
    child: Row(
      children: [
        IconButton(
          tooltip: DriverAuthStrings.backToLogin,
          onPressed: () => context.go('/login'),
          style: IconButton.styleFrom(
            backgroundColor: DriverColors.bgLight,
            foregroundColor: DriverColors.primary,
            minimumSize: const Size.square(48),
          ),
          icon: const Icon(Icons.close_rounded),
        ),
        Expanded(
          child: Text(
            DriverAuthStrings.registerTitle,
            textAlign: TextAlign.center,
            style: AppTextStyles.headingSmall.copyWith(
              fontWeight: FontWeight.w700,
              color: DriverColors.textPrimary,
            ),
          ),
        ),
        const SizedBox(width: 48),
      ],
    ),
  );
}
