import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:giaohang_design/giaohang_design.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../risk_reports/constants/risk_journey_strings.dart';
import '../../risk_reports/data/risk_journey_repository.dart';
import '../../risk_reports/models/risk_journey.dart';
import '../../risk_reports/widgets/risk_journey_map.dart';
import '../../support_reviews/twin/review_hud_theme.dart';
import '../constants/support_journey_strings.dart';
import '../data/support_order_context_repository.dart';
import '../models/support_monitoring_journey.dart';
import '../models/support_ticket.dart';

class SupportMonitoringJourneyDialog extends StatefulWidget {
  const SupportMonitoringJourneyDialog({
    required this.ticket,
    this.journeyRepository,
    this.orderRepository,
    this.tileProvider,
    super.key,
  });
  final SupportTicket ticket;
  final RiskJourneyRepository? journeyRepository;
  final SupportOrderContextRepository? orderRepository;
  final TileProvider? tileProvider;

  @override
  State<SupportMonitoringJourneyDialog> createState() =>
      _SupportMonitoringJourneyDialogState();
}

class _SupportMonitoringJourneyDialogState
    extends State<SupportMonitoringJourneyDialog> {
  late final scope = SupportMonitoringJourney(widget.ticket);
  late Future<(RiskJourney, SupportOrderContextData)> future = _load();

  Future<(RiskJourney, SupportOrderContextData)> _load() async {
    final orderId = widget.ticket.orderId!;
    final results = await (
      (widget.journeyRepository ?? RiskJourneyRepository()).fetch(orderId),
      (widget.orderRepository ??
              SupabaseSupportOrderContextRepository(Supabase.instance.client))
          .fetch(orderId),
    ).wait;
    return (scope.select(results.$1), results.$2);
  }

  void _reload() => setState(() {
    future = _load();
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Dialog(
      backgroundColor: isDark ? ReviewHudColors.bgBase : AppColors.bgCard,
      insetPadding: const EdgeInsets.all(AppSpacing.lg),
      shape: RoundedRectangleBorder(
        borderRadius: AppRadius.lg,
        side: isDark
            ? const BorderSide(color: ReviewHudColors.borderStrong)
            : BorderSide.none,
      ),
      child: SizedBox(
        width: 1100,
        height: MediaQuery.sizeOf(context).height * .9,
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.lg),
          child: Column(
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      SupportJourneyStrings.title,
                      style: AppTextStyles.headingMedium.copyWith(
                        color: isDark ? ReviewHudColors.text : null,
                      ),
                    ),
                  ),
                  IconButton(
                    tooltip: RiskJourneyStrings.close,
                    color: isDark ? ReviewHudColors.textSecondary : null,
                    onPressed: () => Navigator.pop(context),
                    icon: const Icon(Icons.close_rounded),
                  ),
                ],
              ),
              Expanded(
                child: !scope.hasWindow
                    ? _message(SupportJourneyStrings.missingWindow, isDark)
                    : FutureBuilder<(RiskJourney, SupportOrderContextData)>(
                        future: future,
                        builder: (context, snapshot) {
                          if (snapshot.connectionState !=
                              ConnectionState.done) {
                            return Center(
                              child: CircularProgressIndicator(
                                color: isDark
                                    ? ReviewHudColors.cyan
                                    : AppColors.accent,
                              ),
                            );
                          }
                          if (snapshot.hasError) {
                            return _message(
                              RiskJourneyStrings.loadError,
                              isDark,
                            );
                          }
                          final (journey, contextData) = snapshot.data!;
                          if (journey.points.isEmpty) {
                            return _message(
                              journey.unavailableChunks > 0
                                  ? RiskJourneyStrings.unreadable
                                  : scope.end!.isBefore(
                                      DateTime.now().subtract(
                                        const Duration(days: 14),
                                      ),
                                    )
                                  ? SupportJourneyStrings.expired
                                  : SupportJourneyStrings.empty,
                              isDark,
                            );
                          }
                          return LayoutBuilder(
                            builder: (context, constraints) =>
                                SingleChildScrollView(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.stretch,
                                    children: [
                                      Text(
                                        '${widget.ticket.trackingCode ?? widget.ticket.orderId} · ${SupportJourneyStrings.window}',
                                        style: AppTextStyles.labelMedium
                                            .copyWith(
                                              color: isDark
                                                  ? ReviewHudColors.text
                                                  : null,
                                            ),
                                      ),
                                      Text(
                                        '${RiskJourneyStrings.formatTime(scope.start!)} → ${RiskJourneyStrings.formatTime(scope.end!)}',
                                        style: AppTextStyles.bodySmall.copyWith(
                                          color: isDark
                                              ? ReviewHudColors.textSecondary
                                              : null,
                                        ),
                                      ),
                                      const SizedBox(height: AppSpacing.md),
                                      SizedBox(
                                        height:
                                            (constraints.maxHeight - 100)
                                                .clamp(520, 900)
                                                .toDouble() *
                                            MediaQuery.textScalerOf(
                                              context,
                                            ).scale(1),
                                        child: RiskJourneyMap.forOrder(
                                          key: ObjectKey(journey),
                                          order: contextData.order,
                                          eventTime: scope.end!,
                                          journey: journey,
                                          tileProvider: widget.tileProvider,
                                        ),
                                      ),
                                      Align(
                                        alignment: Alignment.centerRight,
                                        child: _retryButton(isDark),
                                      ),
                                    ],
                                  ),
                                ),
                          );
                        },
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _retryButton(bool isDark) => TextButton.icon(
    style: TextButton.styleFrom(
      foregroundColor: isDark ? ReviewHudColors.cyan : AppColors.info,
      minimumSize: const Size(48, 48),
      textStyle: AppTextStyles.labelMedium,
    ),
    onPressed: _reload,
    icon: const Icon(Icons.refresh_rounded),
    label: const Text(RiskJourneyStrings.reload),
  );

  Widget _message(String text, bool isDark) => Center(
    child: SingleChildScrollView(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            Icons.route_rounded,
            color: isDark
                ? ReviewHudColors.textSecondary
                : AppColors.textSecondary,
            size: 32,
          ),
          const SizedBox(height: AppSpacing.md),
          Text(
            text,
            textAlign: TextAlign.center,
            style: AppTextStyles.bodyMedium.copyWith(
              color: isDark ? ReviewHudColors.text : null,
            ),
          ),
          if (scope.hasWindow) _retryButton(isDark),
        ],
      ),
    ),
  );
}
