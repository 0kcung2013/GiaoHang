import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:giaohang_design/giaohang_design.dart';

import '../../risk_reports/models/risk_journey.dart';
import '../constants/journey_palette.dart';
import '../../support_orders/models/support_order.dart';
import '../constants/journey_strings.dart';
import '../data/journey_archive_repository.dart';
import '../models/archived_journey_order.dart';
import 'journey_empty_state.dart';
import 'journey_events.dart';
import 'journey_playback.dart';
import 'journey_status.dart';

class JourneyDetailPanel extends StatefulWidget {
  const JourneyDetailPanel({
    required this.item,
    required this.repository,
    this.onInvalidate,
    this.tileProvider,
    super.key,
  });
  final ArchivedJourneyOrder item;
  final JourneyArchiveRepository repository;
  final VoidCallback? onInvalidate;
  final TileProvider? tileProvider;
  @override
  State<JourneyDetailPanel> createState() => _JourneyDetailPanelState();
}

class _JourneyDetailPanelState extends State<JourneyDetailPanel> {
  late Future<RiskJourney> _journey = widget.repository.fetchJourney(
    widget.item.order.id,
  );
  late Future<List<SupportOrderStatusLog>> _events = _loadEvents();
  String? _driverId;

  Future<List<SupportOrderStatusLog>> _loadEvents() {
    final future = widget.repository.fetchEvents(widget.item.order.id);
    future.ignore();
    return future;
  }

  void _reload() => setState(() {
    widget.onInvalidate?.call();
    _driverId = null;
    _journey = widget.repository.fetchJourney(widget.item.order.id);
    _events = _loadEvents();
  });

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: BoxDecoration(
      color: JourneyPalette.cardBg,
      borderRadius: AppRadius.lg,
      border: Border.all(color: JourneyPalette.cardBorder),
    ),
    child: ClipRRect(
      borderRadius: AppRadius.lg,
      child: FutureBuilder<RiskJourney>(
        future: _journey,
        builder: (context, snapshot) {
          if (snapshot.connectionState != ConnectionState.done) {
            return const Center(
              child: CircularProgressIndicator(color: JourneyPalette.accent),
            );
          }
          if (snapshot.hasError) {
            return JourneyEmptyState(
              title: JourneyStrings.mapError,
              onRetry: _reload,
            );
          }
          final all = snapshot.data!;
          if (all.points.isEmpty) {
            return JourneyEmptyState(
              title: JourneyStrings.noPoints,
              subtitle: all.unavailableChunks > 0
                  ? JourneyStrings.mapError
                  : JourneyStrings.noPointsHint,
              onRetry: _reload,
            );
          }
          final drivers = all.points.map((p) => p.driverId).toSet().toList();
          final visible = _driverId == null
              ? all
              : RiskJourney(
                  all.points.where((p) => p.driverId == _driverId),
                  unavailableChunks: all.unavailableChunks,
                );
          return LayoutBuilder(
            builder: (context, constraints) {
              final mapHeight = constraints.maxHeight.isFinite
                  ? constraints.maxHeight.clamp(320.0, 1200.0)
                  : 520.0;
              final topOverlay = Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 8,
                ),
                decoration: BoxDecoration(
                  color: JourneyPalette.cardBg.withValues(alpha: 0.96),
                  borderRadius: AppRadius.md,
                  border: Border.all(color: JourneyPalette.cardBorder),
                  boxShadow: AppShadow.card,
                ),
                child: Wrap(
                  spacing: 8,
                  runSpacing: 6,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Text(
                      widget.item.order.trackingCode,
                      style: AppTextStyles.mono.copyWith(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w700,
                        color: JourneyPalette.ink,
                      ),
                    ),
                    JourneyStatus(status: widget.item.order.status),
                    Text(
                      JourneyStrings.sampleCount(visible.points.length),
                      style: AppTextStyles.labelSmall.copyWith(
                        color: JourneyPalette.inkMuted,
                        letterSpacing: 0,
                      ),
                    ),
                    if (drivers.length > 1)
                      ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 190),
                        child: DropdownButtonFormField<String>(
                          key: ValueKey(
                            'driver-${widget.item.order.id}/${identityHashCode(all)}/$_driverId',
                          ),
                          initialValue: _driverId == null
                              ? '__all'
                              : _driverId!.isEmpty
                              ? '__unknown'
                              : _driverId,
                          isExpanded: true,
                          dropdownColor: JourneyPalette.cardBg,
                          isDense: true,
                          style: AppTextStyles.bodySmall.copyWith(
                            color: JourneyPalette.ink,
                          ),
                          decoration: const InputDecoration(
                            isDense: true,
                            fillColor: JourneyPalette.subtleBg,
                            contentPadding: EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 6,
                            ),
                            labelText: JourneyStrings.driver,
                          ),
                          items: [
                            DropdownMenuItem(
                              value: '__all',
                              child: Text(
                                JourneyStrings.allDrivers,
                                style: AppTextStyles.bodySmall.copyWith(
                                  color: JourneyPalette.ink,
                                ),
                              ),
                            ),
                            for (final id in drivers)
                              DropdownMenuItem(
                                value: id.isEmpty ? '__unknown' : id,
                                child: Text(
                                  id.isEmpty
                                      ? JourneyStrings.unknownDriver
                                      : JourneyStrings.driverId(id),
                                  style: AppTextStyles.bodySmall.copyWith(
                                    color: JourneyPalette.ink,
                                  ),
                                ),
                              ),
                          ],
                          onChanged: (value) => setState(
                            () => _driverId = value == '__all'
                                ? null
                                : value == '__unknown'
                                ? ''
                                : value,
                          ),
                        ),
                      ),
                    SizedBox(
                      width: 28,
                      height: 28,
                      child: IconButton(
                        tooltip: JourneyStrings.refresh,
                        padding: EdgeInsets.zero,
                        iconSize: 17,
                        color: JourneyPalette.inkSecondary,
                        onPressed: _reload,
                        icon: const Icon(Icons.refresh_rounded),
                      ),
                    ),
                  ],
                ),
              );

              return JourneyPlayback(
                key: ValueKey(
                  '${widget.item.order.id}/${_driverId ?? 'all'}/${identityHashCode(all)}',
                ),
                order: widget.item.order,
                journey: visible,
                tileProvider: widget.tileProvider,
                mapHeight: mapHeight,
                topOverlay: topOverlay,
                eventsOverlay: JourneyEvents(
                  future: _events,
                  onRetry: () => setState(() {
                    _events = widget.repository.fetchEvents(
                      widget.item.order.id,
                    );
                  }),
                ),
              );
            },
          );
        },
      ),
    ),
  );
}
