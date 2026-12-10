import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';

import '../../support/widgets/support_work_theme.dart';
import '../constants/journey_strings.dart';
import '../models/archived_journey_order.dart';
import 'journey_archive_map.dart';
import 'journey_empty_state.dart';
import 'journey_filters.dart';
import 'journey_order_card.dart';
import 'monitoring_hud_header.dart';

/// Chế độ "Hành trình GPS" (lưu trữ 14 ngày): layout 2 cột Light Operations
/// (danh sách đơn theo ngày 320px | bản đồ phát lại & mốc trạng thái).
class MonitoringJourneysPanel extends StatelessWidget {
  const MonitoringJourneysPanel({
    required this.items,
    required this.allEmpty,
    required this.selectedId,
    required this.loading,
    required this.failed,
    required this.days,
    required this.range,
    required this.searchController,
    required this.onQueryChanged,
    required this.onDaysChanged,
    required this.onDateRange,
    required this.onRefresh,
    required this.onSelect,
    required this.detailBuilder,
    this.tileProvider,
    super.key,
  });

  final List<ArchivedJourneyOrder> items;
  final bool allEmpty;
  final String? selectedId;
  final bool loading;
  final bool failed;
  final int? days;
  final DateTimeRange? range;
  final TextEditingController searchController;
  final TileProvider? tileProvider;
  final ValueChanged<String> onQueryChanged;
  final ValueChanged<int?> onDaysChanged;
  final VoidCallback onDateRange;
  final VoidCallback onRefresh;
  final ValueChanged<String?> onSelect;
  final Widget Function(ArchivedJourneyOrder item) detailBuilder;

  String? get _rangeLabel => range == null
      ? null
      : '${range!.start.day}/${range!.start.month} – ${range!.end.day}/${range!.end.month}';

  List<_CatalogEntry> _buildGroupedEntries() {
    final groups = <DateTime, List<ArchivedJourneyOrder>>{};
    for (final item in items) {
      final d = item.archive.lastDay;
      final key = DateTime.utc(d.year, d.month, d.day);
      groups.putIfAbsent(key, () => []).add(item);
    }
    final sortedDays = groups.keys.toList()..sort((a, b) => b.compareTo(a));
    final now = DateTime.now().toUtc();
    final today = DateTime.utc(now.year, now.month, now.day);
    final yesterday = today.subtract(const Duration(days: 1));

    final entries = <_CatalogEntry>[];
    for (final day in sortedDays) {
      final label = day == today
          ? 'Hôm nay'
          : day == yesterday
          ? 'Hôm qua'
          : '${day.day.toString().padLeft(2, '0')}/${day.month.toString().padLeft(2, '0')}/${day.year}';
      final list = groups[day]!;
      entries.add(_CatalogEntry.header(label, list.length));
      for (final item in list) {
        entries.add(_CatalogEntry.order(item));
      }
    }
    return entries;
  }

  Widget _emptyOrLoadingState() {
    if (loading && allEmpty) {
      return const MonitoringSkeletonList(count: 5, shrinkWrap: true);
    }
    return JourneyEmptyState(
      title: failed
          ? JourneyStrings.loadError
          : allEmpty
          ? JourneyStrings.empty
          : JourneyStrings.noResults,
      subtitle: failed
          ? null
          : allEmpty
          ? JourneyStrings.emptyHint
          : JourneyStrings.noResultsHint,
      onRetry: failed ? onRefresh : null,
      isError: failed,
    );
  }

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      final wide = constraints.maxWidth >= 900 && constraints.maxHeight >= 380;
      final selected = items
          .where((item) => item.order.id == selectedId)
          .firstOrNull;

      if (!wide && selected != null) {
        return Padding(
          padding: const EdgeInsets.all(10),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              SupportWorkPanel(
                showCorners: false,
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 6,
                    vertical: 2,
                  ),
                  child: Align(
                    alignment: Alignment.centerLeft,
                    child: TextButton.icon(
                      key: const Key('journey-back'),
                      onPressed: () => onSelect(null),
                      icon: const Icon(
                        CupertinoIcons.chevron_left,
                        size: 15,
                        color: SupportWorkColors.cyan,
                      ),
                      label: Text(
                        JourneyStrings.back,
                        style: SupportWorkText.sans(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: SupportWorkColors.cyan,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 8),
              Expanded(child: detailBuilder(selected)),
            ],
          ),
        );
      }

      final entries = _buildGroupedEntries();
      final catalog = SupportWorkPanel(
        child: CustomScrollView(
          key: const Key('journey-catalog'),
          slivers: [
            SliverToBoxAdapter(
              child: Container(
                padding: const EdgeInsets.fromLTRB(12, 12, 12, 10),
                decoration: const BoxDecoration(
                  border: Border(
                    bottom: BorderSide(color: SupportWorkColors.border),
                  ),
                ),
                child: Row(
                  children: [
                    const Icon(
                      CupertinoIcons.time,
                      size: 15,
                      color: SupportWorkColors.cyan,
                    ),
                    const SizedBox(width: 7),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Hành trình GPS',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: SupportWorkText.sans(
                              fontSize: 14,
                              fontWeight: FontWeight.w700,
                              color: SupportWorkColors.text,
                            ),
                          ),
                          const SizedBox(height: 1),
                          Text(
                            'Lưu trữ 14 ngày',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: SupportWorkText.sans(
                              fontSize: 11.5,
                              color: SupportWorkColors.textMuted,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Tooltip(
                      message: JourneyStrings.refresh,
                      child: Material(
                        color: Colors.transparent,
                        borderRadius: SupportWorkRadius.controlBorder,
                        child: InkWell(
                          onTap: loading ? null : onRefresh,
                          borderRadius: SupportWorkRadius.controlBorder,
                          hoverColor: SupportWorkColors.cyanSoft,
                          child: Container(
                            width: 30,
                            height: 30,
                            alignment: Alignment.center,
                            decoration: BoxDecoration(
                              borderRadius: SupportWorkRadius.controlBorder,
                              border: Border.all(
                                color: SupportWorkColors.border,
                              ),
                            ),
                            child: const Icon(
                              CupertinoIcons.arrow_2_circlepath,
                              size: 14.5,
                              color: SupportWorkColors.cyan,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(12, 10, 12, 0),
              sliver: SliverToBoxAdapter(
                child: JourneyFilters(
                  controller: searchController,
                  onQuery: onQueryChanged,
                  days: days,
                  onDays: onDaysChanged,
                  onDateRange: onDateRange,
                  rangeLabel: _rangeLabel,
                ),
              ),
            ),
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(12, 10, 12, 6),
              sliver: SliverToBoxAdapter(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      JourneyStrings.results(items.length),
                      style: SupportWorkText.mono(
                        fontSize: 11.5,
                        color: SupportWorkColors.textMuted,
                      ),
                    ),
                    if (loading && !allEmpty)
                      const Padding(
                        padding: EdgeInsets.only(top: 6),
                        child: LinearProgressIndicator(
                          minHeight: 2,
                          color: SupportWorkColors.cyan,
                          backgroundColor: Colors.transparent,
                        ),
                      ),
                    if (failed && !allEmpty)
                      Align(
                        alignment: Alignment.centerLeft,
                        child: TextButton.icon(
                          onPressed: onRefresh,
                          icon: const Icon(
                            CupertinoIcons.arrow_2_circlepath,
                            size: 13.5,
                            color: SupportWorkColors.cyan,
                          ),
                          label: Text(
                            JourneyStrings.loadError,
                            style: SupportWorkText.sans(
                              fontSize: 12,
                              color: SupportWorkColors.error,
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ),
            if (items.isEmpty)
              if (loading && allEmpty)
                SliverPadding(
                  padding: const EdgeInsets.symmetric(horizontal: 4),
                  sliver: SliverToBoxAdapter(child: _emptyOrLoadingState()),
                )
              else
                SliverFillRemaining(
                  hasScrollBody: false,
                  child: _emptyOrLoadingState(),
                )
            else
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
                sliver: SliverList.builder(
                  itemCount: entries.length,
                  itemBuilder: (_, index) {
                    final entry = entries[index];
                    if (entry.headerLabel != null) {
                      return Padding(
                        padding: EdgeInsets.fromLTRB(
                          2,
                          index == 0 ? 4 : 10,
                          2,
                          6,
                        ),
                        child: Row(
                          children: [
                            Text(
                              entry.headerLabel!.toUpperCase(),
                              style: SupportWorkText.sans(
                                fontSize: 10.5,
                                fontWeight: FontWeight.w700,
                                color: SupportWorkColors.textMuted,
                                letterSpacing: 0.7,
                              ),
                            ),
                            const SizedBox(width: 6),
                            Text(
                              '${entry.headerCount}',
                              style: SupportWorkText.mono(
                                fontSize: 10.5,
                                color: SupportWorkColors.textMuted,
                              ),
                            ),
                            const SizedBox(width: 8),
                            const Expanded(
                              child: Divider(
                                height: 1,
                                color: SupportWorkColors.border,
                              ),
                            ),
                          ],
                        ),
                      );
                    }
                    final item = entry.item!;
                    return JourneyOrderCard(
                      item: item,
                      selected: item.order.id == selectedId,
                      onTap: () {
                        FocusScope.of(context).unfocus();
                        onSelect(item.order.id);
                      },
                    );
                  },
                ),
              ),
          ],
        ),
      );

      if (!wide) {
        return Padding(padding: const EdgeInsets.all(10), child: catalog);
      }

      return Padding(
        padding: const EdgeInsets.all(10),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            SizedBox(width: 320, child: catalog),
            const SizedBox(width: 10),
            Expanded(
              child: selected == null
                  ? JourneyArchiveMap(
                      items: items,
                      tileProvider: tileProvider,
                      onSelect: onSelect,
                    )
                  : detailBuilder(selected),
            ),
          ],
        ),
      );
    },
  );
}

class _CatalogEntry {
  const _CatalogEntry.header(this.headerLabel, this.headerCount) : item = null;
  const _CatalogEntry.order(this.item) : headerLabel = null, headerCount = null;

  final String? headerLabel;
  final int? headerCount;
  final ArchivedJourneyOrder? item;
}
