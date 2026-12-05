import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:giaohang_design/giaohang_design.dart';
import 'package:giaohang_domain/giaohang_domain.dart';
import 'package:latlong2/latlong.dart';

import '../../risk_reports/constants/risk_journey_strings.dart';
import '../../risk_reports/data/risk_journey_repository.dart';
import '../../risk_reports/models/risk_journey.dart';
import '../../risk_reports/widgets/risk_journey_map.dart';
import '../../support_orders/data/support_order_repository.dart';
import '../../support_orders/models/support_order.dart';
import '../../support_orders/utils/support_order_ui.dart';
import '../../support_orders/widgets/support_order_monitoring_card.dart';
import 'support_work_theme.dart';

class SupportCaseOrderJourney extends StatefulWidget {
  const SupportCaseOrderJourney({
    required this.order,
    required this.repository,
    this.loadJourney,
    this.tileProvider,
    super.key,
  });

  final RiskOrderSummary order;
  final SupportOrderRepository repository;
  final Future<RiskJourney> Function(String)? loadJourney;
  final TileProvider? tileProvider;

  @override
  State<SupportCaseOrderJourney> createState() =>
      _SupportCaseOrderJourneyState();
}

class _SupportCaseOrderJourneyState extends State<SupportCaseOrderJourney> {
  late Future<RiskJourney> _journey = _loadJourney();
  late final _logs = widget.repository.fetchStatusLogs(widget.order.id);
  DateTime? _selectedEvent;

  Future<RiskJourney> _loadJourney() async =>
      (widget.loadJourney ?? RiskJourneyRepository().fetch)(widget.order.id);

  RiskJourney _withLatestFix(RiskJourney? archive) {
    final monitoring = widget.order.driverMonitoring;
    final time = monitoring?.lastCapturedAt;
    final lat = monitoring?.lastLat;
    final lng = monitoring?.lastLng;
    return RiskJourney([
      ...?archive?.points,
      if (monitoring != null &&
          !monitoring.isReclaimed &&
          time != null &&
          lat != null &&
          lng != null &&
          lat.isFinite &&
          lng.isFinite &&
          lat.abs() <= 90 &&
          lng.abs() <= 180 &&
          (archive == null ||
              archive.points.isEmpty ||
              time.isAfter(archive.points.last.time)))
        RiskJourneyPoint(LatLng(lat, lng), time, monitoring.driverId),
    ], unavailableChunks: archive?.unavailableChunks ?? 0);
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 16,
      children: [
        SupportOrderMonitoringCard(order: widget.order),
        FutureBuilder<RiskJourney>(
          future: _journey,
          builder: (context, snapshot) {
            final journey = _withLatestFix(snapshot.data);
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (snapshot.connectionState != ConnectionState.done)
                  LinearProgressIndicator(
                    minHeight: 2,
                    color: isDark ? SupportWorkColors.cyan : AppColors.accent,
                    backgroundColor: isDark ? SupportWorkColors.border : null,
                  ),
                if (snapshot.hasError)
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    title: Text(
                      RiskJourneyStrings.loadError,
                      style: isDark
                          ? SupportWorkText.sans(
                              fontSize: 13,
                              color: SupportWorkColors.error,
                            )
                          : null,
                    ),
                    trailing: TextButton(
                      onPressed: () =>
                          setState(() => _journey = _loadJourney()),
                      child: const Text(RiskJourneyStrings.retry),
                    ),
                  )
                else if (snapshot.hasData && snapshot.data!.points.isEmpty)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: Text(
                      snapshot.data!.unavailableChunks > 0
                          ? RiskJourneyStrings.unreadable
                          : RiskJourneyStrings.empty,
                      style: isDark
                          ? SupportWorkText.sans(
                              fontSize: 12.5,
                              color: SupportWorkColors.textSecondary,
                            )
                          : null,
                    ),
                  ),
                SizedBox(
                  height: 360,
                  child: RiskJourneyMap.forOrder(
                    key: ValueKey((
                      _selectedEvent,
                      journey.points.length,
                      journey.points.lastOrNull?.time,
                    )),
                    order: widget.order,
                    eventTime:
                        _selectedEvent ??
                        journey.points.lastOrNull?.time ??
                        DateTime.now(),
                    journey: journey,
                    tileProvider: widget.tileProvider,
                    darkStyle: isDark,
                  ),
                ),
              ],
            );
          },
        ),
        Text(
          'Mốc trạng thái',
          style: isDark
              ? SupportWorkText.sans(
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                  color: SupportWorkColors.text,
                )
              : AppTextStyles.headingSmall,
        ),
        FutureBuilder<List<SupportOrderStatusLog>>(
          future: _logs,
          builder: (context, snapshot) {
            if (snapshot.hasError) {
              return Text(
                'Chưa tải được mốc trạng thái.',
                style: isDark
                    ? SupportWorkText.sans(
                        fontSize: 13,
                        color: SupportWorkColors.error,
                      )
                    : null,
              );
            }
            final logs = snapshot.data;
            if (logs == null) {
              return LinearProgressIndicator(
                minHeight: 2,
                color: isDark ? SupportWorkColors.cyan : AppColors.accent,
                backgroundColor: isDark ? SupportWorkColors.border : null,
              );
            }
            if (logs.isEmpty) {
              return Text(
                'Đơn chưa có mốc trạng thái.',
                style: isDark
                    ? SupportWorkText.sans(
                        fontSize: 13,
                        color: SupportWorkColors.textSecondary,
                      )
                    : null,
              );
            }
            var latestIndex = 0;
            for (var i = 1; i < logs.length; i++) {
              if (logs[i].createdAt.isAfter(logs[latestIndex].createdAt)) {
                latestIndex = i;
              }
            }
            return Container(
              padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 12),
              decoration: isDark
                  ? BoxDecoration(
                      color: SupportWorkColors.bgPage,
                      borderRadius: SupportWorkRadius.controlBorder,
                      border: Border.all(color: SupportWorkColors.border),
                    )
                  : null,
              child: Column(
                children: [
                  for (var i = 0; i < logs.length; i++)
                    _JourneyTimelineRow(
                      log: logs[i],
                      isLatest: i == latestIndex,
                      isLast: i == logs.length - 1,
                      selected: _selectedEvent == logs[i].createdAt,
                      isDark: isDark,
                      onTap: () =>
                          setState(() => _selectedEvent = logs[i].createdAt),
                    ),
                ],
              ),
            );
          },
        ),
      ],
    );
  }
}

class _JourneyTimelineRow extends StatelessWidget {
  const _JourneyTimelineRow({
    required this.log,
    required this.isLatest,
    required this.isLast,
    required this.selected,
    required this.isDark,
    required this.onTap,
  });

  final SupportOrderStatusLog log;
  final bool isLatest;
  final bool isLast;
  final bool selected;
  final bool isDark;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final title = log.displayTitle ?? SupportOrderUi.statusLabel(log.status);
    final time = SupportOrderUi.formatDateTime(log.createdAt);
    final highlight = isLatest || selected;
    return Material(
      color: selected && isDark
          ? SupportWorkColors.panelElevated
          : Colors.transparent,
      borderRadius: SupportWorkRadius.controlBorder,
      child: InkWell(
        onTap: onTap,
        borderRadius: SupportWorkRadius.controlBorder,
        hoverColor: isDark ? SupportWorkColors.panelElevated : null,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 6),
          child: IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                SizedBox(
                  width: 20,
                  child: Column(
                    children: [
                      const SizedBox(height: 11),
                      Container(
                        width: 10,
                        height: 10,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: highlight
                              ? (isDark
                                    ? SupportWorkColors.cyan
                                    : AppColors.accent)
                              : (isDark
                                    ? SupportWorkColors.bgPage
                                    : AppColors.bgCard),
                          border: Border.all(
                            color: highlight
                                ? (isDark
                                      ? SupportWorkColors.cyan
                                      : AppColors.accent)
                                : (isDark
                                      ? SupportWorkColors.borderStrong
                                      : AppColors.border),
                            width: highlight ? 2 : 1.5,
                          ),
                          boxShadow: highlight && isDark
                              ? const [
                                  BoxShadow(
                                    color: SupportWorkColors.cyanGlow,
                                    blurRadius: 8,
                                    spreadRadius: 2,
                                  ),
                                ]
                              : null,
                        ),
                      ),
                      if (!isLast)
                        Expanded(
                          child: Container(
                            width: 1.5,
                            margin: const EdgeInsets.symmetric(vertical: 2),
                            color: isDark
                                ? SupportWorkColors.border
                                : AppColors.border,
                          ),
                        ),
                    ],
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.baseline,
                      textBaseline: TextBaseline.alphabetic,
                      children: [
                        Expanded(
                          child: Text(
                            title,
                            style: isDark
                                ? SupportWorkText.sans(
                                    fontSize: 13.5,
                                    fontWeight: highlight
                                        ? FontWeight.w700
                                        : FontWeight.w500,
                                    color: highlight
                                        ? SupportWorkColors.cyan
                                        : SupportWorkColors.text,
                                  )
                                : AppTextStyles.bodyMedium.copyWith(
                                    fontWeight: highlight
                                        ? FontWeight.w600
                                        : null,
                                  ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Text(
                          time,
                          textAlign: TextAlign.right,
                          style: isDark
                              ? SupportWorkText.mono(
                                  fontSize: 12,
                                  color: highlight
                                      ? SupportWorkColors.cyan
                                      : SupportWorkColors.textSecondary,
                                )
                              : AppTextStyles.bodySmall.copyWith(
                                  color: AppColors.textSecondary,
                                ),
                        ),
                      ],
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
