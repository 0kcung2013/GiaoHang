import 'package:flutter/material.dart';
import '../../../core/theme/mobile_ui_style.dart';
import 'package:giaohang_design/giaohang_design.dart';

import '../order_contact_strings.dart';

export 'call_contact_picker_sheet.dart';

enum ArrivalContactAction { call, chat }

Future<ArrivalContactAction?> showArrivalContactSheet({
  required BuildContext context,
  required String contactTitle,
  required String contactName,
  required String? phone,
  required String address,
  required String callActionLabel,
  String? callActionDetail,
  String? chatActionLabel,
}) {
  final normalizedPhone = phone?.trim() ?? '';
  return showModalBottomSheet<ArrivalContactAction>(
    context: context,
    useSafeArea: true,
    backgroundColor: Colors.transparent,
    builder: (context) => Container(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.xl,
        AppSpacing.md,
        AppSpacing.xl,
        AppSpacing.xl2,
      ),
      decoration: BoxDecoration(
        color: MobileUiStyle.of(context).bgCard,
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Center(
            child: Container(
              width: 42,
              height: 4,
              decoration: BoxDecoration(
                color: MobileUiStyle.of(context).border,
                borderRadius: MobileUiStyle.of(context).radius.full,
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.lg),
          Text(
            contactTitle,
            style: AppTextStyles.headingMedium.copyWith(
              color: MobileUiStyle.of(context).textPrimary,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: AppSpacing.xs),
          Text(
            contactName,
            style: AppTextStyles.bodyMedium.copyWith(
              color: MobileUiStyle.of(context).textSecondary,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: AppSpacing.xs),
          Text(
            address,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: AppTextStyles.bodySmall.copyWith(
              color: MobileUiStyle.of(context).textMuted,
            ),
          ),
          const SizedBox(height: AppSpacing.lg),
          if (chatActionLabel == null)
            _ContactChoice(
              icon: Icons.call_rounded,
              label: callActionLabel,
              detail:
                  callActionDetail ??
                  (normalizedPhone.isEmpty
                      ? OrderContactStrings.phoneUnavailable
                      : normalizedPhone),
              color: MobileUiStyle.of(context).success,
              enabled: callActionDetail != null || normalizedPhone.isNotEmpty,
              onTap: () => Navigator.pop(context, ArrivalContactAction.call),
            )
          else
            Row(
              children: [
                Expanded(
                  child: _ContactChoice(
                    icon: Icons.call_rounded,
                    label: callActionLabel,
                    detail:
                        callActionDetail ??
                        (normalizedPhone.isEmpty
                            ? OrderContactStrings.phoneUnavailable
                            : normalizedPhone),
                    color: MobileUiStyle.of(context).success,
                    enabled:
                        callActionDetail != null || normalizedPhone.isNotEmpty,
                    onTap: () =>
                        Navigator.pop(context, ArrivalContactAction.call),
                  ),
                ),
                const SizedBox(width: AppSpacing.md),
                Expanded(
                  child: _ContactChoice(
                    icon: Icons.forum_rounded,
                    label: chatActionLabel,
                    detail: OrderContactStrings.quickReplies,
                    color: MobileUiStyle.of(context).info,
                    onTap: () =>
                        Navigator.pop(context, ArrivalContactAction.chat),
                  ),
                ),
              ],
            ),
        ],
      ),
    ),
  );
}

class _ContactChoice extends StatelessWidget {
  const _ContactChoice({
    required this.icon,
    required this.label,
    required this.detail,
    required this.color,
    required this.onTap,
    this.enabled = true,
  });

  final IconData icon;
  final String label;
  final String detail;
  final Color color;
  final VoidCallback onTap;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    final foreground = enabled ? color : MobileUiStyle.of(context).textMuted;
    return Material(
      color: enabled
          ? color.withValues(alpha: 0.08)
          : MobileUiStyle.of(context).bgLight,
      borderRadius: MobileUiStyle.of(context).radius.lg,
      child: InkWell(
        onTap: enabled ? onTap : null,
        borderRadius: MobileUiStyle.of(context).radius.lg,
        child: Container(
          constraints: const BoxConstraints(minHeight: 122),
          padding: const EdgeInsets.all(AppSpacing.md),
          decoration: BoxDecoration(
            borderRadius: MobileUiStyle.of(context).radius.lg,
            border: Border.all(
              color: enabled
                  ? color.withValues(alpha: 0.24)
                  : MobileUiStyle.of(context).border,
            ),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(icon, color: foreground, size: 28),
              const SizedBox(height: AppSpacing.xl),
              Text(
                label,
                style: AppTextStyles.labelLarge.copyWith(
                  color: enabled
                      ? MobileUiStyle.of(context).textPrimary
                      : foreground,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: AppSpacing.xs),
              Text(
                detail,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppTextStyles.labelSmall.copyWith(
                  color: MobileUiStyle.of(context).textSecondary,
                  letterSpacing: 0,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
