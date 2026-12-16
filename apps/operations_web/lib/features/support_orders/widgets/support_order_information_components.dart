import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:giaohang_design/giaohang_design.dart';

import '../../support/widgets/support_work_theme.dart';
import '../../support_reviews/twin/review_hud_theme.dart';
import '../utils/support_order_information_strings.dart';
import 'support_order_lookup_style.dart';

class SupportOrderInfoSection extends StatelessWidget {
  const SupportOrderInfoSection({
    required this.title,
    required this.icon,
    required this.child,
    this.collapsible = false,
    this.initiallyExpanded = true,
    super.key,
  });
  final String title;
  final IconData icon;
  final Widget child;
  final bool collapsible;
  final bool initiallyExpanded;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    if (OrderLookupStyle.of(context)) {
      return Material(
        color: SupportWorkColors.panel,
        shape: const RoundedRectangleBorder(
          side: BorderSide(color: SupportWorkColors.border),
          borderRadius: SupportWorkRadius.modalBorder,
        ),
        clipBehavior: Clip.antiAlias,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 13),
              child: Row(
                children: [
                  Icon(icon, size: 19, color: OrderLookupStyle.blue),
                  const SizedBox(width: 9),
                  Expanded(
                    child: Text(
                      title,
                      style: SupportWorkText.sans(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                        color: OrderLookupStyle.navy,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const Divider(height: 1, color: SupportWorkColors.border),
            Padding(padding: const EdgeInsets.all(16), child: child),
          ],
        ),
      );
    }
    final leading = isDark
        ? Icon(icon, size: 17, color: ReviewHudColors.cyan)
        : Icon(icon, size: 20, color: AppColors.accent);
    final heading = Text(
      title,
      style: isDark
          ? SupportWorkText.sans(
              fontSize: 13.5,
              fontWeight: FontWeight.w700,
              color: ReviewHudColors.text,
            )
          : AppTextStyles.headingSmall.copyWith(
              fontWeight: FontWeight.w700,
              color: AppColors.textPrimary,
            ),
    );
    return Container(
      decoration: BoxDecoration(
        color: isDark ? ReviewHudColors.surface : AppColors.bgLight,
        borderRadius: isDark ? AppRadius.md : AppRadius.lg,
        border: Border.all(
          color: isDark ? ReviewHudColors.border : AppColors.border,
        ),
      ),
      clipBehavior: Clip.antiAlias,
      child: collapsible
          ? ExpansionTile(
              initiallyExpanded: initiallyExpanded,
              shape: const Border(),
              collapsedShape: const Border(),
              minTileHeight: 46,
              tilePadding: const EdgeInsets.symmetric(horizontal: 14),
              childrenPadding: const EdgeInsets.fromLTRB(14, 0, 14, 14),
              iconColor: isDark ? ReviewHudColors.cyan : AppColors.accent,
              collapsedIconColor: isDark
                  ? ReviewHudColors.textMuted
                  : AppColors.textMuted,
              trailing: Icon(
                CupertinoIcons.chevron_down,
                size: 14,
                color: isDark
                    ? ReviewHudColors.textMuted
                    : AppColors.textMuted,
              ),
              expandedCrossAxisAlignment: CrossAxisAlignment.stretch,
              leading: leading,
              title: heading,
              children: [child],
            )
          : Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      leading,
                      const SizedBox(width: 10),
                      Expanded(child: heading),
                    ],
                  ),
                  const SizedBox(height: 12),
                  child,
                ],
              ),
            ),
    );
  }
}

class SupportOrderInfoFact extends StatelessWidget {
  const SupportOrderInfoFact({
    required this.label,
    this.value,
    this.highlight = false,
    this.mono = false,
    super.key,
  });
  final String label;
  final String? value;
  final bool highlight;
  final bool mono;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final display = value?.trim().isNotEmpty == true
        ? value!
        : SupportOrderInformationStrings.missing;
    final missing = value?.trim().isNotEmpty != true;
    if (OrderLookupStyle.of(context)) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: SupportWorkText.sans(
              fontSize: 12,
              color: SupportWorkColors.textSecondary,
              fontWeight: FontWeight.w500,
            ),
          ),
          const SizedBox(height: 3),
          SelectableText(
            display,
            style: highlight && !missing
                ? OrderLookupStyle.number(
                    size: 21,
                    color: OrderLookupStyle.blue,
                  )
                : SupportWorkText.sans(
                    fontSize: 13.5,
                    fontWeight: missing ? FontWeight.w400 : FontWeight.w600,
                    color: missing
                        ? SupportWorkColors.textMuted
                        : OrderLookupStyle.navy,
                    height: 1.4,
                  ).copyWith(fontFeatures: SupportWorkText.tabular),
          ),
        ],
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          label,
          style: isDark
              ? SupportWorkText.sans(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w500,
                  color: ReviewHudColors.textSecondary,
                )
              : AppTextStyles.labelSmall.copyWith(
                  color: AppColors.textSecondary,
                ),
        ),
        const SizedBox(height: 4),
        SelectableText(
          display,
          style: isDark
              ? highlight
                    ? SupportWorkText.mono(
                        fontSize: 20,
                        fontWeight: FontWeight.w700,
                        color: ReviewHudColors.cyan,
                        height: 1.25,
                      )
                    : mono
                    ? SupportWorkText.mono(
                        fontSize: 15,
                        fontWeight: FontWeight.w600,
                        color: missing
                            ? ReviewHudColors.textMuted
                            : ReviewHudColors.text,
                        height: 1.3,
                      )
                    : SupportWorkText.sans(
                        fontSize: 15,
                        fontWeight: FontWeight.w600,
                        color: missing
                            ? ReviewHudColors.textMuted
                            : ReviewHudColors.text,
                        height: 1.35,
                      )
              : AppTextStyles.bodyMedium.copyWith(
                  fontSize: highlight ? 18 : null,
                  fontWeight: highlight ? FontWeight.w700 : null,
                ),
        ),
      ],
    );
  }
}

class SupportOrderInfoFacts extends StatelessWidget {
  const SupportOrderInfoFacts({
    required this.children,
    this.columns = 2,
    super.key,
  });
  final List<Widget> children;
  final int columns;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return LayoutBuilder(
      builder: (context, constraints) {
        final textScale = MediaQuery.textScalerOf(context).scale(1);
        final lookup = OrderLookupStyle.of(context);
        final colCount = textScale >= 1.4
            ? 1
            : columns == 3 && constraints.maxWidth >= 520
            ? 3
            : constraints.maxWidth >= (lookup ? 274 * textScale : 420)
            ? 2
            : 1;

        if (!isDark) {
          final gap = lookup ? 12.0 : AppSpacing.xl;
          final width = colCount > 1
              ? (constraints.maxWidth - gap * (colCount - 1)) / colCount
              : constraints.maxWidth;
          return Wrap(
            spacing: gap,
            runSpacing: lookup ? 12 : AppSpacing.lg,
            children: [
              for (final child in children)
                SizedBox(width: width, child: child),
            ],
          );
        }

        // Lưới ô thông tin dark HUD: nền #050F1F, ngăn cách bằng đường 1px #143355.
        final rows = <List<Widget>>[];
        for (var i = 0; i < children.length; i += colCount) {
          rows.add(
            children.sublist(
              i,
              i + colCount > children.length ? children.length : i + colCount,
            ),
          );
        }

        return Container(
          decoration: BoxDecoration(
            color: ReviewHudColors.surfaceSubtle,
            borderRadius: AppRadius.md,
            border: Border.all(color: ReviewHudColors.border),
          ),
          clipBehavior: Clip.antiAlias,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (var r = 0; r < rows.length; r++) ...[
                if (r > 0)
                  const Divider(
                    height: 1,
                    thickness: 1,
                    color: ReviewHudColors.borderSubtle,
                  ),
                IntrinsicHeight(
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      for (var c = 0; c < colCount; c++) ...[
                        if (c > 0)
                          const VerticalDivider(
                            width: 1,
                            thickness: 1,
                            color: ReviewHudColors.borderSubtle,
                          ),
                        Expanded(
                          child: Padding(
                            padding: const EdgeInsets.all(12),
                            child: c < rows[r].length
                                ? rows[r][c]
                                : const SizedBox.shrink(),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ],
            ],
          ),
        );
      },
    );
  }
}
