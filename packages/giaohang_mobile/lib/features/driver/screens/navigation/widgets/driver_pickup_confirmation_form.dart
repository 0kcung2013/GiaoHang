import 'package:flutter/material.dart';
import '../../widgets/driver_ui_tokens.dart';
import 'package:giaohang_design/giaohang_design.dart';

import '../../../../order_handoff/pickup_handoff_strings.dart';

class DriverPickupConfirmationForm extends StatelessWidget {
  const DriverPickupConfirmationForm({
    super.key,
    required this.photos,
    required this.codeField,
    required this.onBack,
    required this.onConfirm,
    required this.submitting,
    required this.errorKey,
    this.error,
  });

  static const _title = 'Xác nhận lấy hàng';
  static const _back = 'Quay lại';

  final Widget photos;
  final Widget codeField;
  final VoidCallback? onBack;
  final VoidCallback? onConfirm;
  final bool submitting;
  final Key errorKey;
  final String? error;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: Material(
        color: DriverColors.bgCard,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(32)),
        clipBehavior: Clip.antiAlias,
        child: SafeArea(
          top: false,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.xl,
                  AppSpacing.sm,
                  AppSpacing.sm,
                  AppSpacing.sm,
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(_title, style: AppTextStyles.headingLarge),
                    ),
                    IconButton(
                      tooltip: _back,
                      onPressed: onBack,
                      icon: const Icon(Icons.close_rounded),
                      constraints: const BoxConstraints.tightFor(
                        width: AppSpacing.xl5,
                        height: AppSpacing.xl5,
                      ),
                    ),
                  ],
                ),
              ),
              Flexible(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(
                    AppSpacing.xl,
                    AppSpacing.sm,
                    AppSpacing.xl,
                    AppSpacing.lg,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      photos,
                      const SizedBox(height: AppSpacing.xl),
                      codeField,
                      const SizedBox(height: AppSpacing.sm),
                      Text(
                        PickupHandoffStrings.driverCustodyNotice,
                        style: AppTextStyles.bodySmall.copyWith(
                          color: DriverColors.textSecondary,
                        ),
                      ),
                      if (error != null) ...[
                        const SizedBox(height: AppSpacing.sm),
                        Semantics(
                          key: errorKey,
                          liveRegion: true,
                          child: Text(
                            error!,
                            style: AppTextStyles.bodySmall.copyWith(
                              color: DriverColors.error,
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
              const Divider(height: 1, color: DriverColors.border),
              Padding(
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.xl,
                  AppSpacing.md,
                  AppSpacing.xl,
                  AppSpacing.md,
                ),
                child: FilledButton(
                  onPressed: onConfirm,
                  style: FilledButton.styleFrom(
                    backgroundColor: DriverColors.accent,
                    foregroundColor: DriverColors.primary,
                    disabledBackgroundColor: DriverColors.border,
                    disabledForegroundColor: DriverColors.textSecondary,
                    minimumSize: const Size.fromHeight(52),
                    shape: const RoundedRectangleBorder(
                      borderRadius: DriverRadius.full,
                    ),
                    textStyle: AppTextStyles.labelLarge,
                  ),
                  child: Text(
                    submitting
                        ? PickupHandoffStrings.confirming
                        : PickupHandoffStrings.confirm,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
