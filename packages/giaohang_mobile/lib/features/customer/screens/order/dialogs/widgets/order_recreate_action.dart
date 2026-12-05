import 'package:flutter/material.dart';
import 'package:giaohang_design/giaohang_design.dart';

import '../order_detail_strings.dart';

const orderRecreateActionKey = Key('order-detail-recreate-action');

class OrderRecreateAction extends StatelessWidget {
  const OrderRecreateAction({super.key, required this.onPressed});

  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        FilledButton.icon(
          key: orderRecreateActionKey,
          onPressed: onPressed,
          icon: const Icon(Icons.replay_rounded, size: 20),
          label: const Text(OrderDetailStrings.recreateAction),
          style: FilledButton.styleFrom(
            backgroundColor: AppColors.accent,
            foregroundColor: AppColors.textOnAccent,
            minimumSize: const Size.fromHeight(48),
            shape: const RoundedRectangleBorder(borderRadius: AppRadius.md),
            textStyle: AppTextStyles.labelLarge,
          ),
        ),
        const SizedBox(height: AppSpacing.xs),
        Text(
          OrderDetailStrings.recreateHint,
          textAlign: TextAlign.center,
          style: AppTextStyles.bodySmall.copyWith(
            color: AppColors.textSecondary,
          ),
        ),
      ],
    );
  }
}
