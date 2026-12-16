import 'package:flutter/material.dart';
import 'package:giaohang_design/giaohang_design.dart';

import '../../../core/theme/mobile_ui_style.dart';
import '../models/order_help_option.dart';
import '../order_help_strings.dart';
import 'order_help_artwork.dart';

class OrderHelpChoices extends StatelessWidget {
  const OrderHelpChoices({
    super.key,
    required this.options,
    required this.compact,
    required this.singleColumn,
    required this.onSelected,
  });

  final List<OrderHelpOption> options;
  final bool compact;
  final bool singleColumn;
  final ValueChanged<OrderHelpOption> onSelected;

  @override
  Widget build(BuildContext context) {
    final support = options
        .where((o) => o.channel == OrderHelpChannel.support)
        .toList();
    final reports = options.where((o) => o.channel == OrderHelpChannel.risk);
    final spacing = compact ? AppSpacing.sm : AppSpacing.md;
    final columns = singleColumn ? 1 : 2;

    Widget tile(OrderHelpOption option, {bool wide = false}) => _Choice(
      option: option,
      wide: wide,
      compact: compact,
      onTap: () => onSelected(option),
    );

    return Column(
      spacing: spacing,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (var i = 0; i < support.length; i += columns)
          if (singleColumn || i + 1 == support.length)
            tile(support[i], wide: true)
          else
            IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                spacing: spacing,
                children: [
                  Expanded(child: tile(support[i])),
                  Expanded(child: tile(support[i + 1])),
                ],
              ),
            ),
        for (final option in reports) tile(option, wide: true),
      ],
    );
  }
}

class _Choice extends StatelessWidget {
  const _Choice({
    required this.option,
    required this.wide,
    required this.compact,
    required this.onTap,
  });

  final OrderHelpOption option;
  final bool wide;
  final bool compact;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final style = MobileUiStyle.of(context);
    final artwork = OrderHelpArtwork.forOption(option);
    final report = option.channel == OrderHelpChannel.risk;
    final tone = switch (artwork) {
      OrderHelpArtwork.missing => style.bgWarm,
      OrderHelpArtwork.delay => SoftMinimalismColors.tint,
      OrderHelpArtwork.contact => const Color(0xFFEBF9F3),
      OrderHelpArtwork.cargo => const Color(0xFFFFF1EB),
      OrderHelpArtwork.payment => const Color(0xFFF4F0FF),
      OrderHelpArtwork.safety ||
      OrderHelpArtwork.report => const Color(0xFFFFF1F2),
      _ => const Color(0xFFECF8FF),
    };
    final label = option.shortLabel ?? option.label;
    final title = Text(
      label,
      textAlign: wide ? TextAlign.start : TextAlign.center,
      style: AppTextStyles.labelLarge.copyWith(
        color: style.primary,
        fontSize: compact ? 13 : 14,
        letterSpacing: 0,
        height: 1.35,
        fontWeight: FontWeight.w700,
      ),
    );
    final channel = report
        ? OrderHelpStrings.reportChannel
        : OrderHelpStrings.supportChannel;
    return Semantics(
      button: true,
      label: '$label. $channel',
      hint: option.description,
      excludeSemantics: true,
      onTap: onTap,
      child: Material(
        color: tone,
        borderRadius: AppRadius.xl,
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: EdgeInsets.symmetric(
              vertical: compact ? AppSpacing.sm : AppSpacing.lg,
              horizontal: wide ? AppSpacing.lg : AppSpacing.sm,
            ),
            child: wide
                ? Row(
                    children: [
                      artwork.image(compact ? 40 : 48),
                      const SizedBox(width: AppSpacing.md),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            title,
                            if (report) ...[
                              const SizedBox(height: AppSpacing.xs),
                              Text(
                                OrderHelpStrings.reportChannel,
                                style: AppTextStyles.labelMedium.copyWith(
                                  color: const Color(0xFFAD2639),
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                      const SizedBox(width: AppSpacing.xs),
                      Icon(Icons.chevron_right_rounded, color: style.primary),
                    ],
                  )
                : Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      artwork.image(compact ? 44 : 56),
                      const SizedBox(height: AppSpacing.sm),
                      title,
                    ],
                  ),
          ),
        ),
      ),
    );
  }
}
