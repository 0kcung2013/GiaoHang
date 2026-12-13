import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:giaohang_domain/giaohang_domain.dart';
import 'package:latlong2/latlong.dart';

import '../../risk_reports/constants/risk_journey_strings.dart';
import '../../risk_reports/data/risk_journey_repository.dart';
import '../../risk_reports/models/risk_journey.dart';
import '../../risk_reports/widgets/risk_journey_map.dart';
import '../../support_orders/data/support_order_repository.dart';
import '../../support_orders/widgets/support_order_monitoring_card.dart';
import 'support_case_journey_timeline.dart';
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
  static const _summaryHeading = 'Tóm tắt phân công';
  final _mapSection = GlobalKey();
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
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      final wide =
          constraints.maxWidth >= 840 &&
          MediaQuery.textScalerOf(context).scale(1) < 1.4;
      final map = KeyedSubtree(
        key: _mapSection,
        child: _buildMap(
          wide ? 380 : (constraints.maxWidth * .63).clamp(230, 340).toDouble(),
        ),
      );
      final timeline = SupportCaseJourneyTimeline(
        future: _logs,
        selected: _selectedEvent,
        onSelect: (time) {
          setState(() => _selectedEvent = time);
          final mapContext = _mapSection.currentContext;
          if (!wide && mapContext != null) {
            Scrollable.ensureVisible(
              mapContext,
              duration: supportWorkMotion(context, 220),
            );
          }
        },
      );
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 14,
        children: [
          if (widget.order.driverMonitoring != null)
            SupportOrderMonitoringCard(
              order: widget.order,
              heading: _summaryHeading,
            ),
          if (wide)
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: 14,
              children: [
                Expanded(flex: 2, child: map),
                Expanded(child: timeline),
              ],
            )
          else ...[
            map,
            timeline,
          ],
        ],
      );
    },
  );

  Widget _buildMap(double mapHeight) => FutureBuilder<RiskJourney>(
    future: _journey,
    builder: (context, snapshot) {
      final journey = _withLatestFix(snapshot.data);
      final lastTime = journey.points.lastOrNull?.time;
      final String? notice;
      if (snapshot.hasError) {
        notice = RiskJourneyStrings.loadError;
      } else if (snapshot.hasData && snapshot.data!.points.isEmpty) {
        notice = snapshot.data!.unavailableChunks > 0
            ? RiskJourneyStrings.unreadable
            : RiskJourneyStrings.empty;
      } else {
        notice = null;
      }
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 6,
        children: [
          if (snapshot.connectionState != ConnectionState.done)
            const LinearProgressIndicator(
              minHeight: 2,
              color: SupportWorkColors.cyan,
              backgroundColor: SupportWorkColors.border,
            ),
          if (notice != null)
            Container(
              decoration: BoxDecoration(
                color: snapshot.hasError
                    ? SupportWorkColors.errorSoft
                    : SupportWorkColors.bgPage,
                borderRadius: SupportWorkRadius.controlBorder,
              ),
              padding: const EdgeInsets.all(12),
              child: Wrap(
                spacing: 8,
                runSpacing: 4,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  Text(
                    notice,
                    style: SupportWorkText.sans(
                      fontSize: 12.5,
                      color: snapshot.hasError
                          ? SupportWorkColors.error
                          : SupportWorkColors.textSecondary,
                    ),
                  ),
                  if (snapshot.hasError)
                    TextButton(
                      onPressed: () =>
                          setState(() => _journey = _loadJourney()),
                      child: const Text(RiskJourneyStrings.retry),
                    ),
                ],
              ),
            ),
          RiskJourneyMap.forOrder(
            key: ValueKey((journey.points.length, lastTime)),
            order: widget.order,
            eventTime: _selectedEvent,
            journey: journey,
            tileProvider: widget.tileProvider,
            darkStyle: Theme.of(context).brightness == Brightness.dark,
            mapHeight: mapHeight,
            onScrub: _selectedEvent == null
                ? null
                : () => setState(() => _selectedEvent = null),
          ),
        ],
      );
    },
  );
}
