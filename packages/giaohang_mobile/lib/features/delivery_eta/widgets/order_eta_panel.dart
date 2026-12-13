import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:giaohang_design/giaohang_design.dart';
import 'package:giaohang_domain/giaohang_domain.dart';

import '../../../core/models/order_model.dart';
import '../../../core/theme/mobile_ui_style.dart';
import '../models/order_eta.dart';
import '../order_eta_providers.dart';
import '../order_eta_strings.dart';

class OrderEtaPanel extends ConsumerStatefulWidget {
  const OrderEtaPanel({
    super.key,
    required this.order,
    this.showDetails = true,
    this.showTotal = false,
  });

  final OrderModel order;
  final bool showDetails;
  final bool showTotal;

  @override
  ConsumerState<OrderEtaPanel> createState() => _OrderEtaPanelState();
}

class _OrderEtaPanelState extends ConsumerState<OrderEtaPanel> {
  Timer? _timer;
  bool _expanded = false;

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(const Duration(seconds: 15), (_) {
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  void didUpdateWidget(covariant OrderEtaPanel oldWidget) {
    super.didUpdateWidget(oldWidget);
    final old = oldWidget.order, next = widget.order;
    if (old.id == next.id && old.driverId != next.driverId) {
      Future.microtask(() {
        if (mounted) ref.invalidate(orderEtaProvider(next.id));
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final style = MobileUiStyle.of(context);
    final order = widget.order;
    if (order.isRecipientHeld) {
      final time = VietnamTime.toWallClock(order.recipientHold!.until);
      return _EtaCardShell(
        style: style,
        child: Row(
          children: [
            _EtaIconBadge(
              icon: Icons.pause_circle_outline_rounded,
              color: style.warning,
              background: style.warning.withValues(alpha: 0.14),
            ),
            const SizedBox(width: AppSpacing.md),
            Expanded(
              child: Text(
                'Khách hẹn giao lại lúc ${_two(time.hour)}:${_two(time.minute)}',
                style: AppTextStyles.labelMedium.copyWith(
                  color: style.textPrimary,
                ),
              ),
            ),
          ],
        ),
      );
    }

    final active =
        order.driverId != null &&
        const {'assigned', 'picking_up', 'delivering'}.contains(order.status);
    if (!active && !const {'pending', 'confirmed'}.contains(order.status)) {
      return const SizedBox.shrink();
    }

    final response = active
        ? ref.watch(orderEtaProvider(order.id)).valueOrNull
        : null;
    final serverEta =
        response?.data == null ||
            (response?.data?['driver_id'] == order.driverId &&
                response?.isFixed == true)
        ? response
        : null;
    final eta = serverEta == null
        ? null
        : ref.watch(orderEtaDisplayProvider((order: order, eta: serverEta)));

    final now = DateTime.now();
    final predicted = eta?.predictedAt;
    final local = predicted == null ? null : VietnamTime.toWallClock(predicted);
    final hasEstimate = active && eta?.hasEstimate == true && local != null;

    if (!hasEstimate) {
      final title = !active
          ? OrderEtaStrings.waiting
          : eta?.issue != null
          ? OrderEtaStrings.unavailable
          : OrderEtaStrings.calculating;
      final subtitle = active && eta?.issue != null
          ? OrderEtaStrings.retrying
          : null;
      return _EtaCardShell(
        key: const ValueKey('order-eta-panel'),
        style: style,
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            _EtaIconBadge(
              icon: Icons.schedule_rounded,
              color: style.accent,
              background: style.accentLight,
            ),
            const SizedBox(width: AppSpacing.md),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: AppTextStyles.labelMedium.copyWith(
                      color: style.textPrimary,
                    ),
                  ),
                  if (subtitle != null) ...[
                    const SizedBox(height: 2),
                    Text(
                      subtitle,
                      style: AppTextStyles.bodySmall.copyWith(
                        color: style.textSecondary,
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      );
    }

    final isStale = eta!.staleAt(now);
    final total = widget.showTotal ? eta.plannedMinutes : null;
    final deadline = widget.showTotal && order.estimatedDeliveryAt != null
        ? VietnamTime.toWallClock(order.estimatedDeliveryAt!)
        : null;
    final remainingMinutes = eta.remainingAt(now);
    final isDelayed = !isStale && remainingMinutes == 0;
    final statusLabel = isStale
        ? OrderEtaStrings.stale
        : isDelayed
        ? OrderEtaStrings.delayed
        : OrderEtaStrings.remaining(remainingMinutes);

    final badgeBg = isDelayed
        ? style.error.withValues(alpha: 0.12)
        : isStale
        ? style.warning.withValues(alpha: 0.16)
        : style.accentLight;
    final badgeFg = isDelayed
        ? style.error
        : isStale
        ? style.textPrimary
        : style.accentInk;

    final details = _EtaBreakdownData.from(eta);
    final canExpand =
        (widget.showDetails || eta.usesDirectLightgbm) && details.hasContent;
    final animDuration = MediaQuery.disableAnimationsOf(context)
        ? Duration.zero
        : AppDuration.fast;

    return _EtaCardShell(
      key: const ValueKey('order-eta-panel'),
      style: style,
      padding: EdgeInsets.zero,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: EdgeInsets.fromLTRB(
              AppSpacing.lg,
              AppSpacing.md,
              AppSpacing.lg,
              AppSpacing.md,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(Icons.schedule_rounded, size: 16, color: style.accent),
                    const SizedBox(width: AppSpacing.xs),
                    Expanded(
                      child: Text(
                        widget.showTotal
                            ? OrderEtaStrings.completion
                            : OrderEtaStrings.predicted,
                        style: AppTextStyles.labelMedium.copyWith(
                          color: style.textSecondary,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.xs),
                SizedBox(
                  width: double.infinity,
                  child: Wrap(
                    spacing: AppSpacing.sm,
                    runSpacing: AppSpacing.xs,
                    alignment: WrapAlignment.spaceBetween,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      Text(
                        '${_two(local.hour)}:${_two(local.minute)}',
                        style: AppTextStyles.displayMedium.copyWith(
                          color: style.primary,
                          fontWeight: FontWeight.w800,
                          height: 1.15,
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: AppSpacing.md,
                          vertical: 5,
                        ),
                        decoration: BoxDecoration(
                          color: badgeBg,
                          borderRadius: AppRadius.full,
                        ),
                        child: Text(
                          statusLabel,
                          style: AppTextStyles.labelMedium.copyWith(
                            color: badgeFg,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                if (total != null) ...[
                  const SizedBox(height: AppSpacing.xs),
                  Text(
                    OrderEtaStrings.plannedDuration(total),
                    style: AppTextStyles.bodySmall.copyWith(
                      color: style.textSecondary,
                    ),
                  ),
                ],
                if (deadline != null) ...[
                  const SizedBox(height: AppSpacing.xs),
                  Text(
                    OrderEtaStrings.deadline(
                      '${_two(deadline.hour)}:${_two(deadline.minute)}',
                    ),
                    style: AppTextStyles.labelMedium.copyWith(
                      color: style.textPrimary,
                    ),
                  ),
                ],
              ],
            ),
          ),
          if (canExpand) ...[
            Divider(
              height: 1,
              thickness: 1,
              color: style.border.withValues(alpha: 0.75),
            ),
            Material(
              color: Colors.transparent,
              child: InkWell(
                onTap: () => setState(() => _expanded = !_expanded),
                borderRadius: BorderRadius.vertical(
                  bottom: _expanded ? Radius.zero : style.radius.lg.bottomLeft,
                ),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(minHeight: 48),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.lg,
                      vertical: AppSpacing.sm,
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: Text(
                            OrderEtaStrings.details,
                            style: AppTextStyles.labelMedium.copyWith(
                              color: style.textSecondary,
                            ),
                          ),
                        ),
                        Icon(
                          _expanded
                              ? Icons.keyboard_arrow_up_rounded
                              : Icons.keyboard_arrow_down_rounded,
                          size: 20,
                          color: style.textSecondary,
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
            AnimatedSize(
              duration: animDuration,
              curve: AppCurve.standard,
              alignment: Alignment.topCenter,
              child: _expanded
                  ? Padding(
                      padding: const EdgeInsets.fromLTRB(
                        AppSpacing.md,
                        0,
                        AppSpacing.md,
                        AppSpacing.md,
                      ),
                      child: _EtaDetailsCard(details: details),
                    )
                  : const SizedBox.shrink(),
            ),
          ],
        ],
      ),
    );
  }
}

class _EtaCardShell extends StatelessWidget {
  const _EtaCardShell({
    super.key,
    required this.style,
    required this.child,
    this.padding = const EdgeInsets.all(AppSpacing.md),
  });

  final MobileUiStyle style;
  final Widget child;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: padding,
      decoration: BoxDecoration(
        color: style.bgWarm,
        borderRadius: style.radius.lg,
        border: Border.all(color: style.border.withValues(alpha: 0.75)),
      ),
      clipBehavior: Clip.antiAlias,
      child: child,
    );
  }
}

class _EtaIconBadge extends StatelessWidget {
  const _EtaIconBadge({
    required this.icon,
    required this.color,
    required this.background,
  });

  final IconData icon;
  final Color color;
  final Color background;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 36,
      height: 36,
      decoration: BoxDecoration(color: background, shape: BoxShape.circle),
      child: Icon(icon, size: 20, color: color),
    );
  }
}

class _EtaStepItem {
  const _EtaStepItem({
    required this.label,
    required this.minutes,
    this.isTravel = false,
    this.source,
  });

  final String label;
  final double minutes;
  final bool isTravel;
  final String? source;
}

class _EtaBreakdownData {
  const _EtaBreakdownData({
    required this.distanceMeters,
    required this.steps,
    required this.preparationRemoved,
    required this.usesSimulatedLightgbm,
  });

  factory _EtaBreakdownData.from(OrderEta eta) {
    final steps = <_EtaStepItem>[
      if (eta.number('preparation_minutes') > 0)
        _EtaStepItem(
          label: OrderEtaStrings.prepare,
          minutes: eta.number('preparation_minutes'),
        ),
      if (eta.data?['approach'] != null)
        _EtaStepItem(
          label: OrderEtaStrings.approach,
          minutes: (eta.data!['approach']['travel_minutes'] as num).toDouble(),
          isTravel: true,
          source: _travelSource(eta.data!['approach'] as Map),
        ),
      if (eta.number('pickup_minutes') > 0)
        _EtaStepItem(
          label: OrderEtaStrings.pickupHandling,
          minutes: eta.number('pickup_minutes'),
          source:
              eta.data?['pickup_duration_source'] ==
                  'warehouse_pickup_lightgbm_v1'
              ? OrderEtaStrings.lightgbmSource
              : eta.usesDirectLightgbm
              ? OrderEtaStrings.defaultSource
              : null,
        ),
      if (eta.data?['delivery'] != null)
        _EtaStepItem(
          label: OrderEtaStrings.delivery,
          minutes: (eta.data!['delivery']['travel_minutes'] as num).toDouble(),
          isTravel: true,
          source: _travelSource(eta.data!['delivery'] as Map),
        ),
      if (eta.number('handoff_minutes') > 0)
        _EtaStepItem(
          label: OrderEtaStrings.deliveryHandling,
          minutes: eta.number('handoff_minutes'),
        ),
    ];
    return _EtaBreakdownData(
      distanceMeters: eta.distanceMeters,
      steps: steps,
      preparationRemoved: eta.number('preparation_removed_minutes') == 5,
      usesSimulatedLightgbm:
          eta.usesDirectLightgbm &&
          (eta.isSynthetic || eta.data?['pickup_sample_source'] == 'synthetic'),
    );
  }

  final double? distanceMeters;
  final List<_EtaStepItem> steps;
  final bool preparationRemoved;
  final bool usesSimulatedLightgbm;

  static String? _travelSource(Map leg) =>
      switch (leg['travel_duration_source']) {
        'route_duration_lightgbm_v1' =>
          leg['baseline_minutes'] is num
              ? OrderEtaStrings.lightgbmWithOsrm(
                  (leg['baseline_minutes'] as num).toDouble(),
                )
              : OrderEtaStrings.lightgbmSource,
        'osrm' => OrderEtaStrings.osrmSource,
        'distance_25_kmh' => OrderEtaStrings.defaultSource,
        _ => null,
      };

  bool get hasContent =>
      distanceMeters != null || steps.isNotEmpty || preparationRemoved;
}

class _EtaDetailsCard extends StatelessWidget {
  const _EtaDetailsCard({required this.details});

  final _EtaBreakdownData details;

  @override
  Widget build(BuildContext context) {
    final style = MobileUiStyle.of(context);
    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: style.bgCard,
        borderRadius: style.radius.md,
        border: Border.all(color: style.border.withValues(alpha: 0.7)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (details.distanceMeters != null) ...[
            Row(
              children: [
                Icon(Icons.route_rounded, size: 16, color: style.accent),
                const SizedBox(width: AppSpacing.xs),
                Expanded(
                  child: Text(
                    OrderEtaStrings.distanceLabel,
                    style: AppTextStyles.bodySmall.copyWith(
                      color: style.textSecondary,
                    ),
                  ),
                ),
                const SizedBox(width: AppSpacing.sm),
                Text(
                  OrderEtaStrings.distance(details.distanceMeters!),
                  style: AppTextStyles.labelMedium.copyWith(
                    color: style.textPrimary,
                    fontWeight: FontWeight.w700,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
              ],
            ),
            if (details.steps.isNotEmpty || details.preparationRemoved)
              Divider(
                height: AppSpacing.lg,
                thickness: 1,
                color: style.border.withValues(alpha: 0.75),
              ),
          ],
          for (var i = 0; i < details.steps.length; i++)
            Padding(
              padding: EdgeInsets.only(
                bottom: i == details.steps.length - 1 ? 0 : AppSpacing.sm,
              ),
              child: _EtaStepRow(step: details.steps[i]),
            ),
          if (details.preparationRemoved) ...[
            if (details.steps.isNotEmpty) const SizedBox(height: AppSpacing.sm),
            Container(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.sm,
                vertical: AppSpacing.xs,
              ),
              decoration: BoxDecoration(
                color: style.success.withValues(alpha: 0.10),
                borderRadius: style.radius.sm,
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    Icons.check_circle_outline_rounded,
                    size: 14,
                    color: style.success,
                  ),
                  const SizedBox(width: AppSpacing.xs),
                  Flexible(
                    child: Text(
                      OrderEtaStrings.preparationRemoved,
                      style: AppTextStyles.labelSmall.copyWith(
                        color: style.textPrimary,
                        letterSpacing: 0,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _EtaStepRow extends StatelessWidget {
  const _EtaStepRow({required this.step});

  final _EtaStepItem step;

  @override
  Widget build(BuildContext context) {
    final style = MobileUiStyle.of(context);
    final row = Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(top: 6),
          child: Container(
            width: 6,
            height: 6,
            decoration: BoxDecoration(
              color: step.isTravel
                  ? style.accent
                  : style.textMuted.withValues(alpha: 0.45),
              shape: BoxShape.circle,
            ),
          ),
        ),
        const SizedBox(width: AppSpacing.sm),
        Expanded(
          child: Text(
            step.label,
            style: AppTextStyles.bodySmall.copyWith(color: style.textSecondary),
          ),
        ),
        const SizedBox(width: AppSpacing.sm),
        Expanded(
          child: Text(
            OrderEtaStrings.travelDuration(step.minutes),
            textAlign: TextAlign.end,
            style: AppTextStyles.labelMedium.copyWith(
              color: style.textPrimary,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
        ),
      ],
    );
    final source = step.source;
    return source == null ? row : Tooltip(message: source, child: row);
  }
}

String _two(int value) => value.toString().padLeft(2, '0');
