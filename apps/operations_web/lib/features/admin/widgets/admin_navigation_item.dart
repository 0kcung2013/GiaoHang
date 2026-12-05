import 'package:flutter/material.dart';
import 'package:giaohang_design/giaohang_design.dart';

import '../../support_reviews/twin/review_hud_theme.dart';
import '../models/admin_section.dart';

class AdminNavigationItem extends StatelessWidget {
  const AdminNavigationItem({
    super.key,
    required this.section,
    required this.selected,
    required this.onSelect,
    this.hudAccent = false,
  });
  final AdminSection section;
  final bool selected;
  final ValueChanged<AdminSection> onSelect;
  final bool hudAccent;

  @override
  Widget build(BuildContext context) {
    final accent = hudAccent ? ReviewHudColors.cyan : AppColors.accent;
    final activeBg = hudAccent
        ? ReviewHudColors.cyan.withValues(alpha: 0.14)
        : AppColors.textOnDark.withValues(alpha: 0.12);
    final activeBorder = hudAccent
        ? ReviewHudColors.cyan.withValues(alpha: 0.42)
        : AppColors.textOnDark.withValues(alpha: 0.14);

    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.xs),
      child: Semantics(
        selected: selected,
        child: Material(
          color: selected ? activeBg : Colors.transparent,
          borderRadius: AppRadius.md,
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            key: ValueKey('admin-nav-${section.slug}'),
            borderRadius: AppRadius.md,
            // Explicit dark-surface overlays prevent light workspace theme
            // hoverColor/focusColor from painting white over light sidebar text.
            hoverColor: AppColors.textOnDark.withValues(alpha: 0.08),
            focusColor: accent.withValues(alpha: 0.16),
            highlightColor: accent.withValues(alpha: 0.12),
            splashColor: accent.withValues(alpha: 0.18),
            onTap: () => onSelect(section),
            child: Container(
              constraints: const BoxConstraints(minHeight: 46),
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.md,
                vertical: 10,
              ),
              decoration: BoxDecoration(
                borderRadius: AppRadius.md,
                border: Border.all(
                  color: selected ? activeBorder : Colors.transparent,
                ),
              ),
              child: Row(
                children: [
                  AnimatedContainer(
                    duration: const Duration(milliseconds: 160),
                    width: 3,
                    height: selected ? 18 : 0,
                    margin: EdgeInsets.only(right: selected ? 8 : 0),
                    decoration: BoxDecoration(
                      color: accent,
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                  Icon(
                    section.icon,
                    size: 19,
                    color: selected
                        ? accent
                        : AppColors.textOnDark.withValues(alpha: 0.68),
                  ),
                  const SizedBox(width: AppSpacing.md),
                  Expanded(
                    child: Text(
                      section.label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTextStyles.labelMedium.copyWith(
                        color: selected
                            ? Colors.white
                            : AppColors.textOnDark.withValues(alpha: 0.86),
                        fontWeight: selected
                            ? FontWeight.w700
                            : FontWeight.w500,
                      ),
                    ),
                  ),
                  if (selected)
                    Container(
                      width: 6,
                      height: 6,
                      decoration: BoxDecoration(
                        color: accent,
                        shape: BoxShape.circle,
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
