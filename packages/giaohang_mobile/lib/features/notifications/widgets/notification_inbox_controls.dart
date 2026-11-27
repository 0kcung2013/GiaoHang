import 'package:flutter/material.dart';
import '../../../core/theme/mobile_ui_style.dart';

import 'package:giaohang_design/giaohang_design.dart';
import '../notification_strings.dart';

enum NotificationInboxFilter { all, unread }

class NotificationInboxFilterBar extends StatelessWidget {
  const NotificationInboxFilterBar({
    super.key,
    required this.selected,
    required this.totalCount,
    required this.unreadCount,
    required this.onChanged,
  });

  final NotificationInboxFilter selected;
  final int totalCount;
  final int unreadCount;
  final ValueChanged<NotificationInboxFilter> onChanged;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(AppSpacing.xs),
      decoration: BoxDecoration(
        color: MobileUiStyle.of(context).border.withValues(alpha: 0.58),
        borderRadius: MobileUiStyle.of(context).radius.md,
      ),
      child: Row(
        children: [
          Expanded(
            child: _FilterOption(
              label: NotificationStrings.allFilter,
              count: totalCount,
              selected: selected == NotificationInboxFilter.all,
              onTap: () => onChanged(NotificationInboxFilter.all),
            ),
          ),
          const SizedBox(width: AppSpacing.xs),
          Expanded(
            child: _FilterOption(
              label: NotificationStrings.unreadFilter,
              count: unreadCount,
              selected: selected == NotificationInboxFilter.unread,
              onTap: () => onChanged(NotificationInboxFilter.unread),
            ),
          ),
        ],
      ),
    );
  }
}

class _FilterOption extends StatelessWidget {
  const _FilterOption({
    required this.label,
    required this.count,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final int count;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      selected: selected,
      label: '$label, $count',
      child: Material(
        color: selected ? MobileUiStyle.of(context).bgCard : Colors.transparent,
        borderRadius: MobileUiStyle.of(context).radius.sm,
        child: InkWell(
          onTap: onTap,
          borderRadius: MobileUiStyle.of(context).radius.sm,
          child: AnimatedContainer(
            duration: AppDuration.fast,
            curve: AppCurve.decelerate,
            constraints: const BoxConstraints(minHeight: 48),
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
            decoration: BoxDecoration(
              borderRadius: MobileUiStyle.of(context).radius.sm,
              boxShadow: selected ? AppShadow.subtle : null,
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Flexible(
                  child: Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTextStyles.labelMedium.copyWith(
                      color: selected
                          ? MobileUiStyle.of(context).textPrimary
                          : MobileUiStyle.of(context).textSecondary,
                      fontWeight: selected ? FontWeight.w700 : FontWeight.w600,
                    ),
                  ),
                ),
                const SizedBox(width: AppSpacing.sm),
                Container(
                  constraints: const BoxConstraints(minWidth: 24),
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.sm,
                    vertical: AppSpacing.xs,
                  ),
                  decoration: BoxDecoration(
                    color: selected
                        ? MobileUiStyle.of(context).accentLight
                        : MobileUiStyle.of(
                            context,
                          ).bgCard.withValues(alpha: 0.72),
                    borderRadius: MobileUiStyle.of(context).radius.full,
                  ),
                  child: Text(
                    '$count',
                    textAlign: TextAlign.center,
                    style: AppTextStyles.labelSmall.copyWith(
                      color: selected
                          ? MobileUiStyle.of(context).accentInk
                          : MobileUiStyle.of(context).textSecondary,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 0,
                    ),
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
