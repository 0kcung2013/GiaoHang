import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';

import '../../risk_reports/models/risk_journey.dart';
import '../../support/widgets/support_work_theme.dart';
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
  Widget build(BuildContext context) => SupportWorkPanel(
    child: FutureBuilder<RiskJourney>(
      future: _journey,
      builder: (context, snapshot) {
        if (snapshot.connectionState != ConnectionState.done) {
          return _JourneyMapSkeleton(
            trackingCode: widget.item.order.trackingCode,
          );
        }
        if (snapshot.hasError) {
          return JourneyEmptyState(
            title: JourneyStrings.mapError,
            onRetry: _reload,
            isError: true,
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
            isError: all.unavailableChunks > 0,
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
                ? constraints.maxHeight
                : 520.0;
            final topOverlay = Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              decoration: BoxDecoration(
                color: SupportWorkColors.panel.withValues(alpha: 0.96),
                borderRadius: SupportWorkRadius.controlBorder,
                border: Border.all(color: SupportWorkColors.border),
                boxShadow: SupportWorkColors.cardShadow,
              ),
              child: Wrap(
                spacing: 8,
                runSpacing: 6,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  Text(
                    widget.item.order.trackingCode,
                    style: SupportWorkText.mono(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w700,
                      color: SupportWorkColors.cyan,
                    ),
                  ),
                  JourneyStatus(status: widget.item.order.status),
                  Text(
                    JourneyStrings.sampleCount(visible.points.length),
                    style: SupportWorkText.mono(
                      fontSize: 11.5,
                      color: SupportWorkColors.textSecondary,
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
                        dropdownColor: SupportWorkColors.panel,
                        isDense: true,
                        style: SupportWorkText.sans(
                          fontSize: 12,
                          color: SupportWorkColors.text,
                        ),
                        decoration: const InputDecoration(
                          isDense: true,
                          fillColor: SupportWorkColors.bgPage,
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
                              style: SupportWorkText.sans(
                                fontSize: 12,
                                color: SupportWorkColors.text,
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
                                style: SupportWorkText.sans(
                                  fontSize: 12,
                                  color: SupportWorkColors.text,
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
                      iconSize: 15,
                      color: SupportWorkColors.cyan,
                      onPressed: _reload,
                      icon: const Icon(CupertinoIcons.arrow_2_circlepath),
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
              eventsBuilder: (selectedTime, onSelectTime) => JourneyEvents(
                future: _events,
                selectedTime: selectedTime,
                onSelectTime: onSelectTime,
                onRetry: () => setState(() {
                  _events = widget.repository.fetchEvents(widget.item.order.id);
                }),
              ),
            );
          },
        );
      },
    ),
  );
}

class _JourneyMapSkeleton extends StatelessWidget {
  const _JourneyMapSkeleton({required this.trackingCode});

  final String trackingCode;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.all(16),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Text(
              trackingCode,
              style: SupportWorkText.mono(
                fontSize: 13,
                fontWeight: FontWeight.w700,
                color: SupportWorkColors.cyan,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                'Đang tải hành trình GPS…',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: SupportWorkText.sans(
                  fontSize: 12.5,
                  color: SupportWorkColors.textSecondary,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        const LinearProgressIndicator(
          minHeight: 2,
          color: SupportWorkColors.cyan,
          backgroundColor: SupportWorkColors.border,
        ),
        const SizedBox(height: 12),
        Expanded(
          child: Container(
            decoration: BoxDecoration(
              color: SupportWorkColors.bgPage,
              borderRadius: SupportWorkRadius.controlBorder,
              border: Border.all(color: SupportWorkColors.border),
            ),
          ),
        ),
      ],
    ),
  );
}
