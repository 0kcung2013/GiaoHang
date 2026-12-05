import 'package:flutter/material.dart';
import 'package:giaohang_design/giaohang_design.dart';

import '../../admin/widgets/admin_isometric_reveal.dart';
import '../../admin/widgets/lookup_charts/admin_lookup_viz_kit.dart';
import '../support_review_labels.dart';
import '../support_review_repository.dart';
import '../twin/review_hud_theme.dart';
import 'admin_reviews_selector.dart';
import 'review_empty_states.dart';
import 'review_ops_style.dart';

/// Giao diện phân tích & bảng phân trang tối giản dành riêng cho Admin Đánh giá xấu.
class AdminReviewsAnalyticsView extends StatelessWidget {
  const AdminReviewsAnalyticsView({
    required this.pageFuture,
    required this.scope,
    required this.rating,
    required this.category,
    required this.dates,
    required this.newest,
    required this.offset,
    required this.hasActiveFilters,
    required this.searchField,
    required this.extraFilters,
    required this.onRefresh,
    required this.onSelectScope,
    required this.onSelectRating,
    required this.onSelectCategory,
    required this.onPickDates,
    required this.onToggleSort,
    required this.onClear,
    required this.onOpenReview,
    required this.onPrevPage,
    required this.onNextPage,
    super.key,
  });

  final Future<ReviewPage> pageFuture;
  final String scope;
  final int? rating;
  final String? category;
  final DateTimeRange? dates;
  final bool newest;
  final int offset;
  final bool hasActiveFilters;
  final Widget searchField;
  final List<Widget> extraFilters;
  final VoidCallback onRefresh;
  final ValueChanged<String> onSelectScope;
  final ValueChanged<int?> onSelectRating;
  final ValueChanged<String?> onSelectCategory;
  final VoidCallback onPickDates;
  final VoidCallback onToggleSort;
  final VoidCallback onClear;
  final ValueChanged<String> onOpenReview;
  final VoidCallback onPrevPage;
  final VoidCallback onNextPage;

  static const _categoryColors = <String, Color>{
    'missing_goods': ReviewHudColors.red,
    'damaged_goods': ReviewHudColors.amber,
    'late': ReviewHudColors.cyan,
    'conduct': Color(0xFFA78BFA),
    'contact': ReviewHudColors.emerald,
    'other': Color(0xFF64748B),
  };

  @override
  Widget build(BuildContext context) => Theme(
    data: reviewHudThemeData(Theme.of(context)),
    child: SizedBox.expand(
      child: RepaintBoundary(
        child: ReviewHudBackdrop(
          child: FutureBuilder<ReviewPage>(
            future: pageFuture,
            builder: (context, snapshot) {
              final loading = snapshot.connectionState != ConnectionState.done;
              final failed = snapshot.hasError;
              final result = snapshot.data;
              final items = result?.items ?? const <ReviewRow>[];
              final scopes = result?.scopes ?? const <String, int>{};

              final activeCount = scopes['active'] ?? 0;
              final appealCount = scopes['appeals'] ?? 0;
              final closedCount = scopes['closed'] ?? 0;
              final oneStarCount = items
                  .where((r) => (r['rating'] as num?)?.toInt() == 1)
                  .length;
              final twoStarCount = items
                  .where((r) => (r['rating'] as num?)?.toInt() == 2)
                  .length;
              final threeStarCount = items
                  .where((r) => (r['rating'] as num?)?.toInt() == 3)
                  .length;

              final categoryCounts = <String, int>{};
              for (final row in items) {
                final cat = (row['category'] as String?) ?? 'other';
                categoryCounts[cat] = (categoryCounts[cat] ?? 0) + 1;
              }
              final sortedCategories = categoryCounts.entries.toList()
                ..sort((a, b) => b.value.compareTo(a.value));

              final totalReviewed = activeCount + closedCount;
              final verifyRatio = totalReviewed > 0
                  ? closedCount / totalReviewed
                  : 0.0;

              return ListView(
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
                          reviewTitle,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppTextStyles.headingMedium.copyWith(
                            color: Colors.white,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      if (result != null)
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 3,
                          ),
                          decoration: BoxDecoration(
                            color: ReviewHudColors.cyan.withValues(alpha: 0.12),
                            borderRadius: BorderRadius.circular(4),
                            border: Border.all(
                              color: ReviewHudColors.cyan.withValues(
                                alpha: 0.35,
                              ),
                            ),
                          ),
                          child: Text(
                            '${result.total} hồ sơ',
                            style: AppTextStyles.mono.copyWith(
                              fontSize: 10.5,
                              fontWeight: FontWeight.w700,
                              color: ReviewHudColors.cyan,
                            ),
                          ),
                        ),
                      const SizedBox(width: 8),
                      IconButton(
                        tooltip: 'Làm mới',
                        color: ReviewHudColors.cyan,
                        onPressed: onRefresh,
                        icon: const Icon(Icons.refresh_rounded, size: 19),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  AdminReviewsSelector(
                    scope: scope,
                    rating: rating,
                    showCounts: result != null,
                    activeCount: activeCount,
                    appealCount: appealCount,
                    oneStarCount: oneStarCount,
                    closedCount: closedCount,
                    onSelectScope: onSelectScope,
                    onSelectRating: onSelectRating,
                  ),
                  const SizedBox(height: 12),
                  AdminIsometricReveal(
                    selection: '$scope:${rating ?? ''}',
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        _buildChartsRow(
                          oneStarCount: oneStarCount,
                          twoStarCount: twoStarCount,
                          threeStarCount: threeStarCount,
                          categories: sortedCategories,
                          totalItems: items.length,
                          verifyRatio: verifyRatio,
                          closedCount: closedCount,
                          totalReviewed: totalReviewed,
                        ),
                        const SizedBox(height: 12),
                        _buildFilterBar(scopes),
                        const SizedBox(height: 12),
                        if (loading)
                          const LinearProgressIndicator(
                            minHeight: 2,
                            color: ReviewHudColors.cyan,
                            backgroundColor: ReviewHudColors.surfaceSubtle,
                          ),
                        if (failed)
                          Center(
                            child: Padding(
                              padding: const EdgeInsets.all(20),
                              child: OutlinedButton.icon(
                                onPressed: onRefresh,
                                icon: const Icon(
                                  Icons.refresh_rounded,
                                  size: 17,
                                ),
                                label: const Text('Không tải được. Thử lại'),
                              ),
                            ),
                          )
                        else if (!loading && result != null) ...[
                          if (items.isEmpty && offset > 0)
                            Align(
                              alignment: Alignment.centerLeft,
                              child: OutlinedButton(
                                onPressed: onPrevPage,
                                child: const Text('Về trang trước'),
                              ),
                            )
                          else if (items.isEmpty)
                            ReviewOpsTheme(
                              palette: ReviewOpsPalette.commandHud,
                              child: ReviewQueueEmptyState(
                                onClearFilters: onClear,
                                hasFilters: hasActiveFilters,
                              ),
                            )
                          else
                            _AdminReviewsTable(
                              items: items,
                              total: result.total,
                              offset: offset,
                              onOpen: onOpenReview,
                              onPrevPage: onPrevPage,
                              onNextPage: onNextPage,
                            ),
                        ],
                      ],
                    ),
                  ),
                ],
              );
            },
          ),
        ),
      ),
    ),
  );

  Widget _buildChartsRow({
    required int oneStarCount,
    required int twoStarCount,
    required int threeStarCount,
    required List<MapEntry<String, int>> categories,
    required int totalItems,
    required double verifyRatio,
    required int closedCount,
    required int totalReviewed,
  }) {
    final starsCard = LookupChartCard(
      title: 'Phân bổ 1★ – 3★',
      child: LookupHorizontalBars(
        items: [
          LookupDonutSegment(
            label: '1★ Rất tệ',
            count: oneStarCount,
            color: ReviewHudColors.red,
            onTap: () => onSelectRating(rating == 1 ? null : 1),
          ),
          LookupDonutSegment(
            label: '2★ Chưa đạt',
            count: twoStarCount,
            color: ReviewHudColors.amber,
            onTap: () => onSelectRating(rating == 2 ? null : 2),
          ),
          LookupDonutSegment(
            label: '3★ Cần xem',
            count: threeStarCount,
            color: ReviewHudColors.cyan,
            onTap: () => onSelectRating(rating == 3 ? null : 3),
          ),
        ],
      ),
    );

    final reasonsCard = LookupChartCard(
      title: 'Phân bổ lý do',
      child: LookupDonutChart(
        size: 114,
        centerValue: '$totalItems',
        centerLabel: 'TRANG NÀY',
        segments: categories.isEmpty
            ? const [
                LookupDonutSegment(
                  label: 'Chưa có dữ liệu',
                  count: 0,
                  color: Color(0xFF334155),
                ),
              ]
            : [
                for (final entry in categories.take(5))
                  LookupDonutSegment(
                    label: reviewCategories[entry.key] ?? entry.key,
                    count: entry.value,
                    color: _categoryColors[entry.key] ?? ReviewHudColors.cyan,
                    onTap: () => onSelectCategory(
                      category == entry.key ? null : entry.key,
                    ),
                  ),
              ],
      ),
    );

    final gaugeCard = LookupChartCard(
      title: 'Tiến độ xác minh',
      child: Center(
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 4),
          child: LookupRadialGauge(
            ratio: verifyRatio,
            centerText: totalReviewed > 0
                ? '${(verifyRatio * 100).round()}%'
                : '—',
            caption: 'ĐÃ KẾT LUẬN',
            subText: '$closedCount / $totalReviewed hồ sơ',
            color: ReviewHudColors.emerald,
            size: 98,
          ),
        ),
      ),
    );

    return LayoutBuilder(
      builder: (context, constraints) {
        if (constraints.maxWidth >= 980) {
          return Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(flex: 4, child: starsCard),
              const SizedBox(width: 12),
              Expanded(flex: 5, child: reasonsCard),
              const SizedBox(width: 12),
              Expanded(flex: 3, child: gaugeCard),
            ],
          );
        }
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            starsCard,
            const SizedBox(height: 10),
            reasonsCard,
            const SizedBox(height: 10),
            gaugeCard,
          ],
        );
      },
    );
  }

  Widget _buildFilterBar(Map<String, int> scopes) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
    decoration: BoxDecoration(
      color: const Color(0xEB071428),
      borderRadius: BorderRadius.circular(8),
      border: Border.all(color: ReviewHudColors.border),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Wrap(
          spacing: 6,
          runSpacing: 6,
          children: [
            for (final entry in reviewScopes.entries)
              InkWell(
                onTap: () => onSelectScope(entry.key),
                borderRadius: BorderRadius.circular(4),
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 9,
                    vertical: 5,
                  ),
                  decoration: BoxDecoration(
                    color: entry.key == scope
                        ? ReviewHudColors.cyan.withValues(alpha: 0.18)
                        : ReviewHudColors.surfaceSubtle,
                    borderRadius: BorderRadius.circular(4),
                    border: Border.all(
                      color: entry.key == scope
                          ? ReviewHudColors.cyan
                          : ReviewHudColors.border,
                    ),
                  ),
                  child: Text(
                    scopes.isEmpty
                        ? entry.value
                        : '${entry.value} · ${scopes[entry.key] ?? 0}',
                    style: AppTextStyles.labelSmall.copyWith(
                      fontSize: 11,
                      letterSpacing: 0,
                      color: entry.key == scope
                          ? ReviewHudColors.cyan
                          : ReviewHudColors.textSecondary,
                    ),
                  ),
                ),
              ),
          ],
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            SizedBox(width: 260, child: searchField),
            for (final star in const [1, 2, 3])
              InkWell(
                onTap: () => onSelectRating(rating == star ? null : star),
                borderRadius: BorderRadius.circular(4),
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 5,
                  ),
                  decoration: BoxDecoration(
                    color: rating == star
                        ? ReviewHudColors.amber.withValues(alpha: 0.18)
                        : ReviewHudColors.surfaceSubtle,
                    borderRadius: BorderRadius.circular(4),
                    border: Border.all(
                      color: rating == star
                          ? ReviewHudColors.amber
                          : ReviewHudColors.border,
                    ),
                  ),
                  child: Text(
                    '$star★',
                    style: AppTextStyles.mono.copyWith(
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      color: rating == star
                          ? ReviewHudColors.amber
                          : ReviewHudColors.textSecondary,
                    ),
                  ),
                ),
              ),
            ...extraFilters,
            OutlinedButton.icon(
              onPressed: onPickDates,
              icon: const Icon(Icons.calendar_today_rounded, size: 14),
              label: Text(
                dates == null
                    ? 'Ngày gửi'
                    : '${reviewDay(dates!.start)}–${reviewDay(dates!.end)}',
              ),
            ),
            TextButton.icon(
              onPressed: onToggleSort,
              icon: const Icon(Icons.sort_rounded, size: 16),
              label: Text(newest ? 'Mới nhất' : 'Cũ nhất'),
            ),
            if (hasActiveFilters)
              TextButton(onPressed: onClear, child: const Text('Bỏ lọc')),
          ],
        ),
      ],
    ),
  );
}

class _AdminReviewsTable extends StatelessWidget {
  const _AdminReviewsTable({
    required this.items,
    required this.total,
    required this.offset,
    required this.onOpen,
    required this.onPrevPage,
    required this.onNextPage,
  });

  final List<ReviewRow> items;
  final int total;
  final int offset;
  final ValueChanged<String> onOpen;
  final VoidCallback onPrevPage;
  final VoidCallback onNextPage;

  @override
  Widget build(BuildContext context) => RepaintBoundary(
    child: Container(
      decoration: BoxDecoration(
        color: const Color(0xEB071428),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: ReviewHudColors.border),
      ),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final wide = constraints.maxWidth >= 820;
          final page = (offset ~/ 25) + 1;
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (wide)
                Container(
                  color: const Color(0x88040D1E),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 9,
                  ),
                  child: Row(
                    children: [
                      _hdr('MÃ ĐƠN', 2),
                      _hdr('ĐIỂM', 1),
                      _hdr('LÝ DO / ĐỐI TƯỢNG', 4),
                      _hdr('TRẠNG THÁI', 2),
                      _hdr('THỜI GIAN', 2),
                      const SizedBox(width: 28),
                    ],
                  ),
                ),
              for (final row in items) ...[
                const Divider(height: 1, color: ReviewHudColors.borderSubtle),
                _ReviewDataRow(
                  row: row,
                  wide: wide,
                  onTap: () => onOpen(row['review_id'] as String),
                ),
              ],
              const Divider(height: 1, color: ReviewHudColors.borderSubtle),
              LookupPaginationBar(
                summary: '${offset + 1}–${offset + items.length} / $total hồ sơ',
                pageText: 'Trang $page',
                previousLabel: 'Trang trước',
                nextLabel: 'Trang sau',
                canPrevious: offset > 0,
                canNext: offset + 25 < total,
                onPrevious: onPrevPage,
                onNext: onNextPage,
              ),
            ],
          );
        },
      ),
    ),
  );

  Widget _hdr(String label, int flex) => Expanded(
    flex: flex,
    child: Text(
      label,
      style: AppTextStyles.mono.copyWith(
        fontSize: 10,
        letterSpacing: 0.6,
        color: ReviewHudColors.textMuted,
      ),
    ),
  );
}

class _ReviewDataRow extends StatelessWidget {
  const _ReviewDataRow({
    required this.row,
    required this.wide,
    required this.onTap,
  });

  final ReviewRow row;
  final bool wide;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final star = (row['rating'] as num?)?.toInt() ?? 0;
    final starColor = star <= 1
        ? ReviewHudColors.red
        : star == 2
        ? ReviewHudColors.amber
        : ReviewHudColors.cyan;
    final code = row['tracking_code'] as String? ?? '—';
    final categoryLabel =
        reviewCategories[row['category'] as String? ?? ''] ?? 'Khác';
    final directionLabel =
        reviewDirections[row['direction'] as String? ?? ''] ?? '';
    final stateKey = row['state'] as String? ?? 'new';
    final stateLabel = reviewStates[stateKey] ?? stateKey;
    final appeal = row['appeal_state'] as String?;
    final stateColor = appeal == 'pending'
        ? const Color(0xFFA78BFA)
        : stateKey == 'closed'
        ? ReviewHudColors.emerald
        : ReviewHudColors.amber;

    final starBadge = Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
      decoration: BoxDecoration(
        color: starColor.withValues(alpha: 0.16),
        borderRadius: BorderRadius.circular(4),
        border: Border.all(color: starColor.withValues(alpha: 0.45)),
      ),
      child: Text(
        '$star★',
        style: AppTextStyles.mono.copyWith(
          fontSize: 11,
          fontWeight: FontWeight.w700,
          color: starColor,
        ),
      ),
    );

    final statusBadge = Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
      decoration: BoxDecoration(
        color: stateColor.withValues(alpha: 0.16),
        borderRadius: BorderRadius.circular(4),
        border: Border.all(color: stateColor.withValues(alpha: 0.45)),
      ),
      child: Text(
        appeal == 'pending' ? 'Kháng cáo' : stateLabel,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: AppTextStyles.labelSmall.copyWith(
          fontSize: 10.5,
          letterSpacing: 0,
          color: stateColor,
        ),
      ),
    );

    return InkWell(
      key: ValueKey('admin-review-${row['review_id']}'),
      onTap: onTap,
      hoverColor: ReviewHudColors.cyan.withValues(alpha: 0.06),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        child: wide
            ? Row(
                children: [
                  Expanded(
                    flex: 2,
                    child: Text(
                      code,
                      style: AppTextStyles.mono.copyWith(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: ReviewHudColors.cyan,
                      ),
                    ),
                  ),
                  Expanded(
                    flex: 1,
                    child: Align(
                      alignment: Alignment.centerLeft,
                      child: starBadge,
                    ),
                  ),
                  Expanded(
                    flex: 4,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          categoryLabel,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppTextStyles.bodySmall.copyWith(
                            color: Colors.white,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        if (directionLabel.isNotEmpty)
                          Text(
                            directionLabel,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: AppTextStyles.bodySmall.copyWith(
                              fontSize: 11,
                              color: ReviewHudColors.textMuted,
                            ),
                          ),
                      ],
                    ),
                  ),
                  Expanded(
                    flex: 2,
                    child: Align(
                      alignment: Alignment.centerLeft,
                      child: statusBadge,
                    ),
                  ),
                  Expanded(
                    flex: 2,
                    child: Text(
                      reviewDate(row['created_at']),
                      style: AppTextStyles.mono.copyWith(
                        fontSize: 10.5,
                        color: ReviewHudColors.textSecondary,
                      ),
                    ),
                  ),
                  const SizedBox(
                    width: 28,
                    child: Icon(
                      Icons.chevron_right_rounded,
                      size: 18,
                      color: ReviewHudColors.cyan,
                    ),
                  ),
                ],
              )
            : Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Wrap(
                    spacing: 8,
                    runSpacing: 4,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      Text(
                        code,
                        style: AppTextStyles.mono.copyWith(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: ReviewHudColors.cyan,
                        ),
                      ),
                      starBadge,
                      statusBadge,
                    ],
                  ),
                  const SizedBox(height: 5),
                  Text(
                    '$categoryLabel${directionLabel.isEmpty ? '' : ' · $directionLabel'}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTextStyles.bodySmall.copyWith(
                      color: ReviewHudColors.textSecondary,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    reviewDate(row['created_at']),
                    style: AppTextStyles.mono.copyWith(
                      fontSize: 10.5,
                      color: ReviewHudColors.textMuted,
                    ),
                  ),
                ],
              ),
      ),
    );
  }
}
