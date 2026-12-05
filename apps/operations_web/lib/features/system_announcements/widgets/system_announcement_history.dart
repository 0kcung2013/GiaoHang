import 'package:flutter/material.dart';
import 'package:giaohang_design/giaohang_design.dart';

import '../../support_reviews/twin/review_hud_theme.dart';
import '../models/system_announcement.dart';
import '../system_announcement_strings.dart';
import 'system_announcement_hud.dart';
import 'system_announcement_panel.dart';

class SystemAnnouncementHistory extends StatefulWidget {
  const SystemAnnouncementHistory({
    super.key,
    required this.items,
    required this.loading,
    required this.failed,
    required this.hasMore,
    required this.onRefresh,
    required this.onLoadMore,
    this.onReuse,
  });

  final List<SystemAnnouncement> items;
  final bool loading;
  final bool failed;
  final bool hasMore;
  final VoidCallback onRefresh;
  final VoidCallback onLoadMore;
  final ValueChanged<SystemAnnouncement>? onReuse;

  @override
  State<SystemAnnouncementHistory> createState() =>
      _SystemAnnouncementHistoryState();
}

class _SystemAnnouncementHistoryState extends State<SystemAnnouncementHistory> {
  final _search = TextEditingController();
  AnnouncementTarget? _targetFilter;
  String _query = '';

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  List<SystemAnnouncement> get _filteredItems {
    final normalized = _query.trim().toLowerCase();
    return widget.items.where((item) {
      if (_targetFilter != null && item.target != _targetFilter) return false;
      if (normalized.isEmpty) return true;
      return item.title.toLowerCase().contains(normalized) ||
          item.body.toLowerCase().contains(normalized) ||
          item.senderName.toLowerCase().contains(normalized);
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final filtered = _filteredItems;
    final customerCount = widget.items
        .where((item) => item.target == AnnouncementTarget.customer)
        .length;
    final driverCount = widget.items
        .where((item) => item.target == AnnouncementTarget.driver)
        .length;
    final bothCount = widget.items
        .where((item) => item.target == AnnouncementTarget.all)
        .length;

    return SystemAnnouncementPanel(
      title: SystemAnnouncementStrings.history,
      subtitle: widget.items.isEmpty
          ? null
          : 'Đang hiển thị ${filtered.length}/${widget.items.length} thông báo đã phát',
      action: IconButton(
        tooltip: SystemAnnouncementStrings.refresh,
        onPressed: widget.loading ? null : widget.onRefresh,
        color: isDark ? ReviewHudColors.cyan : null,
        icon: const Icon(Icons.refresh_rounded),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (widget.items.isNotEmpty) ...[
            TextField(
              key: const Key('announcement-history-search'),
              controller: _search,
              onChanged: (value) => setState(() => _query = value),
              style: AppTextStyles.bodySmall.copyWith(
                color: isDark ? ReviewHudColors.text : null,
              ),
              decoration: InputDecoration(
                isDense: true,
                hintText: 'Tìm tiêu đề, nội dung hoặc người gửi...',
                hintStyle: AppTextStyles.bodySmall.copyWith(
                  color: isDark ? ReviewHudColors.textMuted : null,
                ),
                prefixIcon: Icon(
                  Icons.search_rounded,
                  size: 18,
                  color: isDark ? ReviewHudColors.cyan : AppColors.textMuted,
                ),
                filled: true,
                fillColor: isDark
                    ? ReviewHudColors.surfaceSubtle
                    : SoftMinimalismColors.background,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(5),
                  borderSide: BorderSide(
                    color: isDark
                        ? ReviewHudColors.border
                        : SoftMinimalismColors.outline,
                  ),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(5),
                  borderSide: BorderSide(
                    color: isDark
                        ? ReviewHudColors.border
                        : SoftMinimalismColors.outline,
                  ),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(5),
                  borderSide: BorderSide(
                    color: isDark ? ReviewHudColors.cyan : AppColors.accent,
                  ),
                ),
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 10,
                ),
              ),
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: [
                _HistoryFilterChip(
                  label: 'Tất cả · ${widget.items.length}',
                  selected: _targetFilter == null,
                  tone: isDark ? ReviewHudColors.cyan : AppColors.primary,
                  isDark: isDark,
                  onTap: () => setState(() => _targetFilter = null),
                ),
                _HistoryFilterChip(
                  label: 'Khách hàng · $customerCount',
                  selected: _targetFilter == AnnouncementTarget.customer,
                  tone: announcementTargetColor(
                    AnnouncementTarget.customer,
                    isDark: isDark,
                  ),
                  isDark: isDark,
                  onTap: () => setState(
                    () => _targetFilter =
                        _targetFilter == AnnouncementTarget.customer
                        ? null
                        : AnnouncementTarget.customer,
                  ),
                ),
                _HistoryFilterChip(
                  label: 'Tài xế · $driverCount',
                  selected: _targetFilter == AnnouncementTarget.driver,
                  tone: announcementTargetColor(
                    AnnouncementTarget.driver,
                    isDark: isDark,
                  ),
                  isDark: isDark,
                  onTap: () => setState(
                    () => _targetFilter =
                        _targetFilter == AnnouncementTarget.driver
                        ? null
                        : AnnouncementTarget.driver,
                  ),
                ),
                _HistoryFilterChip(
                  label: 'Cả hai · $bothCount',
                  selected: _targetFilter == AnnouncementTarget.all,
                  tone: announcementTargetColor(
                    AnnouncementTarget.all,
                    isDark: isDark,
                  ),
                  isDark: isDark,
                  onTap: () => setState(
                    () =>
                        _targetFilter = _targetFilter == AnnouncementTarget.all
                        ? null
                        : AnnouncementTarget.all,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
          ],
          if (widget.loading)
            LinearProgressIndicator(
              color: isDark ? ReviewHudColors.cyan : null,
              backgroundColor: isDark ? ReviewHudColors.surfaceSubtle : null,
            ),
          if (widget.items.isEmpty && !widget.loading && !widget.failed)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: AppSpacing.lg),
              child: Text(
                SystemAnnouncementStrings.empty,
                style: AppTextStyles.bodyMedium.copyWith(
                  color: isDark ? ReviewHudColors.textSecondary : null,
                ),
              ),
            )
          else if (filtered.isEmpty && !widget.loading && !widget.failed)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: AppSpacing.lg),
              child: Text(
                'Không có thông báo phù hợp bộ lọc.',
                style: AppTextStyles.bodyMedium.copyWith(
                  color: isDark ? ReviewHudColors.textSecondary : null,
                ),
              ),
            ),
          for (final item in filtered)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: _HistoryEntry(
                key: ValueKey(item.sequence),
                item: item,
                onReuse: widget.onReuse,
              ),
            ),
          if (widget.failed)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: AppSpacing.md),
              child: Wrap(
                spacing: AppSpacing.sm,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  Text(
                    SystemAnnouncementStrings.loadFailed,
                    style: AppTextStyles.bodyMedium.copyWith(
                      color: isDark ? ReviewHudColors.red : null,
                    ),
                  ),
                  TextButton(
                    onPressed: widget.onRefresh,
                    child: const Text(SystemAnnouncementStrings.retry),
                  ),
                ],
              ),
            )
          else if (widget.hasMore)
            Align(
              alignment: Alignment.centerLeft,
              child: TextButton(
                onPressed: widget.loading ? null : widget.onLoadMore,
                child: const Text(SystemAnnouncementStrings.more),
              ),
            ),
        ],
      ),
    );
  }
}

class _HistoryFilterChip extends StatelessWidget {
  const _HistoryFilterChip({
    required this.label,
    required this.selected,
    required this.tone,
    required this.isDark,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final Color tone;
  final bool isDark;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Material(
    color: selected
        ? tone.withValues(alpha: isDark ? 0.2 : 0.14)
        : (isDark
              ? ReviewHudColors.surfaceSubtle
              : SoftMinimalismColors.background),
    borderRadius: BorderRadius.circular(4),
    child: InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(4),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(4),
          border: Border.all(
            color: selected
                ? tone
                : (isDark
                      ? ReviewHudColors.borderSubtle
                      : SoftMinimalismColors.outline),
          ),
        ),
        child: Text(
          label,
          style: AppTextStyles.labelSmall.copyWith(
            fontSize: 11,
            fontWeight: selected ? FontWeight.w700 : FontWeight.w600,
            letterSpacing: 0,
            color: selected
                ? tone
                : (isDark
                      ? ReviewHudColors.textSecondary
                      : AppColors.textSecondary),
          ),
        ),
      ),
    ),
  );
}

class _HistoryEntry extends StatelessWidget {
  const _HistoryEntry({super.key, required this.item, this.onReuse});

  final SystemAnnouncement item;
  final ValueChanged<SystemAnnouncement>? onReuse;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final tone = announcementTargetColor(item.target, isDark: isDark);
    final date = item.createdAt.toLocal();
    final localization = MaterialLocalizations.of(context);
    final dateLabel = localization.formatShortDate(date);
    final timeLabel = localization.formatTimeOfDay(
      TimeOfDay.fromDateTime(date),
      alwaysUse24HourFormat: true,
    );
    final metaStyle = AppTextStyles.bodySmall.copyWith(
      color: isDark ? ReviewHudColors.textMuted : SoftMinimalismColors.muted,
    );

    return Container(
      decoration: BoxDecoration(
        color: isDark ? ReviewHudColors.surfaceSubtle : AppColors.bgLight,
        borderRadius: BorderRadius.circular(6),
        border: Border.all(
          color: isDark
              ? ReviewHudColors.borderSubtle
              : SoftMinimalismColors.outline,
        ),
      ),
      clipBehavior: Clip.antiAlias,
      child: ExpansionTile(
        tilePadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
        childrenPadding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
        expandedCrossAxisAlignment: CrossAxisAlignment.stretch,
        iconColor: isDark ? ReviewHudColors.cyan : null,
        collapsedIconColor: isDark ? ReviewHudColors.textMuted : null,
        shape: const Border(),
        collapsedShape: const Border(),
        title: Text(
          item.title,
          style: AppTextStyles.labelLarge.copyWith(
            color: isDark ? ReviewHudColors.text : null,
            fontWeight: FontWeight.w700,
          ),
        ),
        subtitle: Padding(
          padding: const EdgeInsets.only(top: 6),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Wrap(
                spacing: 6,
                runSpacing: 4,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 7,
                      vertical: 2,
                    ),
                    decoration: BoxDecoration(
                      color: tone.withValues(alpha: isDark ? 0.16 : 0.12),
                      borderRadius: BorderRadius.circular(4),
                      border: Border.all(
                        color: tone.withValues(alpha: isDark ? 0.45 : 0.35),
                      ),
                    ),
                    child: Text(
                      item.target.label,
                      style: AppTextStyles.labelSmall.copyWith(
                        fontSize: 10.5,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 0,
                        color: tone,
                      ),
                    ),
                  ),
                  Text(
                    SystemAnnouncementStrings.recipients(item.recipientCount),
                    style: metaStyle.copyWith(
                      color: isDark
                          ? ReviewHudColors.textSecondary
                          : SoftMinimalismColors.muted,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 4),
              Text(
                '${item.senderName} · ${item.senderRole} · $dateLabel · $timeLabel',
                style: metaStyle,
              ),
            ],
          ),
        ),
        children: [
          Divider(
            height: 16,
            color: isDark
                ? ReviewHudColors.border
                : SoftMinimalismColors.outline,
          ),
          SelectableText(
            item.body,
            style: AppTextStyles.bodyMedium.copyWith(
              color: isDark ? ReviewHudColors.textSecondary : null,
            ),
          ),
          if (onReuse != null) ...[
            const SizedBox(height: 10),
            Align(
              alignment: Alignment.centerRight,
              child: TextButton.icon(
                onPressed: () => onReuse!(item),
                style: TextButton.styleFrom(
                  foregroundColor: isDark
                      ? ReviewHudColors.cyan
                      : AppColors.primary,
                ),
                icon: const Icon(Icons.copy_all_rounded, size: 16),
                label: const Text('Soạn lại từ mẫu này'),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
