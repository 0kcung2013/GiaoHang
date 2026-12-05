import 'package:flutter/material.dart';
import 'package:giaohang_design/giaohang_design.dart';

import '../../support_reviews/twin/review_hud_theme.dart';
import '../constants/admin_strings.dart';
import '../models/admin_section.dart';
import 'admin_navigation_item.dart';

class AdminNavigation extends StatefulWidget {
  const AdminNavigation({
    super.key,
    required this.selected,
    required this.onSelect,
  });
  final AdminSection selected;
  final ValueChanged<AdminSection> onSelect;
  @override
  State<AdminNavigation> createState() => _AdminNavigationState();
}

class _AdminNavigationState extends State<AdminNavigation> {
  late bool _lookupsExpanded = widget.selected.isLookup;

  @override
  void didUpdateWidget(covariant AdminNavigation oldWidget) {
    super.didUpdateWidget(oldWidget);
    // A direct link or command search must reveal its selected destination.
    if (widget.selected != oldWidget.selected && widget.selected.isLookup) {
      _lookupsExpanded = true;
    }
  }

  @override
  Widget build(BuildContext context) {
    const sidebarBg = Color(0xFF060E1F);
    const accent = ReviewHudColors.cyan;
    final hoverTint = AppColors.textOnDark.withValues(alpha: 0.08);
    final focusTint = accent.withValues(alpha: 0.16);

    return SizedBox(
      width: 248,
      child: DecoratedBox(
        decoration: const BoxDecoration(
          color: sidebarBg,
          border: Border(
            right: BorderSide(color: ReviewHudColors.borderSubtle),
          ),
        ),
        child: SafeArea(
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.xl,
                  AppSpacing.xl,
                  AppSpacing.xl,
                  AppSpacing.lg,
                ),
                child: Row(
                  children: [
                    Container(
                      width: 40,
                      height: 40,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                          colors: [Color(0xFFFF7A45), AppColors.accent],
                        ),
                        borderRadius: AppRadius.md,
                        border: Border.all(
                          color: Colors.white.withValues(alpha: 0.16),
                        ),
                      ),
                      child: const Icon(
                        Icons.local_shipping_rounded,
                        color: AppColors.textOnAccent,
                        size: 22,
                      ),
                    ),
                    const SizedBox(width: AppSpacing.md),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            AdminStrings.brand,
                            style: AppTextStyles.headingMedium.copyWith(
                              color: Colors.white,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          Text(
                            AdminStrings.administrator,
                            style: AppTextStyles.mono.copyWith(
                              fontSize: 9.5,
                              color: ReviewHudColors.cyan.withValues(
                                alpha: 0.85,
                              ),
                              letterSpacing: 1.3,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.md,
                  ),
                  children: [
                    for (final section in AdminSection.primary) ...[
                      if (section == AdminSection.overview ||
                          section.group !=
                              AdminSection
                                  .primary[AdminSection.primary.indexOf(
                                        section,
                                      ) -
                                      1]
                                  .group)
                        Padding(
                          padding: const EdgeInsets.fromLTRB(
                            AppSpacing.md,
                            AppSpacing.lg,
                            AppSpacing.md,
                            AppSpacing.sm,
                          ),
                          child: Text(
                            section.group.toUpperCase(),
                            style: AppTextStyles.mono.copyWith(
                              fontSize: 10,
                              letterSpacing: 1.4,
                              color: AppColors.textOnDark.withValues(
                                alpha: 0.45,
                              ),
                            ),
                          ),
                        ),
                      AdminNavigationItem(
                        section: section,
                        selected: widget.selected == section,
                        onSelect: widget.onSelect,
                        hudAccent: true,
                      ),
                    ],
                    const SizedBox(height: AppSpacing.md),
                    Divider(
                      height: 1,
                      color: AppColors.textOnDark.withValues(alpha: 0.08),
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    Semantics(
                      expanded: _lookupsExpanded,
                      child: Material(
                        color: Colors.transparent,
                        borderRadius: AppRadius.md,
                        clipBehavior: Clip.antiAlias,
                        child: InkWell(
                          key: const ValueKey('admin-lookup-toggle'),
                          borderRadius: AppRadius.md,
                          hoverColor: hoverTint,
                          focusColor: focusTint,
                          highlightColor: focusTint,
                          splashColor: focusTint,
                          onTap: () => setState(
                            () => _lookupsExpanded = !_lookupsExpanded,
                          ),
                          child: Container(
                            constraints: const BoxConstraints(minHeight: 46),
                            padding: const EdgeInsets.symmetric(
                              horizontal: AppSpacing.md,
                              vertical: 10,
                            ),
                            child: Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    AdminStrings.operationsLookup,
                                    style: AppTextStyles.labelMedium.copyWith(
                                      color: AppColors.textOnDark.withValues(
                                        alpha: 0.88,
                                      ),
                                    ),
                                  ),
                                ),
                                Icon(
                                  _lookupsExpanded
                                      ? Icons.expand_less_rounded
                                      : Icons.expand_more_rounded,
                                  color: AppColors.textOnDark.withValues(
                                    alpha: 0.72,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                    if (_lookupsExpanded)
                      for (final section in AdminSection.lookups)
                        AdminNavigationItem(
                          section: section,
                          selected: widget.selected == section,
                          onSelect: widget.onSelect,
                          hudAccent: true,
                        ),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.all(AppSpacing.lg),
                child: Material(
                  color: AppColors.textOnDark.withValues(alpha: 0.06),
                  borderRadius: AppRadius.md,
                  clipBehavior: Clip.antiAlias,
                  child: InkWell(
                    key: const ValueKey('admin-nav-settings'),
                    onTap: () => widget.onSelect(AdminSection.settings),
                    borderRadius: AppRadius.md,
                    hoverColor: hoverTint,
                    focusColor: focusTint,
                    highlightColor: focusTint,
                    splashColor: focusTint,
                    child: Container(
                      padding: const EdgeInsets.all(AppSpacing.md),
                      decoration: BoxDecoration(
                        borderRadius: AppRadius.md,
                        border: Border.all(
                          color: AppColors.textOnDark.withValues(alpha: 0.08),
                        ),
                      ),
                      child: Row(
                        children: [
                          const Icon(
                            Icons.admin_panel_settings_rounded,
                            color: ReviewHudColors.cyan,
                            size: 20,
                          ),
                          const SizedBox(width: AppSpacing.md),
                          Expanded(
                            child: Text(
                              AdminStrings.roleLabel('admin'),
                              style: AppTextStyles.labelMedium.copyWith(
                                color: AppColors.textOnDark,
                              ),
                            ),
                          ),
                          Icon(
                            Icons.more_horiz_rounded,
                            color: AppColors.textOnDark.withValues(alpha: 0.72),
                          ),
                        ],
                      ),
                    ),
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
