import 'package:flutter/material.dart';
import 'package:giaohang_design/giaohang_design.dart';

import '../../../core/mobile_app_role.dart';
import '../../../core/theme/mobile_ui_style.dart';
import '../assistant_strings.dart';
import '../utils/assistant_screen_context.dart';
import 'assistant_brand_icon.dart';

class AssistantQuickChips extends StatelessWidget {
  const AssistantQuickChips({
    super.key,
    required this.role,
    required this.onSelect,
    this.screenContext,
    this.forCurrentOrder = false,
  });

  final MobileAppRole role;
  final void Function(String prompt) onSelect;
  final String? screenContext;
  final bool forCurrentOrder;

  @override
  Widget build(BuildContext context) {
    final style = MobileUiStyle.of(context);
    final prompts = forCurrentOrder
        ? AssistantStrings.currentOrderPrompts
        : contextualQuickPrompts(role, screenContext);
    final welcome = forCurrentOrder
        ? AssistantStrings.currentOrderWelcome
        : role == MobileAppRole.driver
        ? AssistantStrings.welcomeDriver
        : AssistantStrings.welcomeCustomer;

    return ListView(
      padding: const EdgeInsets.all(AppSpacing.screenH),
      children: [
        Container(
          padding: const EdgeInsets.all(AppSpacing.lg),
          decoration: BoxDecoration(
            color: style.bgCard,
            borderRadius: style.radius.xl,
            border: Border.all(color: style.border),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (!forCurrentOrder) ...[
                Row(
                  children: [
                    const AssistantBrandIcon(size: 42, elevated: true),
                    const SizedBox(width: AppSpacing.md),
                    Expanded(
                      child: Text(
                        AssistantStrings.title,
                        style: AppTextStyles.headingSmall.copyWith(
                          color: style.primary,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.md),
              ],
              Text(
                welcome,
                style: AppTextStyles.bodyMedium.copyWith(
                  color: style.textPrimary,
                ),
              ),
              const SizedBox(height: AppSpacing.sm),
              Text(
                forCurrentOrder
                    ? AssistantStrings.currentOrderHandoffHint
                    : AssistantStrings.disclaimer,
                style: AppTextStyles.bodySmall.copyWith(
                  color: style.textSecondary,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.lg),
        Wrap(
          spacing: AppSpacing.sm,
          runSpacing: AppSpacing.sm,
          children: [
            for (final prompt in prompts)
              ActionChip(
                onPressed: () => onSelect(prompt),
                avatar: Icon(
                  Icons.north_east_rounded,
                  size: 16,
                  color: style.accentInk,
                ),
                backgroundColor: style.bgCard,
                side: BorderSide(color: style.border),
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.sm,
                  vertical: AppSpacing.sm,
                ),
                label: Text(
                  prompt,
                  style: AppTextStyles.bodySmall.copyWith(
                    color: style.primary,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
          ],
        ),
      ],
    );
  }
}

class AssistantQuickChipBar extends StatelessWidget {
  const AssistantQuickChipBar({
    super.key,
    required this.role,
    required this.onSelect,
    this.screenContext,
    this.disabled = false,
  });

  final MobileAppRole role;
  final void Function(String prompt) onSelect;
  final String? screenContext;
  final bool disabled;

  @override
  Widget build(BuildContext context) {
    final style = MobileUiStyle.of(context);
    final prompts = contextualQuickPrompts(role, screenContext);

    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: style.bgCard,
        border: Border(top: BorderSide(color: style.border)),
      ),
      child: SingleChildScrollView(
        key: const Key('assistant-quick-chip-bar'),
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.screenH,
          vertical: AppSpacing.sm,
        ),
        child: Row(
          children: [
            for (var i = 0; i < prompts.length; i++) ...[
              if (i > 0) const SizedBox(width: AppSpacing.sm),
              ActionChip(
                onPressed: disabled ? null : () => onSelect(prompts[i]),
                avatar: Icon(
                  Icons.north_east_rounded,
                  size: 16,
                  color: disabled ? style.textMuted : style.accentInk,
                ),
                backgroundColor: style.bgLight,
                side: BorderSide(color: style.border),
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.xs,
                  vertical: AppSpacing.xs,
                ),
                label: Text(
                  prompts[i],
                  style: AppTextStyles.bodySmall.copyWith(
                    color: disabled ? style.textMuted : style.primary,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
