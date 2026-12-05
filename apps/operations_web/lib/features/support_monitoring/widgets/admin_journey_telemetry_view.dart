import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:giaohang_design/giaohang_design.dart';
import 'package:latlong2/latlong.dart';

import '../../admin/widgets/admin_isometric_reveal.dart';
import '../../admin/widgets/lookup_charts/admin_lookup_viz_kit.dart';
import '../../risk_reports/models/risk_journey.dart';
import '../../support_orders/utils/support_order_ui.dart';
import '../../support_reviews/twin/review_hud_theme.dart';
import '../constants/journey_strings.dart';
import '../data/journey_archive_repository.dart';
import '../models/archived_journey_order.dart';
import 'admin_journey_status_selector.dart';
import 'journey_archive_map.dart';
import 'journey_empty_state.dart';

/// Giao diện GIS Telemetry & Biểu đồ sóng vận tốc GPS dành riêng cho Admin Hành trình.
class AdminJourneyTelemetryView extends StatefulWidget {
  const AdminJourneyTelemetryView({
    required this.allArchives,
    required this.filtered,
    required this.selectedId,
    required this.loading,
    required this.failed,
    required this.days,
    required this.range,
    required this.searchController,
    required this.repository,
    required this.onQueryChanged,
    required this.onDaysChanged,
    required this.onPickDateRange,
    required this.onRefresh,
    required this.onOpenCases,
    required this.onSelectOrder,
    required this.detailBuilder,
    this.tileProvider,
    super.key,
  });

  final List<ArchivedJourneyOrder> allArchives;
  final List<ArchivedJourneyOrder> filtered;
  final String? selectedId;
  final bool loading;
  final bool failed;
  final int? days;
  final DateTimeRange? range;
  final TextEditingController searchController;
  final JourneyArchiveRepository repository;
  final TileProvider? tileProvider;
  final ValueChanged<String> onQueryChanged;
  final ValueChanged<int?> onDaysChanged;
  final VoidCallback onPickDateRange;
  final VoidCallback onRefresh;
  final VoidCallback onOpenCases;
  final ValueChanged<String?> onSelectOrder;
  final Widget Function(ArchivedJourneyOrder) detailBuilder;

  @override
  State<AdminJourneyTelemetryView> createState() =>
      _AdminJourneyTelemetryViewState();
}

class _AdminJourneyTelemetryViewState extends State<AdminJourneyTelemetryView> {
  static const _pageSize = 10;
  int _page = 0;
  AdminJourneyGroup _group = AdminJourneyGroup.all;
  String? _loadedJourneyOrderId;
  Future<RiskJourney>? _journeyFuture;

  @override
  void initState() {
    super.initState();
    _syncJourneyFuture();
  }

  @override
  void didUpdateWidget(covariant AdminJourneyTelemetryView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.filtered.length != widget.filtered.length) {
      final maxPage = widget.filtered.isEmpty
          ? 0
          : (widget.filtered.length - 1) ~/ _pageSize;
      if (_page > maxPage) _page = 0;
    }
    if (oldWidget.selectedId != widget.selectedId) {
      _syncJourneyFuture();
    }
    final selected = widget.filtered
        .where((item) => item.order.id == widget.selectedId)
        .firstOrNull;
    if (selected != null && !_group.includes(selected)) {
      _group = AdminJourneyGroup.all;
      _page = 0;
    }
  }

  void _selectGroup(AdminJourneyGroup group) {
    if (_group == group) return;
    final selected = widget.filtered
        .where((item) => item.order.id == widget.selectedId)
        .firstOrNull;
    setState(() {
      _group = group;
      _page = 0;
    });
    if (selected != null && !group.includes(selected)) {
      widget.onSelectOrder(null);
    }
  }

  void _syncJourneyFuture() {
    final id = widget.selectedId;
    if (id == null) {
      _loadedJourneyOrderId = null;
      _journeyFuture = null;
      return;
    }
    if (_loadedJourneyOrderId != id) {
      _loadedJourneyOrderId = id;
      _journeyFuture = widget.repository.fetchJourney(id);
    }
  }

  static const _dayOptions = <({int days, String label})>[
    (days: 0, label: 'Hôm nay'),
    (days: 3, label: '3 ngày'),
    (days: 7, label: '7 ngày'),
    (days: 14, label: '14 ngày'),
  ];

  @override
  Widget build(BuildContext context) {
    final items = widget.filtered.where(_group.includes).toList();
    final emptyLoading = widget.loading && widget.allArchives.isEmpty;
    final totalChunks = items.fold<int>(0, (s, e) => s + e.archive.chunks);
    final selected = items
        .where((e) => e.order.id == widget.selectedId)
        .firstOrNull;

    final totalPages = items.isEmpty
        ? 1
        : ((items.length - 1) ~/ _pageSize) + 1;
    final currentPage = _page.clamp(0, totalPages - 1);
    final start = currentPage * _pageSize;
    final pageItems = items.skip(start).take(_pageSize).toList();

    return Theme(
      data: reviewHudThemeData(Theme.of(context)),
      child: SizedBox.expand(
        child: RepaintBoundary(
          child: ReviewHudBackdrop(
            child: ListView(
              padding: const EdgeInsets.all(16),
              children: [
                Row(
                  children: [
                    Container(
                      width: 3,
                      height: 18,
                      margin: const EdgeInsets.only(right: 10),
                      decoration: BoxDecoration(
                        color: ReviewHudColors.cyan,
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                    Expanded(
                      child: Text(
                        JourneyStrings.title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppTextStyles.headingMedium.copyWith(
                          color: Colors.white,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    OutlinedButton.icon(
                      onPressed: widget.onOpenCases,
                      style: OutlinedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 6,
                        ),
                        minimumSize: Size.zero,
                      ),
                      icon: const Icon(Icons.warning_amber_rounded, size: 15),
                      label: const Text(
                        'Sự cố',
                        style: TextStyle(fontSize: 11.5),
                      ),
                    ),
                    const SizedBox(width: 6),
                    IconButton(
                      tooltip: JourneyStrings.refresh,
                      color: ReviewHudColors.cyan,
                      onPressed: widget.loading ? null : widget.onRefresh,
                      icon: const Icon(Icons.refresh_rounded, size: 19),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                AdminJourneyStatusSelector(
                  journeys: widget.filtered,
                  showCounts:
                      !emptyLoading &&
                      !(widget.failed && widget.allArchives.isEmpty),
                  selected: _group,
                  onSelected: _selectGroup,
                ),
                const SizedBox(height: 12),
                AdminIsometricReveal(
                  selection: _group,
                  child: LayoutBuilder(
                    builder: (context, constraints) {
                      final wide = constraints.maxWidth >= 960;
                      final listPanel = _buildListPanel(
                        items: items,
                        pageItems: pageItems,
                        start: start,
                        currentPage: currentPage,
                        totalPages: totalPages,
                        totalChunks: totalChunks,
                      );
                      final rightPanel = _buildMapAndTelemetry(
                        items: items,
                        selected: selected,
                        mapHeight: wide ? 420 : 340,
                      );
                      if (wide) {
                        return Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(flex: 4, child: listPanel),
                            const SizedBox(width: 12),
                            Expanded(flex: 7, child: rightPanel),
                          ],
                        );
                      }
                      return Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          rightPanel,
                          const SizedBox(height: 12),
                          listPanel,
                        ],
                      );
                    },
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildListPanel({
    required List<ArchivedJourneyOrder> items,
    required List<ArchivedJourneyOrder> pageItems,
    required int start,
    required int currentPage,
    required int totalPages,
    required int totalChunks,
  }) => RepaintBoundary(
    child: Container(
      decoration: BoxDecoration(
        color: const Color(0xEB071428),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: ReviewHudColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.all(12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                TextField(
                  key: const Key('journey-search'),
                  controller: widget.searchController,
                  onChanged: widget.onQueryChanged,
                  style: AppTextStyles.bodySmall.copyWith(
                    color: ReviewHudColors.text,
                  ),
                  decoration: InputDecoration(
                    isDense: true,
                    hintText: JourneyStrings.search,
                    prefixIcon: const Icon(
                      Icons.search_rounded,
                      size: 17,
                      color: ReviewHudColors.cyan,
                    ),
                    suffixIcon: widget.searchController.text.isEmpty
                        ? null
                        : IconButton(
                            onPressed: () {
                              widget.searchController.clear();
                              widget.onQueryChanged('');
                            },
                            icon: const Icon(Icons.close_rounded, size: 15),
                          ),
                  ),
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: [
                    for (final opt in _dayOptions)
                      _DateChip(
                        label: opt.label,
                        selected:
                            widget.range == null && widget.days == opt.days,
                        onTap: () => widget.onDaysChanged(opt.days),
                      ),
                    _DateChip(
                      label: widget.range == null
                          ? 'Chọn ngày'
                          : '${widget.range!.start.day}/${widget.range!.start.month}–${widget.range!.end.day}/${widget.range!.end.month}',
                      selected: widget.range != null,
                      onTap: widget.onPickDateRange,
                    ),
                  ],
                ),
                if (items.isNotEmpty) ...[
                  const SizedBox(height: 8),
                  Text(
                    JourneyStrings.chunkCount(totalChunks),
                    style: AppTextStyles.labelSmall.copyWith(
                      color: ReviewHudColors.textSecondary,
                    ),
                  ),
                ],
              ],
            ),
          ),
          if (widget.loading)
            const LinearProgressIndicator(
              minHeight: 2,
              color: ReviewHudColors.cyan,
              backgroundColor: ReviewHudColors.surfaceSubtle,
            ),
          const Divider(height: 1, color: ReviewHudColors.borderSubtle),
          if (widget.failed && items.isEmpty)
            Padding(
              padding: const EdgeInsets.all(20),
              child: JourneyEmptyState(
                title: JourneyStrings.loadError,
                onRetry: widget.onRefresh,
              ),
            )
          else if (!widget.loading && items.isEmpty)
            Padding(
              padding: const EdgeInsets.all(24),
              child: Center(
                child: Text(
                  widget.allArchives.isEmpty
                      ? JourneyStrings.empty
                      : JourneyStrings.noResults,
                  style: AppTextStyles.bodySmall.copyWith(
                    color: ReviewHudColors.textSecondary,
                  ),
                  textAlign: TextAlign.center,
                ),
              ),
            )
          else ...[
            for (final item in pageItems) ...[
              _JourneyCompactRow(
                item: item,
                selected: item.order.id == widget.selectedId,
                onTap: () => widget.onSelectOrder(item.order.id),
              ),
              const Divider(height: 1, color: ReviewHudColors.borderSubtle),
            ],
            LookupPaginationBar(
              summary:
                  '${start + 1}–${start + pageItems.length} / ${items.length}',
              pageText: '${currentPage + 1}/$totalPages',
              previousLabel: 'Trước',
              nextLabel: 'Sau',
              canPrevious: currentPage > 0,
              canNext: currentPage + 1 < totalPages,
              onPrevious: () => setState(() => _page = currentPage - 1),
              onNext: () => setState(() => _page = currentPage + 1),
            ),
          ],
        ],
      ),
    ),
  );

  Widget _buildMapAndTelemetry({
    required List<ArchivedJourneyOrder> items,
    required ArchivedJourneyOrder? selected,
    required double mapHeight,
  }) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      RepaintBoundary(
        child: Container(
          height: mapHeight,
          decoration: BoxDecoration(
            color: const Color(0xEB071428),
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: ReviewHudColors.border),
          ),
          clipBehavior: Clip.antiAlias,
          child: Stack(
            children: [
              Positioned.fill(
                child: selected == null
                    ? JourneyArchiveMap(
                        items: items,
                        tileProvider: widget.tileProvider,
                        onSelect: (id) => widget.onSelectOrder(id),
                      )
                    : widget.detailBuilder(selected),
              ),
              if (selected != null)
                Positioned(
                  right: 10,
                  bottom: 10,
                  child: Material(
                    color: const Color(0xEB040E21),
                    borderRadius: BorderRadius.circular(6),
                    child: InkWell(
                      onTap: () => widget.onSelectOrder(null),
                      borderRadius: BorderRadius.circular(6),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 6,
                        ),
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(6),
                          border: Border.all(color: ReviewHudColors.cyan),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(
                              Icons.map_outlined,
                              size: 14,
                              color: ReviewHudColors.cyan,
                            ),
                            const SizedBox(width: 5),
                            Text(
                              'Toàn cảnh',
                              style: AppTextStyles.mono.copyWith(
                                fontSize: 10.5,
                                fontWeight: FontWeight.w700,
                                color: ReviewHudColors.cyan,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
      const SizedBox(height: 12),
      selected == null
          ? _buildDailyDensityChart(items)
          : _buildSpeedTelemetryChart(selected),
    ],
  );

  Widget _buildDailyDensityChart(List<ArchivedJourneyOrder> items) {
    final now = DateTime.now().toUtc();
    final today = DateTime.utc(now.year, now.month, now.day);
    final values = <double>[];
    final labels = <String>[];
    for (var d = 6; d >= 0; d--) {
      final day = today.subtract(Duration(days: d));
      final count = items
          .where(
            (e) =>
                !e.archive.firstDay.isAfter(day) &&
                !e.archive.lastDay.isBefore(day),
          )
          .length
          .toDouble();
      values.add(count);
      labels.add('${day.day}/${day.month}');
    }
    return LookupChartCard(
      title: 'Mật độ hành trình 7 ngày gần nhất',
      trailing: Text(
        'Chọn đơn bên trái để xem vận tốc',
        style: AppTextStyles.mono.copyWith(
          fontSize: 9.5,
          color: ReviewHudColors.textMuted,
        ),
      ),
      child: LookupAreaWaveChart(values: values, labels: labels, height: 104),
    );
  }

  Widget _buildSpeedTelemetryChart(
    ArchivedJourneyOrder selected,
  ) => FutureBuilder<RiskJourney>(
    future: _journeyFuture,
    builder: (context, snapshot) {
      if (snapshot.connectionState != ConnectionState.done) {
        return const LookupChartCard(
          title: 'Vận tốc & tín hiệu GPS (km/h)',
          child: SizedBox(
            height: 104,
            child: Center(
              child: CircularProgressIndicator(
                strokeWidth: 2,
                color: ReviewHudColors.cyan,
              ),
            ),
          ),
        );
      }
      final journey = snapshot.data;
      if (journey == null || journey.points.length < 2) {
        return LookupChartCard(
          title: 'Vận tốc & tín hiệu GPS · ${selected.order.trackingCode}',
          child: const LookupAreaWaveChart(
            values: [],
            labels: [],
            height: 104,
            emptyText: 'Chưa đủ mẫu GPS để dựng biểu đồ vận tốc',
          ),
        );
      }

      final telemetry = _computeTelemetry(journey.points);
      return LookupChartCard(
        title: 'Vận tốc GPS (km/h) · ${selected.order.trackingCode}',
        trailing: Text(
          'TB ${telemetry.avgKmh.round()} km/h · ${journey.points.length} mẫu${telemetry.gaps > 0 ? ' · ${telemetry.gaps} ngắt' : ''}',
          style: AppTextStyles.mono.copyWith(
            fontSize: 10,
            color: telemetry.gaps > 0
                ? ReviewHudColors.amber
                : ReviewHudColors.emerald,
          ),
        ),
        child: LookupAreaWaveChart(
          values: telemetry.speeds,
          labels: telemetry.labels,
          gapIndices: telemetry.gapIndices,
          height: 104,
        ),
      );
    },
  );

  ({
    List<double> speeds,
    List<String> labels,
    Set<int> gapIndices,
    double avgKmh,
    int gaps,
  })
  _computeTelemetry(List<RiskJourneyPoint> pts) {
    const distance = Distance();
    final rawSpeeds = <double>[0];
    final rawGaps = <bool>[false];
    var gapCount = 0;

    for (var i = 1; i < pts.length; i++) {
      final dt = pts[i].time.difference(pts[i - 1].time).inMilliseconds / 1000;
      if (dt <= 0) {
        rawSpeeds.add(rawSpeeds.last);
        rawGaps.add(false);
        continue;
      }
      final isGap = dt > 60;
      if (isGap) gapCount++;
      final meters = distance.as(
        LengthUnit.Meter,
        pts[i - 1].position,
        pts[i].position,
      );
      final kmh = isGap ? 0.0 : ((meters / dt) * 3.6).clamp(0.0, 110.0);
      rawSpeeds.add(kmh);
      rawGaps.add(isGap);
    }

    // Lấy tối đa 28 điểm đại diện để vẽ sóng mượt và nhẹ CPU.
    const maxSamples = 28;
    final step = math.max(1, (rawSpeeds.length / maxSamples).ceil());
    final speeds = <double>[];
    final gapIndices = <int>{};
    for (var i = 0; i < rawSpeeds.length; i += step) {
      final end = math.min(rawSpeeds.length, i + step);
      var sum = 0.0;
      var hasGap = false;
      for (var j = i; j < end; j++) {
        sum += rawSpeeds[j];
        if (rawGaps[j]) hasGap = true;
      }
      final outIdx = speeds.length;
      speeds.add(sum / (end - i));
      if (hasGap) gapIndices.add(outIdx);
    }

    String fmt(DateTime t) {
      final l = t.toLocal();
      return '${l.hour.toString().padLeft(2, '0')}:${l.minute.toString().padLeft(2, '0')}';
    }

    final mid = pts[pts.length ~/ 2].time;
    final labels = [fmt(pts.first.time), fmt(mid), fmt(pts.last.time)];
    final nonZero = rawSpeeds.where((s) => s > 0.5).toList();
    final avg = nonZero.isEmpty
        ? 0.0
        : nonZero.reduce((a, b) => a + b) / nonZero.length;

    return (
      speeds: speeds,
      labels: labels,
      gapIndices: gapIndices,
      avgKmh: avg,
      gaps: gapCount,
    );
  }
}

class _JourneyCompactRow extends StatelessWidget {
  const _JourneyCompactRow({
    required this.item,
    required this.selected,
    required this.onTap,
  });

  final ArchivedJourneyOrder item;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final tone = SupportOrderUi.statusColor(item.order.status);
    return Material(
      color: selected
          ? ReviewHudColors.cyan.withValues(alpha: 0.14)
          : Colors.transparent,
      child: InkWell(
        key: ValueKey('admin-journey-${item.order.id}'),
        onTap: onTap,
        hoverColor: ReviewHudColors.cyan.withValues(alpha: 0.06),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
          child: Row(
            children: [
              Container(
                width: 3,
                height: 30,
                margin: const EdgeInsets.only(right: 10),
                decoration: BoxDecoration(
                  color: selected ? ReviewHudColors.cyan : tone,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            item.order.trackingCode,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: AppTextStyles.mono.copyWith(
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                              color: ReviewHudColors.cyan,
                            ),
                          ),
                        ),
                        const SizedBox(width: 6),
                        Text(
                          '${item.archive.chunks} gói',
                          style: AppTextStyles.mono.copyWith(
                            fontSize: 10,
                            color: ReviewHudColors.textMuted,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 3),
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            SupportOrderUi.statusLabel(item.order.status),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: AppTextStyles.labelSmall.copyWith(
                              fontSize: 10.5,
                              letterSpacing: 0,
                              color: tone,
                            ),
                          ),
                        ),
                        Text(
                          '${item.archive.lastDay.day}/${item.archive.lastDay.month}',
                          style: AppTextStyles.mono.copyWith(
                            fontSize: 10,
                            color: ReviewHudColors.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 4),
              Icon(
                Icons.chevron_right_rounded,
                size: 16,
                color: selected
                    ? ReviewHudColors.cyan
                    : ReviewHudColors.textMuted,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _DateChip extends StatelessWidget {
  const _DateChip({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => InkWell(
    onTap: onTap,
    borderRadius: BorderRadius.circular(4),
    child: Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: selected
            ? ReviewHudColors.cyan.withValues(alpha: 0.18)
            : ReviewHudColors.surfaceSubtle,
        borderRadius: BorderRadius.circular(4),
        border: Border.all(
          color: selected ? ReviewHudColors.cyan : ReviewHudColors.border,
        ),
      ),
      child: Text(
        label,
        style: AppTextStyles.mono.copyWith(
          fontSize: 10.5,
          fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
          color: selected
              ? ReviewHudColors.cyan
              : ReviewHudColors.textSecondary,
        ),
      ),
    ),
  );
}
