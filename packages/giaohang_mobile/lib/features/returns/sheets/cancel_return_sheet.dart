import 'package:flutter/material.dart';
import 'package:giaohang_design/giaohang_design.dart';

import '../../../core/theme/mobile_ui_style.dart';
import '../utils/return_navigation_strings.dart';

Future<bool> showCancelReturnSheet(BuildContext context) async =>
    await showModalBottomSheet<bool>(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      useSafeArea: true,
      constraints: const BoxConstraints(maxWidth: 520),
      builder: (context) {
        final style = MobileUiStyle.of(context);
        return Container(
          decoration: BoxDecoration(
            color: style.bgCard,
            borderRadius: SoftMinimalismRadius.sheet,
            boxShadow: AppShadow.elevated,
          ),
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.xl,
            AppSpacing.md,
            AppSpacing.xl,
            AppSpacing.xl,
          ),
          child: SafeArea(
            top: false,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Center(
                    child: Container(
                      width: 42,
                      height: 4,
                      decoration: BoxDecoration(
                        color: style.border,
                        borderRadius: style.radius.full,
                      ),
                    ),
                  ),
                  const SizedBox(height: AppSpacing.xl),
                  Align(
                    alignment: Alignment.centerLeft,
                    child: Container(
                      width: 52,
                      height: 52,
                      decoration: BoxDecoration(
                        color: style.accentLight,
                        borderRadius: BorderRadius.circular(18),
                      ),
                      child: Icon(
                        Icons.undo_rounded,
                        color: style.accentInk,
                        size: 26,
                      ),
                    ),
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  Text(
                    ReturnNavigationStrings.cancelReturn,
                    style: AppTextStyles.headingMedium.copyWith(
                      color: style.textPrimary,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  Text(
                    ReturnNavigationStrings.cancelReturnMessage,
                    style: AppTextStyles.bodyMedium.copyWith(
                      color: style.textSecondary,
                      height: 1.5,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.xl),
                  FilledButton.icon(
                    key: const Key('return-confirm-redelivery'),
                    onPressed: () => Navigator.pop(context, true),
                    icon: const Icon(Icons.local_shipping_rounded, size: 20),
                    label: const Text(
                      ReturnNavigationStrings.confirmRedelivery,
                    ),
                    style: FilledButton.styleFrom(
                      textStyle: AppTextStyles.labelLarge.copyWith(
                        fontWeight: FontWeight.w800,
                      ),
                      backgroundColor: style.accent,
                      foregroundColor: style.textOnAccent,
                      elevation: 0,
                      minimumSize: const Size.fromHeight(52),
                      shape: RoundedRectangleBorder(
                        borderRadius: style.radius.full,
                      ),
                    ),
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  OutlinedButton(
                    onPressed: () => Navigator.pop(context, false),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: style.textSecondary,
                      side: BorderSide(color: style.border),
                      textStyle: AppTextStyles.labelMedium.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                      minimumSize: const Size.fromHeight(48),
                      shape: RoundedRectangleBorder(
                        borderRadius: style.radius.full,
                      ),
                    ),
                    child: const Text(ReturnNavigationStrings.continueReturn),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    ) ??
    false;
