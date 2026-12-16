import 'package:flutter/material.dart';
import 'package:giaohang_design/giaohang_design.dart';

import '../../../core/theme/mobile_ui_style.dart';
import '../models/order_help_option.dart';
import '../order_help_strings.dart';
import 'order_help_artwork.dart';
import 'order_help_choices.dart';

Future<OrderHelpOption?> showOrderHelpCategorySheet(
  BuildContext context, {
  List<OrderHelpOption> options = customerOrderHelpOptions,
}) {
  return showModalBottomSheet<OrderHelpOption>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: Colors.transparent,
    barrierColor: MobileUiStyle.of(context).primary.withValues(alpha: 0.42),
    constraints: const BoxConstraints(maxWidth: 540),
    builder: (_) => _OrderHelpCategorySheet(options: options),
  );
}

class _OrderHelpCategorySheet extends StatelessWidget {
  const _OrderHelpCategorySheet({required this.options});
  final List<OrderHelpOption> options;

  @override
  Widget build(BuildContext context) {
    final style = MobileUiStyle.of(context);
    return Material(
      color: style.bgCard,
      borderRadius: SoftMinimalismRadius.sheet,
      clipBehavior: Clip.antiAlias,
      child: SafeArea(
        top: false,
        child: LayoutBuilder(
          builder: (context, constraints) {
            final narrow = constraints.maxWidth < 360;
            final largeText = MediaQuery.textScalerOf(context).scale(14) > 18;
            final inset = narrow ? AppSpacing.lg : AppSpacing.xl;
            final compact = constraints.maxHeight < 640;
            return ConstrainedBox(
              constraints: BoxConstraints(
                maxHeight: constraints.maxHeight * .93,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const _SheetHandle(),
                  Flexible(
                    child: SingleChildScrollView(
                      padding: EdgeInsets.only(bottom: inset),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          _HelpHeader(
                            inset: inset,
                            compact: narrow || compact,
                            largeText: largeText,
                          ),
                          SizedBox(
                            height: compact ? AppSpacing.md : AppSpacing.xl,
                          ),
                          Padding(
                            padding: EdgeInsets.symmetric(horizontal: inset),
                            child: OrderHelpChoices(
                              options: options,
                              compact: compact,
                              singleColumn:
                                  largeText || constraints.maxWidth < 310,
                              onSelected: (option) =>
                                  Navigator.pop(context, option),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            );
          },
        ),
      ),
    );
  }
}

class _SheetHandle extends StatelessWidget {
  const _SheetHandle();

  @override
  Widget build(BuildContext context) => Container(
    width: 38,
    height: 4,
    margin: const EdgeInsets.symmetric(vertical: AppSpacing.md),
    decoration: BoxDecoration(
      color: MobileUiStyle.of(context).border,
      borderRadius: AppRadius.full,
    ),
  );
}

class _HelpHeader extends StatelessWidget {
  const _HelpHeader({
    required this.inset,
    required this.compact,
    required this.largeText,
  });
  final double inset;
  final bool compact;
  final bool largeText;

  @override
  Widget build(BuildContext context) {
    final style = MobileUiStyle.of(context);
    return Padding(
      padding: EdgeInsets.only(left: inset, right: AppSpacing.sm),
      child: Row(
        children: [
          if (!largeText) ...[
            OrderHelpArtwork.support.image(compact ? 48 : 64),
            SizedBox(width: compact ? AppSpacing.sm : AppSpacing.md),
          ],
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Semantics(
                  header: true,
                  child: Text(
                    OrderHelpStrings.chooseTitle,
                    style: AppTextStyles.headingLarge.copyWith(
                      fontSize: compact ? 18 : 21,
                      fontWeight: FontWeight.w800,
                      letterSpacing: -.45,
                      color: style.primary,
                    ),
                  ),
                ),
                const SizedBox(height: AppSpacing.xs),
                Text(
                  OrderHelpStrings.chooseSubtitle,
                  style: AppTextStyles.bodySmall.copyWith(
                    color: SoftMinimalismColors.muted,
                  ),
                ),
              ],
            ),
          ),
          IconButton(
            tooltip: OrderHelpStrings.close,
            onPressed: () => Navigator.pop(context),
            style: IconButton.styleFrom(
              minimumSize: const Size.square(48),
              foregroundColor: style.primary,
            ),
            icon: CircleAvatar(
              radius: 16,
              backgroundColor: SoftMinimalismColors.background,
              child: Icon(Icons.close_rounded, color: style.primary, size: 19),
            ),
          ),
        ],
      ),
    );
  }
}
