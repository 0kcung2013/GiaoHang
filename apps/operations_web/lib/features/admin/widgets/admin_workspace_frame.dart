import 'package:flutter/material.dart';
import 'package:giaohang_design/giaohang_design.dart';
import '../../../core/widgets/admin_workspace_scope.dart';
import '../../goods_recovery/admin_recovery_notice_bell.dart';
import '../../support/widgets/support_workspace_theme.dart';
import '../../support_reviews/twin/review_hud_theme.dart';
import '../constants/admin_strings.dart';
import '../models/admin_section.dart';
import 'admin_navigation.dart';

class AdminWorkspaceFrame extends StatelessWidget {
  const AdminWorkspaceFrame({
    super.key,
    required this.section,
    required this.onSelect,
    required this.onSearch,
    required this.child,
  });
  final AdminSection section;
  final ValueChanged<AdminSection> onSelect;
  final VoidCallback onSearch;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final baseTheme = reviewHudThemeData(supportWorkspaceTheme(context));
    return Theme(
      data: baseTheme.copyWith(
        dividerTheme: const DividerThemeData(
          color: ReviewHudColors.borderSubtle,
          thickness: 1,
          space: 1,
        ),
      ),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final desktop = constraints.maxWidth >= 1100;
          final largeText = MediaQuery.textScalerOf(context).scale(1) > 1.3;
          return Scaffold(
            backgroundColor: ReviewHudColors.bgDeep,
            drawer: desktop
                ? null
                : Drawer(
                    width: 288,
                    backgroundColor: const Color(0xFF060E1F),
                    child: AdminNavigation(
                      selected: section,
                      onSelect: (s) {
                        Navigator.pop(context);
                        onSelect(s);
                      },
                    ),
                  ),
            body: Row(
              children: [
                if (desktop)
                  AdminNavigation(selected: section, onSelect: onSelect),
                Expanded(
                  child: SafeArea(
                    bottom: false,
                    child: Column(
                      children: [
                        Builder(
                          builder: (scaffoldContext) => Container(
                            padding: EdgeInsets.symmetric(
                              horizontal: constraints.maxWidth < 600
                                  ? AppSpacing.md
                                  : AppSpacing.xl,
                              vertical: 10,
                            ),
                            decoration: const BoxDecoration(
                              color: Color(0xFF060E1F),
                              border: Border(
                                bottom: BorderSide(
                                  color: ReviewHudColors.border,
                                ),
                              ),
                            ),
                            child: Row(
                              children: [
                                if (!desktop)
                                  IconButton(
                                    tooltip: AdminStrings.menu,
                                    onPressed: () => Scaffold.of(
                                      scaffoldContext,
                                    ).openDrawer(),
                                    icon: const Icon(
                                      Icons.menu_rounded,
                                      color: ReviewHudColors.text,
                                    ),
                                  ),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      if (desktop)
                                        Row(
                                          children: [
                                            Container(
                                              width: 6,
                                              height: 6,
                                              decoration: const BoxDecoration(
                                                color: ReviewHudColors.cyan,
                                                shape: BoxShape.circle,
                                              ),
                                            ),
                                            const SizedBox(width: 6),
                                            Flexible(
                                              child: Text(
                                                AdminStrings.workspace,
                                                maxLines: 1,
                                                overflow: TextOverflow.ellipsis,
                                                style: AppTextStyles.mono
                                                    .copyWith(
                                                      fontSize: 10.5,
                                                      letterSpacing: 0.8,
                                                      color: ReviewHudColors
                                                          .textMuted,
                                                    ),
                                              ),
                                            ),
                                          ],
                                        ),
                                      Text(
                                        section.label,
                                        style: AppTextStyles.headingSmall
                                            .copyWith(
                                              color: ReviewHudColors.text,
                                              fontWeight: FontWeight.w700,
                                            ),
                                        maxLines: 2,
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                    ],
                                  ),
                                ),
                                const AdminRecoveryNoticeBell(),
                                const SizedBox(width: AppSpacing.sm),
                                if (constraints.maxWidth > 800 && !largeText)
                                  _DarkCommandSearchButton(onPressed: onSearch)
                                else
                                  IconButton(
                                    tooltip: AdminStrings.search,
                                    onPressed: onSearch,
                                    icon: const Icon(
                                      Icons.search_rounded,
                                      color: ReviewHudColors.cyan,
                                    ),
                                  ),
                              ],
                            ),
                          ),
                        ),
                        Expanded(child: AdminWorkspaceScope(child: child)),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}

class _DarkCommandSearchButton extends StatelessWidget {
  const _DarkCommandSearchButton({required this.onPressed});
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) => Material(
    color: const Color(0xFF0A1931),
    borderRadius: BorderRadius.circular(8),
    clipBehavior: Clip.antiAlias,
    child: InkWell(
      onTap: onPressed,
      hoverColor: ReviewHudColors.cyan.withValues(alpha: 0.10),
      focusColor: ReviewHudColors.cyan.withValues(alpha: 0.14),
      splashColor: ReviewHudColors.cyan.withValues(alpha: 0.18),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: ReviewHudColors.border),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(
              Icons.search_rounded,
              size: 16,
              color: ReviewHudColors.cyan,
            ),
            const SizedBox(width: 8),
            Text(
              AdminStrings.search,
              style: AppTextStyles.bodySmall.copyWith(
                fontSize: 12.5,
                color: ReviewHudColors.textSecondary,
              ),
            ),
            const SizedBox(width: 12),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
              decoration: BoxDecoration(
                color: ReviewHudColors.bgDeep,
                borderRadius: BorderRadius.circular(4),
                border: Border.all(color: ReviewHudColors.borderSubtle),
              ),
              child: Text(
                'Ctrl K',
                style: AppTextStyles.mono.copyWith(
                  fontSize: 9.5,
                  color: ReviewHudColors.textMuted,
                ),
              ),
            ),
          ],
        ),
      ),
    ),
  );
}
