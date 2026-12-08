import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../business_sections.dart';
import 'business_account_menu.dart';
import 'business_charts.dart';
import 'business_form_controls.dart';
import 'business_metric_icon.dart';
import 'business_tab_menu.dart';

abstract final class BusinessPalette {
  static const ink = BusinessVisual.ink;
  static const muted = BusinessVisual.muted;
  static const green = BusinessVisual.accent;
  static const background = BusinessVisual.background;
  static const surface = Colors.white;
  static const line = BusinessVisual.line;
  static const mint = BusinessVisual.tint;
  static const amber = Color(0xff99620a);
}

class BusinessFrame extends StatelessWidget {
  const BusinessFrame({
    super.key,
    required this.signOut,
    required this.child,
    this.customerAccountLocation,
    this.active,
    this.period = BusinessPeriod.month,
    this.toolbar,
  });

  final Future<void> Function() signOut;
  final Widget child;
  final String? customerAccountLocation;
  final BusinessSection? active;
  final BusinessPeriod period;
  final Widget? toolbar;

  String _location(BusinessSection section) =>
      section.location({'period': period.name});

  @override
  Widget build(BuildContext context) {
    final inherited = Theme.of(context);
    final scheme = ColorScheme.fromSeed(
      seedColor: BusinessPalette.green,
      primary: BusinessPalette.green,
      surface: BusinessPalette.surface,
      onSurface: BusinessPalette.ink,
      outline: BusinessPalette.line,
    );
    return Theme(
      data: inherited.copyWith(
        colorScheme: scheme,
        scaffoldBackgroundColor: BusinessPalette.background,
        textTheme: inherited.textTheme.apply(
          bodyColor: BusinessPalette.ink,
          displayColor: BusinessPalette.ink,
        ),
        inputDecorationTheme: businessInputTheme(),
        dialogTheme: const DialogThemeData(
          backgroundColor: BusinessPalette.surface,
          surfaceTintColor: Colors.transparent,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.all(Radius.circular(20)),
            side: BorderSide(color: BusinessPalette.line),
          ),
          titleTextStyle: TextStyle(
            color: BusinessPalette.ink,
            fontSize: 21,
            fontWeight: FontWeight.w800,
          ),
        ),
      ),
      child: Scaffold(
        body: SafeArea(
          child: LayoutBuilder(
            builder: (context, viewport) {
              final compactBrand =
                  toolbar != null &&
                  viewport.maxWidth <
                      MediaQuery.textScalerOf(context).scale(750);
              const brandIcon = BusinessMetricIcon(
                icon: BusinessGlyph.parcel,
                size: 34,
              );
              final brand = compactBrand
                  ? IconButton(
                      onPressed: () => context.go(businessHomePath),
                      tooltip: 'GiaoHang',
                      icon: brandIcon,
                    )
                  : TextButton.icon(
                      onPressed: () => context.go(businessHomePath),
                      icon: brandIcon,
                      label: const Text(
                        'GiaoHang',
                        overflow: TextOverflow.ellipsis,
                      ),
                      style: TextButton.styleFrom(
                        foregroundColor: BusinessPalette.ink,
                        textStyle: Theme.of(context).textTheme.titleLarge
                            ?.copyWith(fontWeight: FontWeight.w800),
                      ),
                    );
              final account = BusinessAccountMenu(
                active: active,
                period: period,
                signOut: signOut,
                accountLocation: customerAccountLocation,
                showLabel:
                    viewport.maxWidth >=
                    MediaQuery.textScalerOf(
                      context,
                    ).scale(toolbar == null ? 480 : 750),
              );
              final tabs = viewport.maxHeight < 350 || active == null
                  ? null
                  : BusinessTabMenu(
                      active: active!,
                      open: (tab) {
                        if (tab != active) context.go(_location(tab));
                      },
                    );
              final wide =
                  viewport.maxWidth >=
                  MediaQuery.textScalerOf(context).scale(1130);
              return Column(
                children: [
                  DecoratedBox(
                    decoration: const BoxDecoration(
                      color: Colors.white,
                      border: Border(
                        bottom: BorderSide(color: BusinessPalette.line),
                      ),
                    ),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 6,
                      ),
                      child: Center(
                        child: ConstrainedBox(
                          constraints: const BoxConstraints(maxWidth: 1560),
                          child: Column(
                            children: [
                              Row(
                                children: [
                                  if (toolbar case final search?) ...[
                                    brand,
                                    const SizedBox(width: 8),
                                    Expanded(
                                      child: Center(
                                        child: ConstrainedBox(
                                          constraints: const BoxConstraints(
                                            maxWidth: 640,
                                          ),
                                          child: search,
                                        ),
                                      ),
                                    ),
                                    const SizedBox(width: 8),
                                  ] else if (wide && tabs != null) ...[
                                    brand,
                                    Expanded(child: Center(child: tabs)),
                                  ] else
                                    Expanded(
                                      child: Align(
                                        alignment:
                                            AlignmentDirectional.centerStart,
                                        child: brand,
                                      ),
                                    ),
                                  account,
                                ],
                              ),
                              if (!wide && tabs != null) ...[
                                const SizedBox(height: 4),
                                tabs,
                              ],
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                  Expanded(child: child),
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}

class BusinessPageBody extends StatelessWidget {
  const BusinessPageBody({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) => SingleChildScrollView(
    padding: EdgeInsets.all(MediaQuery.sizeOf(context).width < 600 ? 14 : 24),
    child: Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 1560),
        child: SizedBox(width: double.infinity, child: child),
      ),
    ),
  );
}

class BusinessHeading extends StatelessWidget {
  const BusinessHeading({
    super.key,
    required this.title,
    this.actions = const [],
    this.showBack = true,
  });

  final String title;
  final List<Widget> actions;
  final bool showBack;

  @override
  Widget build(BuildContext context) => Wrap(
    alignment: WrapAlignment.spaceBetween,
    crossAxisAlignment: WrapCrossAlignment.center,
    runSpacing: 10,
    spacing: 12,
    children: [
      Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (showBack)
            IconButton(
              tooltip: BusinessText.title,
              icon: const Icon(Icons.arrow_back),
              onPressed: () => context.go(businessHomePath),
            ),
          Flexible(
            child: Text(
              title,
              style: TextStyle(
                fontSize: MediaQuery.sizeOf(context).width < 600 ? 26 : 38,
                height: 1.1,
                letterSpacing: -0.9,
                fontWeight: FontWeight.w800,
              ),
              semanticsLabel: title,
            ),
          ),
        ],
      ),
      if (actions.isNotEmpty)
        Wrap(
          spacing: 6,
          runSpacing: 6,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: actions,
        ),
    ],
  );
}

class BusinessSurface extends StatelessWidget {
  const BusinessSurface({super.key, required this.child, this.padding = 16});

  final Widget child;
  final double padding;

  @override
  Widget build(BuildContext context) => Material(
    color: BusinessPalette.surface,
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(13),
      side: const BorderSide(color: BusinessPalette.line),
    ),
    clipBehavior: Clip.antiAlias,
    child: Padding(padding: EdgeInsets.all(padding), child: child),
  );
}

class BusinessPeriodMenu extends StatelessWidget {
  const BusinessPeriodMenu({
    super.key,
    required this.period,
    required this.onSelect,
  });

  final BusinessPeriod period;
  final ValueChanged<BusinessPeriod> onSelect;

  @override
  Widget build(BuildContext context) => SizedBox(
    width: MediaQuery.textScalerOf(context).scale(184).clamp(184.0, 240.0),
    child: BusinessSelect<BusinessPeriod>(
      label: 'Khoảng thời gian',
      value: period,
      options: {
        for (final period in BusinessPeriod.values) period: period.label,
      },
      onChanged: onSelect,
      icon: Icons.calendar_today_outlined,
      showLabel: false,
    ),
  );
}

class BusinessLoadNote extends StatelessWidget {
  const BusinessLoadNote({
    super.key,
    this.retry,
    this.message = BusinessText.unavailable,
  });

  final VoidCallback? retry;
  final String message;

  @override
  Widget build(BuildContext context) => Wrap(
    spacing: 6,
    crossAxisAlignment: WrapCrossAlignment.center,
    children: [
      Text(message, style: const TextStyle(color: BusinessPalette.muted)),
      if (retry != null)
        TextButton(onPressed: retry, child: const Text(BusinessText.retry)),
    ],
  );
}
