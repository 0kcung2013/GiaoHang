import 'package:flutter/material.dart';
import 'package:giaohang_design/giaohang_design.dart';

import '../../../../driver/screens/widgets/driver_ui_tokens.dart';
import '../driver_auth_strings.dart';
import 'driver_auth_feedback.dart';

class DriverRegistrationActions extends StatelessWidget {
  const DriverRegistrationActions({
    super.key,
    required this.finalStep,
    required this.loading,
    required this.onNext,
    this.onBack,
  });

  final bool finalStep;
  final bool loading;
  final VoidCallback onNext;
  final VoidCallback? onBack;

  @override
  Widget build(BuildContext context) => Row(
    children: [
      if (onBack != null) ...[
        IconButton.outlined(
          tooltip: DriverAuthStrings.back,
          onPressed: loading ? null : onBack,
          style: IconButton.styleFrom(
            foregroundColor: DriverColors.textPrimary,
            side: const BorderSide(color: SoftMinimalismColors.outline),
            minimumSize: const Size.square(56),
            shape: const RoundedRectangleBorder(borderRadius: DriverRadius.md),
          ),
          icon: const Icon(Icons.arrow_back_rounded),
        ),
        const SizedBox(width: AppSpacing.md),
      ],
      Expanded(
        child: DriverAuthButton(
          label: finalStep ? DriverAuthStrings.submit : DriverAuthStrings.next,
          loadingLabel: DriverAuthStrings.submitting,
          loading: loading,
          onPressed: onNext,
        ),
      ),
    ],
  );
}
